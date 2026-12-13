import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final DateFormat _dateKeyFormat = DateFormat('yyyy-MM-dd');
final DateFormat _displayDateFormat = DateFormat('dd/MM/yyyy');

String dateKey(DateTime dt) =>
    _dateKeyFormat.format(DateTime(dt.year, dt.month, dt.day));

DateTime parseDateKey(String key) {
  final parts = key.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

String formatDisplayDate(DateTime dt) => _displayDateFormat.format(dt);

DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

int minutesSinceMidnight(DateTime dt) => dt.hour * 60 + dt.minute;

int timeOfDayToMinutes(TimeOfDay tod) => tod.hour * 60 + tod.minute;

TimeOfDay minutesToTimeOfDay(int minutes) =>
    TimeOfDay(hour: (minutes ~/ 60) % 24, minute: minutes % 60);

String formatMinutes(int minutes) {
  final normalized = minutes % 1440;
  final h = (normalized ~/ 60).toString().padLeft(2, '0');
  final m = (normalized % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

String formatPlanTimeVi(int minutes) {
  final isNextDay = minutes >= 1440;
  final normalized = minutes % 1440;
  final h = (normalized ~/ 60).toString().padLeft(2, '0');
  final m = (normalized % 60).toString().padLeft(2, '0');
  return isNextDay ? '${h}h$m (hôm sau)' : '${h}h$m';
}

String formatDuration(Duration d) {
  final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
  final h = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
  final m = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
  final s = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

DateTime dateAtMinutes(DateTime day, int minutes) {
  return DateTime(day.year, day.month, day.day).add(Duration(minutes: minutes));
}

List<DateTime> currentWeekDays(DateTime now) {
  final today = dateOnly(now);
  final monday = today.subtract(Duration(days: today.weekday - DateTime.monday));
  return List<DateTime>.generate(7, (i) => monday.add(Duration(days: i)));
}
