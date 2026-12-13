import 'package:flutter/material.dart';

enum HabitType {
  good,
  bad,
  neutral;

  String get symbol => switch (this) {
    HabitType.good => '+',
    HabitType.bad => '-',
    HabitType.neutral => '=',
  };

  String get label => switch (this) {
    HabitType.good => 'Thói quen tốt',
    HabitType.bad => 'Thói quen xấu',
    HabitType.neutral => 'Trung tính',
  };

  Color get color => switch (this) {
    HabitType.good => const Color(0xFF1E8E5A),
    HabitType.bad => const Color(0xFFDC3E2A),
    HabitType.neutral => const Color(0xFF6E6A63),
  };

  IconData get icon => switch (this) {
    HabitType.good => Icons.trending_up_rounded,
    HabitType.bad => Icons.trending_down_rounded,
    HabitType.neutral => Icons.drag_handle_rounded,
  };
}

class Habit {
  Habit({
    required this.id,
    required this.name,
    required this.type,
    required this.createdAt,
  });

  final String id;
  final String name;
  final HabitType type;
  final DateTime createdAt;

  Habit copyWith({String? name, HabitType? type}) {
    return Habit(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Habit.fromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'] as String,
      name: json['name'] as String,
      type: HabitType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => HabitType.neutral,
      ),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
