import '../utils/time_utils.dart';
import 'daily_record.dart';

class ReplacementPlan {
  ReplacementPlan({
    required this.id,
    required this.date,
    required this.sourceHabitId,
    required this.targetHabitId,
    this.parentPlanId,
    required this.startMinutes,
    required this.endMinutes,
    required this.location,
    required this.createdAt,
    this.status = RecordStatus.pending,
    this.startAlerted = false,
    this.endAlerted = false,
  }) : assert(
         endMinutes > startMinutes && endMinutes - startMinutes <= 1440,
         'endMinutes must be > startMinutes and within 24 hours (1440 mins)',
       );

  final String id;
  final String date; // yyyy-MM-dd
  final String sourceHabitId;
  final String targetHabitId;
  final String? parentPlanId;
  final int startMinutes;
  final int endMinutes;
  final String location;
  final DateTime createdAt;
  final RecordStatus status;
  final bool startAlerted;
  final bool endAlerted;

  // Backward-compatible getters.
  String get badHabitId => sourceHabitId;
  String get goodHabitId => targetHabitId;

  DateTime get planDay => parseDateKey(date);
  DateTime get startDateTime => dateAtMinutes(planDay, startMinutes);
  DateTime get endDateTime => dateAtMinutes(planDay, endMinutes);
  DateTime get endCalendarDay =>
      dateOnly(endDateTime.subtract(const Duration(seconds: 1)));
  bool get isOvernight => endMinutes > 1440;

  static const Object _unset = Object();

  ReplacementPlan copyWith({
    String? sourceHabitId,
    String? targetHabitId,
    Object? parentPlanId = _unset,
    int? startMinutes,
    int? endMinutes,
    String? location,
    RecordStatus? status,
    bool? startAlerted,
    bool? endAlerted,
  }) {
    return ReplacementPlan(
      id: id,
      date: date,
      sourceHabitId: sourceHabitId ?? this.sourceHabitId,
      targetHabitId: targetHabitId ?? this.targetHabitId,
      parentPlanId: identical(parentPlanId, _unset)
          ? this.parentPlanId
          : parentPlanId as String?,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      location: location ?? this.location,
      createdAt: createdAt,
      status: status ?? this.status,
      startAlerted: startAlerted ?? this.startAlerted,
      endAlerted: endAlerted ?? this.endAlerted,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'sourceHabitId': sourceHabitId,
    'targetHabitId': targetHabitId,
    'parentPlanId': parentPlanId,
    'startMinutes': startMinutes,
    'endMinutes': endMinutes,
    'location': location,
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
    'startAlerted': startAlerted,
    'endAlerted': endAlerted,
  };

  factory ReplacementPlan.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.parse(json['createdAt'] as String);
    final statusStr = json['status'] as String?;
    return ReplacementPlan(
      id: json['id'] as String,
      date: (json['date'] as String?) ?? dateKey(createdAt),
      sourceHabitId: (json['sourceHabitId'] ?? json['badHabitId']) as String,
      targetHabitId: (json['targetHabitId'] ?? json['goodHabitId']) as String,
      parentPlanId: json['parentPlanId'] as String?,
      startMinutes: json['startMinutes'] as int,
      endMinutes: json['endMinutes'] as int,
      location: (json['location'] as String?) ?? '',
      createdAt: createdAt,
      status: RecordStatus.values.firstWhere(
        (e) => e.name == statusStr,
        orElse: () => RecordStatus.pending,
      ),
      startAlerted: (json['startAlerted'] as bool?) ?? false,
      endAlerted: (json['endAlerted'] as bool?) ?? false,
    );
  }
}
