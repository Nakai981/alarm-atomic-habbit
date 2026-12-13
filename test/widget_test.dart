import 'package:alarm_atomic_habit/app.dart';
import 'package:alarm_atomic_habit/data/habit_store.dart';
import 'package:alarm_atomic_habit/models/daily_record.dart';
import 'package:alarm_atomic_habit/models/habit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App shows Atoms dock, opens PlanFormSheet, and supports hold-to-complete celebration', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 12, 13, 10, 0);
    final store = HabitStore(clock: () => now);
    await store.load();
    final bad = await store.addHabit(name: 'Lướt điện thoại', type: HabitType.bad);
    final good = await store.addHabit(name: 'Đọc sách', type: HabitType.good);
    final plan = await store.addPlan(
      sourceHabitId: bad.id,
      targetHabitId: good.id,
      startMinutes: 20 * 60,
      endMinutes: 21 * 60,
      location: 'Phòng ngủ',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<HabitStore>.value(
        value: store,
        child: const AlarmAtomicHabitApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Dismiss unlock reminder sheet if opened.
    if (find.text('Đã hiểu').evaluate().isNotEmpty) {
      await tester.tap(find.text('Đã hiểu'));
      await tester.pumpAndSettle();
    }

    expect(find.byTooltip('Thói quen'), findsOneWidget);
    expect(find.byTooltip('Thay thế'), findsOneWidget);
    expect(find.byTooltip('Lịch sử'), findsOneWidget);

    await tester.tap(find.byTooltip('Thay thế'));
    await tester.pumpAndSettle();

    // Test hold-to-complete pebble (550ms) + celebration overlay.
    final pebble = find.byTooltip('Giữ để hoàn thành');
    expect(pebble, findsOneWidget);
    final gesture = await tester.startGesture(tester.getCenter(pebble));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(store.planById(plan.id)!.status, RecordStatus.completed);

    // Open PlanFormSheet cleanly.
    await tester.tap(find.byTooltip('Tạo kế hoạch'));
    await tester.pumpAndSettle();

    expect(find.text('Kế hoạch tiếp nối thói quen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
