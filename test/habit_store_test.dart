import 'package:alarm_atomic_habit/data/habit_store.dart';
import 'package:alarm_atomic_habit/models/daily_record.dart';
import 'package:alarm_atomic_habit/models/habit.dart';
import 'package:alarm_atomic_habit/widgets/plan_narrative_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('per-day renewal keeps past plans in history and templates while new day starts empty', () async {
    var now = DateTime(2026, 12, 12, 10, 0);
    final store = HabitStore(clock: () => now);
    await store.load();

    final bad = await store.addHabit(name: 'Lướt điện thoại', type: HabitType.bad);
    final good = await store.addHabit(name: 'Đọc sách', type: HabitType.good);
    await store.addPlan(
      sourceHabitId: bad.id,
      targetHabitId: good.id,
      startMinutes: 20 * 60,
      endMinutes: 21 * 60,
      location: 'Phòng ngủ',
    );

    now = DateTime(2026, 12, 13, 9, 0);
    expect(store.todayPlans, isEmpty);
    expect(store.plansForDate(DateTime(2026, 12, 12)).length, 1);
    expect(store.repeatablePlanTemplates().length, 1);
    expect(store.savedLocations, ['Phòng ngủ']);
  });

  test('narrative generation covers replacement, chained bad habit, and neutral/good continuation', () async {
    final now = DateTime(2026, 12, 13, 21, 0);
    final store = HabitStore(clock: () => now);
    await store.load();

    final badA = await store.addHabit(name: 'Lướt điện thoại', type: HabitType.bad);
    final goodC = await store.addHabit(name: 'Đọc sách', type: HabitType.good);
    final goodB = await store.addHabit(name: 'Viết nhật ký', type: HabitType.good);
    final neutralD = await store.addHabit(name: 'Uống nước', type: HabitType.neutral);
    final goodE = await store.addHabit(name: 'Thiền', type: HabitType.good);

    final plan1 = await store.addPlan(
      sourceHabitId: badA.id,
      targetHabitId: goodC.id,
      startMinutes: 22 * 60 + 36,
      endMinutes: 22 * 60 + 38,
      location: 'Phòng ngủ',
    );
    expect(store.isReplacementPlan(plan1), isTrue);
    expect(
      buildPlanPlainNarrative(plan1, store),
      "Tôi đã thay đổi 'Lướt điện thoại' thành 'Đọc sách' vào 22h36 tới 22h38 tại Phòng ngủ",
    );

    final plan2 = await store.addPlan(
      sourceHabitId: badA.id,
      targetHabitId: goodB.id,
      startMinutes: 22 * 60 + 40,
      endMinutes: 23 * 60,
      location: 'Bàn học',
    );
    expect(plan2.parentPlanId, plan1.id);
    expect(store.isReplacementPlan(plan2), isFalse);
    expect(
      buildPlanPlainNarrative(plan2, store),
      "Sau khi tôi làm 'Đọc sách' thì tôi sẽ làm tiếp 'Viết nhật ký' vào 22h40 tới 23h00 tại Bàn học",
    );

    final plan3 = await store.addPlan(
      sourceHabitId: neutralD.id,
      targetHabitId: goodE.id,
      startMinutes: 7 * 60,
      endMinutes: 7 * 60 + 15,
      location: 'Phòng khách',
    );
    expect(store.isReplacementPlan(plan3), isFalse);
    expect(
      buildPlanPlainNarrative(plan3, store),
      "Sau khi tôi làm 'Uống nước' thì tôi sẽ làm tiếp 'Thiền' vào 07h00 tới 07h15 tại Phòng khách",
    );
  });

  test('cascade failure marks dependent chained plans as failed when parent fails', () async {
    final now = DateTime(2026, 12, 13, 21, 0);
    final store = HabitStore(clock: () => now);
    await store.load();

    final badA = await store.addHabit(name: 'Lướt điện thoại', type: HabitType.bad);
    final goodC = await store.addHabit(name: 'Đọc sách', type: HabitType.good);
    final goodB = await store.addHabit(name: 'Viết nhật ký', type: HabitType.good);

    final plan1 = await store.addPlan(
      sourceHabitId: badA.id,
      targetHabitId: goodC.id,
      startMinutes: 22 * 60,
      endMinutes: 22 * 60 + 10,
      location: 'Phòng ngủ',
    );
    final plan2 = await store.addPlan(
      sourceHabitId: badA.id,
      targetHabitId: goodB.id,
      startMinutes: 22 * 60 + 15,
      endMinutes: 22 * 60 + 30,
      location: 'Bàn học',
    );

    await store.setStatus(plan1.id, RecordStatus.failed, flipRelatedHabits: true);

    expect(store.planById(plan1.id)!.status, RecordStatus.failed);
    expect(store.planById(plan2.id)!.status, RecordStatus.failed);
    expect(store.statusForHabitOnDate(goodB.id, now), RecordStatus.failed);
  });

  test('overnight 24h plan belongs to creation day and only auto-fails after endCalendarDay', () async {
    var now = DateTime(2026, 12, 13, 21, 0);
    final store = HabitStore(clock: () => now);
    await store.load();

    final bad = await store.addHabit(name: 'Thức khuya', type: HabitType.bad);
    final good = await store.addHabit(name: 'Ngủ đúng giờ', type: HabitType.good);

    final plan = await store.addPlan(
      sourceHabitId: bad.id,
      targetHabitId: good.id,
      startMinutes: 22 * 60,
      endMinutes: 22 * 60 + 1440, // 22:00 next day (24h window)
      location: 'Phòng ngủ',
    );

    expect(plan.endCalendarDay, DateTime(2026, 12, 14));
    expect(store.plansForDate(DateTime(2026, 12, 13)).length, 1);

    // At 14/12 10:00, still within the 24h window -> not overdue.
    now = DateTime(2026, 12, 14, 10, 0);
    expect(store.autoFailOverdue(), isFalse);
    expect(store.planById(plan.id)!.status, RecordStatus.pending);

    // At 15/12 08:00, past endCalendarDay -> auto-failed.
    now = DateTime(2026, 12, 15, 8, 0);
    expect(store.autoFailOverdue(), isTrue);
    expect(store.planById(plan.id)!.status, RecordStatus.failed);
    expect(
      store.statusForHabitOnDate(good.id, DateTime(2026, 12, 13)),
      RecordStatus.failed,
    );
  });

  test('reorderHabits updates order and persists across reloads', () async {
    final now = DateTime(2026, 12, 13, 12, 0);
    final store = HabitStore(clock: () => now);
    await store.load();

    final h1 = await store.addHabit(name: 'H1', type: HabitType.bad);
    final h2 = await store.addHabit(name: 'H2', type: HabitType.good);
    final h3 = await store.addHabit(name: 'H3', type: HabitType.neutral);

    await store.reorderHabits(0, 3);
    expect(store.habits.map((h) => h.id).toList(), [h2.id, h3.id, h1.id]);

    await store.reorderHabits(2, 0);
    expect(store.habits.map((h) => h.id).toList(), [h1.id, h2.id, h3.id]);

    await store.reorderHabits(0, 3);
    final reloaded = HabitStore(clock: () => now);
    await reloaded.load();
    expect(reloaded.habits.map((h) => h.id).toList(), [h2.id, h3.id, h1.id]);
  });
}
