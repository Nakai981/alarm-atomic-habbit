import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/daily_record.dart';
import '../models/habit.dart';
import '../models/replacement_plan.dart';
import '../utils/time_utils.dart';

class HabitStore extends ChangeNotifier {
  HabitStore({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const _habitsKey = 'habits_v1';
  static const _plansKey = 'plans_v2';
  static const _legacyPlansKey = 'plans_v1';
  static const _legacyRecordsKey = 'records_v1';
  static const _locationsKey = 'saved_locations_v1';

  final DateTime Function() _clock;
  final Uuid _uuid = const Uuid();

  final List<Habit> _habits = [];
  final List<ReplacementPlan> _plans = [];
  final Set<String> _savedLocations = {};
  final Set<String> _flippedHabitIds = {};

  SharedPreferences? _prefs;

  DateTime get now => _clock();
  List<Habit> get habits => List.unmodifiable(_habits);
  List<ReplacementPlan> get plans => List.unmodifiable(_plans);
  List<String> get savedLocations =>
      List.unmodifiable(_savedLocations.toList()..sort());
  Set<String> get flippedHabitIds => Set.unmodifiable(_flippedHabitIds);

  bool isHabitFlipped(String habitId) => _flippedHabitIds.contains(habitId);

  void toggleHabitFlipped(String habitId) {
    if (_flippedHabitIds.contains(habitId)) {
      _flippedHabitIds.remove(habitId);
    } else {
      _flippedHabitIds.add(habitId);
    }
    notifyListeners();
  }

  void setHabitFlipped(String habitId, bool flipped) {
    final changed = flipped
        ? _flippedHabitIds.add(habitId)
        : _flippedHabitIds.remove(habitId);
    if (changed) notifyListeners();
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    _habits
      ..clear()
      ..addAll(_decodeList(_prefs!.getString(_habitsKey), Habit.fromJson));

    _plans.clear();
    final plansV2Raw = _prefs!.getString(_plansKey);
    if (plansV2Raw != null) {
      _plans.addAll(_decodeList(plansV2Raw, ReplacementPlan.fromJson));
    } else {
      final legacyPlansRaw = _prefs!.getString(_legacyPlansKey);
      if (legacyPlansRaw != null) {
        final legacyPlans =
            _decodeList(legacyPlansRaw, ReplacementPlan.fromJson);
        final legacyRecords = _decodeList(
          _prefs!.getString(_legacyRecordsKey),
          DailyRecord.fromJson,
        );
        final recordMap = <String, DailyRecord>{
          for (final r in legacyRecords) '${r.planId}::${r.date}': r,
        };
        for (final p in legacyPlans) {
          final rec = recordMap['${p.id}::${p.date}'];
          _plans.add(
            rec == null
                ? p
                : p.copyWith(
                    status: rec.status,
                    startAlerted: rec.startAlerted,
                    endAlerted: rec.endAlerted,
                  ),
          );
        }
      }
    }

    _savedLocations
      ..clear()
      ..addAll(_prefs!.getStringList(_locationsKey) ?? const []);

    autoFailOverdue();
    notifyListeners();
  }

  List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _save() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(
      _habitsKey,
      jsonEncode(_habits.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _plansKey,
      jsonEncode(_plans.map((e) => e.toJson()).toList()),
    );
    await prefs.setStringList(_locationsKey, _savedLocations.toList()..sort());
  }

  Habit? habitById(String id) {
    for (final h in _habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  ReplacementPlan? planById(String id) {
    for (final p in _plans) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<Habit> habitsOfType(HabitType type) =>
      _habits.where((h) => h.type == type).toList();

  List<ReplacementPlan> plansForDate(DateTime date) {
    final key = dateKey(date);
    return _plans.where((p) => p.date == key).toList();
  }

  List<ReplacementPlan> get todayPlans => plansForDate(now);

  List<ReplacementPlan> activeOvernightPlansFromBeforeToday() {
    final current = now;
    final todayKey = dateKey(current);
    final today = dateOnly(current);
    return _plans
        .where(
          (p) =>
              p.date != todayKey &&
              p.status == RecordStatus.pending &&
              !today.isAfter(p.endCalendarDay),
        )
        .toList();
  }

  ReplacementPlan? findParentPlanForSource(
    String sourceHabitId,
    DateTime date, {
    String? excludePlanId,
  }) {
    final dayPlans = plansForDate(date);
    final List<ReplacementPlan> preceding;
    if (excludePlanId != null) {
      final idx = dayPlans.indexWhere((p) => p.id == excludePlanId);
      preceding = idx == -1 ? dayPlans : dayPlans.sublist(0, idx);
    } else {
      preceding = dayPlans;
    }

    final source = habitById(sourceHabitId);
    if (source == null) return null;

    if (source.type == HabitType.bad) {
      for (final p in preceding) {
        if (p.sourceHabitId == sourceHabitId && p.parentPlanId == null) {
          return p;
        }
      }
      return null;
    }

    for (var i = preceding.length - 1; i >= 0; i--) {
      if (preceding[i].targetHabitId == sourceHabitId) {
        return preceding[i];
      }
    }
    return null;
  }

  bool isReplacementPlan(ReplacementPlan plan) {
    final src = habitById(plan.sourceHabitId);
    return src != null &&
        src.type == HabitType.bad &&
        plan.parentPlanId == null;
  }

  Habit? effectiveTriggerHabit(ReplacementPlan plan) {
    if (plan.parentPlanId != null) {
      final parent = planById(plan.parentPlanId!);
      if (parent != null &&
          habitById(plan.sourceHabitId)?.type == HabitType.bad) {
        return habitById(parent.targetHabitId);
      }
    }
    return habitById(plan.sourceHabitId);
  }

  String planKindTitle(ReplacementPlan plan) =>
      isReplacementPlan(plan) ? 'Thay thế thói quen' : 'Tiếp nối thói quen';

  bool _rebindAndCascadeDay(String dayKey, {bool flipOnCascade = false}) {
    bool changed = false;
    final dayDate = parseDateKey(dayKey);
    for (var i = 0; i < _plans.length; i++) {
      final p = _plans[i];
      if (p.date != dayKey) continue;

      final expectedParent = findParentPlanForSource(
        p.sourceHabitId,
        dayDate,
        excludePlanId: p.id,
      );
      final expectedParentId = expectedParent?.id;
      var updated = p;

      if (updated.parentPlanId != expectedParentId) {
        updated = updated.copyWith(parentPlanId: expectedParentId);
        changed = true;
      }

      if (expectedParent != null &&
          expectedParent.status == RecordStatus.failed &&
          updated.status != RecordStatus.failed) {
        updated = updated.copyWith(
          status: RecordStatus.failed,
          startAlerted: true,
          endAlerted: true,
        );
        changed = true;
        if (flipOnCascade) {
          _flippedHabitIds.add(updated.sourceHabitId);
          _flippedHabitIds.add(updated.targetHabitId);
          _flippedHabitIds.add(expectedParent.targetHabitId);
        }
      }

      _plans[i] = updated;
    }
    return changed;
  }

  Future<Habit> addHabit({
    required String name,
    required HabitType type,
  }) async {
    final habit = Habit(
      id: _uuid.v4(),
      name: name.trim(),
      type: type,
      createdAt: now,
    );
    _habits.add(habit);
    await _save();
    notifyListeners();
    return habit;
  }

  Future<void> updateHabit(
    String id, {
    required String name,
    required HabitType type,
  }) async {
    final idx = _habits.indexWhere((h) => h.id == id);
    if (idx == -1) return;
    _habits[idx] = _habits[idx].copyWith(name: name.trim(), type: type);
    await _save();
    notifyListeners();
  }

  Future<void> reorderHabits(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    if (oldIndex < 0 ||
        oldIndex >= _habits.length ||
        newIndex < 0 ||
        newIndex >= _habits.length ||
        oldIndex == newIndex) {
      return;
    }
    final moved = _habits.removeAt(oldIndex);
    _habits.insert(newIndex, moved);
    await _save();
    notifyListeners();
  }

  Future<void> deleteHabit(String id) async {
    _habits.removeWhere((h) => h.id == id);
    final affectedDates = _plans
        .where((p) => p.sourceHabitId == id || p.targetHabitId == id)
        .map((p) => p.date)
        .toSet();
    _plans.removeWhere((p) => p.sourceHabitId == id || p.targetHabitId == id);
    for (final d in affectedDates) {
      _rebindAndCascadeDay(d);
    }
    _flippedHabitIds.remove(id);
    await _save();
    notifyListeners();
  }

  Future<ReplacementPlan> addPlan({
    required String sourceHabitId,
    required String targetHabitId,
    required int startMinutes,
    required int endMinutes,
    required String location,
    DateTime? forDate,
  }) async {
    final targetDate = forDate ?? now;
    final dKey = dateKey(targetDate);
    final trimmedLoc = location.trim();
    final parent = findParentPlanForSource(sourceHabitId, targetDate);

    final plan = ReplacementPlan(
      id: _uuid.v4(),
      date: dKey,
      sourceHabitId: sourceHabitId,
      targetHabitId: targetHabitId,
      parentPlanId: parent?.id,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      location: trimmedLoc,
      createdAt: now,
      status: parent?.status == RecordStatus.failed
          ? RecordStatus.failed
          : RecordStatus.pending,
    );
    _plans.add(plan);
    if (trimmedLoc.isNotEmpty) {
      _savedLocations.add(trimmedLoc);
    }
    _rebindAndCascadeDay(dKey);
    await _save();
    notifyListeners();
    return planById(plan.id) ?? plan;
  }

  Future<void> updatePlan(
    String id, {
    required String sourceHabitId,
    required String targetHabitId,
    required int startMinutes,
    required int endMinutes,
    required String location,
  }) async {
    final idx = _plans.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    final trimmedLoc = location.trim();
    final dayKey = _plans[idx].date;
    _plans[idx] = _plans[idx].copyWith(
      sourceHabitId: sourceHabitId,
      targetHabitId: targetHabitId,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      location: trimmedLoc,
    );
    if (trimmedLoc.isNotEmpty) {
      _savedLocations.add(trimmedLoc);
    }
    _rebindAndCascadeDay(dayKey);
    await _save();
    notifyListeners();
  }

  Future<void> deletePlan(String id) async {
    final plan = planById(id);
    if (plan == null) return;
    final dayKey = plan.date;
    _plans.removeWhere((p) => p.id == id);
    _rebindAndCascadeDay(dayKey);
    await _save();
    notifyListeners();
  }

  Future<void> setStatus(
    String planId,
    RecordStatus status, {
    bool flipRelatedHabits = false,
  }) async {
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1) return;

    final current = _plans[idx];
    _plans[idx] = current.copyWith(
      status: status,
      endAlerted: status != RecordStatus.pending ? true : current.endAlerted,
    );

    if (flipRelatedHabits) {
      _flippedHabitIds.add(current.sourceHabitId);
      _flippedHabitIds.add(current.targetHabitId);
      if (current.parentPlanId != null) {
        final parent = planById(current.parentPlanId!);
        if (parent != null) {
          _flippedHabitIds.add(parent.targetHabitId);
        }
      }
    }

    _rebindAndCascadeDay(current.date, flipOnCascade: flipRelatedHabits);
    await _save();
    notifyListeners();
  }

  Future<void> markStartAlerted(String planId) async {
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1 || _plans[idx].startAlerted) return;
    _plans[idx] = _plans[idx].copyWith(startAlerted: true);
    await _save();
    notifyListeners();
  }

  Future<void> markEndAlerted(String planId) async {
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1 || _plans[idx].endAlerted) return;
    _plans[idx] = _plans[idx].copyWith(endAlerted: true);
    await _save();
    notifyListeners();
  }

  /// Marks any pending plan whose end calendar day is strictly before today as failed.
  bool autoFailOverdue() {
    final today = dateOnly(now);
    bool changed = false;
    final affectedDates = <String>{};

    for (var i = 0; i < _plans.length; i++) {
      final p = _plans[i];
      if (p.status == RecordStatus.pending && today.isAfter(p.endCalendarDay)) {
        _plans[i] = p.copyWith(
          status: RecordStatus.failed,
          startAlerted: true,
          endAlerted: true,
        );
        affectedDates.add(p.date);
        changed = true;
      }
    }

    for (final d in affectedDates) {
      if (_rebindAndCascadeDay(d)) {
        changed = true;
      }
    }

    if (changed) {
      _save();
      notifyListeners();
    }
    return changed;
  }

  bool planInvolvesHabit(ReplacementPlan p, String habitId) {
    if (p.sourceHabitId == habitId || p.targetHabitId == habitId) return true;
    final eff = effectiveTriggerHabit(p);
    return eff?.id == habitId;
  }

  List<ReplacementPlan> plansForHabit(String habitId) =>
      _plans.where((p) => planInvolvesHabit(p, habitId)).toList();

  RecordStatus? statusForHabitOnDate(String habitId, DateTime date) {
    final related = plansForDate(date)
        .where((p) => planInvolvesHabit(p, habitId))
        .toList();
    if (related.isEmpty) return null;

    bool hasCompleted = false;
    for (final p in related) {
      if (p.status == RecordStatus.failed) return RecordStatus.failed;
      if (p.status == RecordStatus.completed) hasCompleted = true;
    }
    return hasCompleted ? RecordStatus.completed : RecordStatus.pending;
  }

  List<ReplacementPlan> repeatablePlanTemplates() {
    final seen = <String>{};
    final result = <ReplacementPlan>[];
    for (var i = _plans.length - 1; i >= 0; i--) {
      final p = _plans[i];
      if (habitById(p.sourceHabitId) == null ||
          habitById(p.targetHabitId) == null) {
        continue;
      }
      final sig =
          '${p.sourceHabitId}|${p.targetHabitId}|${p.startMinutes}|${p.endMinutes}|${p.location}';
      if (seen.add(sig)) {
        result.add(p);
      }
    }
    return result;
  }

  List<ReplacementPlan> pendingPlansForReminder() {
    return [
      ...activeOvernightPlansFromBeforeToday(),
      ...todayPlans.where((p) => p.status == RecordStatus.pending),
    ];
  }
}
