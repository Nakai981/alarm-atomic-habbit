import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/habit_store.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final store = HabitStore();
  await store.load();
  await NotificationService.instance.init();

  runApp(
    DevicePreview(
      enabled: kIsWeb,
      defaultDevice: Devices.ios.iPhone13,
      builder: (_) => ChangeNotifierProvider<HabitStore>.value(
        value: store,
        child: const AlarmAtomicHabitApp(),
      ),
    ),
  );
}
