import 'dart:async';
import 'dart:collection';

import '../data/habit_store.dart';
import '../models/daily_record.dart';
import '../models/replacement_plan.dart';

enum AlarmPhase { start, end }

class AlarmEvent {
  AlarmEvent({required this.plan, required this.phase});

  final ReplacementPlan plan;
  final AlarmPhase phase;
}

class SchedulerService {
  SchedulerService({
    required HabitStore store,
    required Future<void> Function(AlarmEvent event) onAlarm,
  }) : _store = store,
       _onAlarm = onAlarm;

  final HabitStore _store;
  final Future<void> Function(AlarmEvent event) _onAlarm;

  Timer? _timer;
  final Queue<AlarmEvent> _queue = Queue<AlarmEvent>();
  bool _showing = false;

  void start() {
    _timer?.cancel();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    _store.autoFailOverdue();
    final now = _store.now;

    for (final plan in _store.plans) {
      if (plan.status != RecordStatus.pending) continue;
      final startDt = plan.startDateTime;
      final endDt = plan.endDateTime;

      if (!now.isBefore(startDt) &&
          now.isBefore(endDt) &&
          !plan.startAlerted) {
        await _store.markStartAlerted(plan.id);
        _enqueue(AlarmEvent(plan: plan, phase: AlarmPhase.start));
      } else if (!now.isBefore(endDt) && !plan.endAlerted) {
        await _store.markEndAlerted(plan.id);
        _enqueue(AlarmEvent(plan: plan, phase: AlarmPhase.end));
      }
    }
  }

  void _enqueue(AlarmEvent event) {
    _queue.add(event);
    _drain();
  }

  Future<void> _drain() async {
    if (_showing || _queue.isEmpty) return;
    _showing = true;
    try {
      while (_queue.isNotEmpty) {
        final event = _queue.removeFirst();
        final latest = _store.planById(event.plan.id);
        if (latest == null || latest.status != RecordStatus.pending) {
          continue;
        }
        await _onAlarm(AlarmEvent(plan: latest, phase: event.phase));
      }
    } finally {
      _showing = false;
    }
  }
}
