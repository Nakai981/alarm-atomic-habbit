enum RecordStatus { pending, completed, failed }

class DailyRecord {
  DailyRecord({
    required this.planId,
    required this.date,
    this.status = RecordStatus.pending,
    this.startAlerted = false,
    this.endAlerted = false,
  });

  final String planId;
  final String date; // yyyy-MM-dd
  final RecordStatus status;
  final bool startAlerted;
  final bool endAlerted;

  DailyRecord copyWith({
    RecordStatus? status,
    bool? startAlerted,
    bool? endAlerted,
  }) {
    return DailyRecord(
      planId: planId,
      date: date,
      status: status ?? this.status,
      startAlerted: startAlerted ?? this.startAlerted,
      endAlerted: endAlerted ?? this.endAlerted,
    );
  }

  Map<String, dynamic> toJson() => {
    'planId': planId,
    'date': date,
    'status': status.name,
    'startAlerted': startAlerted,
    'endAlerted': endAlerted,
  };

  factory DailyRecord.fromJson(Map<String, dynamic> json) {
    return DailyRecord(
      planId: json['planId'] as String,
      date: json['date'] as String,
      status: RecordStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => RecordStatus.pending,
      ),
      startAlerted: (json['startAlerted'] as bool?) ?? false,
      endAlerted: (json['endAlerted'] as bool?) ?? false,
    );
  }
}
