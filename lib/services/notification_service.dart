import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/habit_store.dart';
import '../models/daily_record.dart';
import '../widgets/plan_narrative_text.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (kIsWeb || _initialized) return;

    tz_data.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (_) {
      // Fallback to UTC if local timezone lookup fails.
    }

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(settings: settings);

    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    await iosPlugin?.requestPermissions(alert: true, badge: true, sound: true);

    _initialized = true;
  }

  Future<void> rescheduleAll(HabitStore store) async {
    if (kIsWeb) return;
    if (!_initialized) await init();

    await _plugin.cancelAll();

    const details = NotificationDetails(
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );

    final nowTz = tz.TZDateTime.now(tz.local);
    int idCounter = 100;

    for (final plan in store.plans) {
      if (plan.status != RecordStatus.pending) continue;

      final kindTitle = store.planKindTitle(plan);
      final narrative = buildPlanPlainNarrative(plan, store);
      final startTz = tz.TZDateTime.from(plan.startDateTime, tz.local);
      final endTz = tz.TZDateTime.from(plan.endDateTime, tz.local);

      if (startTz.isAfter(nowTz)) {
        await _plugin.zonedSchedule(
          id: idCounter++,
          title: 'Bắt đầu: $kindTitle',
          body: narrative,
          scheduledDate: startTz,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      }

      if (endTz.isAfter(nowTz)) {
        await _plugin.zonedSchedule(
          id: idCounter++,
          title: 'Kết thúc: $kindTitle',
          body: '$narrative — Bạn đã hoàn thành chưa?',
          scheduledDate: endTz,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      }
    }
  }
}
