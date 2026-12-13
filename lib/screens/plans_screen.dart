import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/daily_record.dart';
import '../models/replacement_plan.dart';
import '../services/notification_service.dart';
import '../services/scheduler_service.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/atom_celebration_overlay.dart';
import '../widgets/atoms_background.dart';
import '../widgets/atoms_icons.dart';
import '../widgets/plan_item_card.dart';
import 'alarm_screen.dart';
import 'countdown_screen.dart';
import 'plan_form_sheet.dart';

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final now = store.now;
    final overnightPlans = store.activeOvernightPlansFromBeforeToday();
    final todayPlans = store.todayPlans;
    final isEmpty = overnightPlans.isEmpty && todayPlans.isEmpty;

    return AtomsBackground(
      child: Column(
        children: [
          AtomsTopBar(
            title: 'Thay thế',
            trailing: AtomsHeaderAddButton(
              tooltip: 'Tạo kế hoạch',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const PlanFormSheet(),
              ),
            ),
          ),
          _AtomsWeekStrip(now: now, store: store),
          Expanded(
            child: isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AtomsAppLogo(size: 52),
                          SizedBox(height: 16),
                          Text(
                            'Hôm nay chưa có kế hoạch.\nNhấn + ở góc trên để tạo mới.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 14,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.only(top: 8, bottom: 108),
                    children: [
                      if (overnightPlans.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(18, 4, 18, 4),
                          child: Text(
                            'Từ hôm qua',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                        for (final plan in overnightPlans)
                          PlanItemCard(
                            key: ValueKey(plan.id),
                            plan: plan,
                            onTap: () => _openCountdown(context, plan),
                            onLongPress: () => _showPlanActions(context, plan),
                            onMoreTap: () => _showPlanActions(context, plan),
                            onHoldComplete: (origin) =>
                                _completePlan(context, plan, origin: origin),
                          ),
                        const SizedBox(height: 6),
                      ],
                      for (final plan in todayPlans)
                        PlanItemCard(
                          key: ValueKey(plan.id),
                          plan: plan,
                          onTap: () => _openCountdown(context, plan),
                          onLongPress: () => _showPlanActions(context, plan),
                          onMoreTap: () => _showPlanActions(context, plan),
                          onHoldComplete: (origin) =>
                              _completePlan(context, plan, origin: origin),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _completePlan(
    BuildContext context,
    ReplacementPlan plan, {
    Offset? origin,
  }) async {
    AtomCelebration.show(context, origin: origin);
    final store = context.read<HabitStore>();
    await store.setStatus(
      plan.id,
      RecordStatus.completed,
      flipRelatedHabits: true,
    );
    await NotificationService.instance.rescheduleAll(store);
  }

  void _openCountdown(BuildContext context, ReplacementPlan plan) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CountdownScreen(planId: plan.id),
      ),
    );
  }

  Future<void> _showPlanActions(
    BuildContext context,
    ReplacementPlan plan,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AtomsSheetHeader(title: 'Tùy chọn kế hoạch'),
              const SizedBox(height: 12),
              Container(
                decoration: ShapeDecoration(
                  color: Colors.white,
                  shape: AppTheme.squircle(
                    radius: 34,
                    side: const BorderSide(color: AppTheme.border),
                  ),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.notifications_none_outlined,
                        color: AppTheme.primary,
                      ),
                      title: const Text('Thử chuông'),
                      onTap: () => Navigator.pop(ctx, 'test_alarm'),
                    ),
                    const Divider(height: 1, color: AppTheme.border),
                    ListTile(
                      leading: const Icon(Icons.check, color: AppTheme.good),
                      title: const Text('Đánh dấu Hoàn thành'),
                      onTap: () => Navigator.pop(ctx, 'mark_completed'),
                    ),
                    const Divider(height: 1, color: AppTheme.border),
                    ListTile(
                      leading: const Icon(Icons.close, color: AppTheme.bad),
                      title: const Text('Đánh dấu Chưa hoàn thành'),
                      onTap: () => Navigator.pop(ctx, 'mark_failed'),
                    ),
                    const Divider(height: 1, color: AppTheme.border),
                    ListTile(
                      leading: const Icon(
                        Icons.edit_outlined,
                        color: AppTheme.ink,
                      ),
                      title: const Text('Sửa kế hoạch'),
                      onTap: () => Navigator.pop(ctx, 'edit'),
                    ),
                    const Divider(height: 1, color: AppTheme.border),
                    ListTile(
                      leading: const Icon(
                        Icons.delete_outline,
                        color: AppTheme.bad,
                      ),
                      title: const Text(
                        'Xóa kế hoạch',
                        style: TextStyle(color: AppTheme.bad),
                      ),
                      onTap: () => Navigator.pop(ctx, 'delete'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    final store = context.read<HabitStore>();
    switch (action) {
      case 'test_alarm':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => AlarmScreen(plan: plan, phase: AlarmPhase.end),
          ),
        );
      case 'mark_completed':
        AtomCelebration.show(context);
        await store.setStatus(
          plan.id,
          RecordStatus.completed,
          flipRelatedHabits: true,
        );
        await NotificationService.instance.rescheduleAll(store);
      case 'mark_failed':
        await store.setStatus(
          plan.id,
          RecordStatus.failed,
          flipRelatedHabits: true,
        );
        await NotificationService.instance.rescheduleAll(store);
      case 'edit':
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => PlanFormSheet(existing: plan),
        );
      case 'delete':
        await store.deletePlan(plan.id);
        await NotificationService.instance.rescheduleAll(store);
    }
  }
}

/// Signature Atoms 7-day horizontal week strip with dark pill around today's date.
class _AtomsWeekStrip extends StatelessWidget {
  const _AtomsWeekStrip({required this.now, required this.store});

  final DateTime now;
  final HabitStore store;

  @override
  Widget build(BuildContext context) {
    final weekDays = currentWeekDays(now);
    final today = dateOnly(now);
    const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        children: List.generate(7, (i) {
          final day = weekDays[i];
          final isToday = day == today;
          final dayNum = day.day.toString().padLeft(2, '0');
          final dayPlans = store.plansForDate(day);

          Color? dotColor;
          if (!isToday && dayPlans.isNotEmpty) {
            if (dayPlans.any((p) => p.status == RecordStatus.failed)) {
              dotColor = AppTheme.bad;
            } else if (dayPlans.every(
              (p) => p.status == RecordStatus.completed,
            )) {
              dotColor = AppTheme.good;
            }
          }

          return Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isToday ? 'H.nay' : labels[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                    color: isToday ? AppTheme.ink : AppTheme.muted,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: isToday
                      ? BoxDecoration(
                          color: AppTheme.ink,
                          borderRadius: BorderRadius.circular(11),
                        )
                      : null,
                  child: Text(
                    dayNum,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                      color: isToday ? Colors.white : AppTheme.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                if (isToday)
                  Container(height: 1.6, width: 32, color: AppTheme.ink)
                else if (dotColor != null)
                  Container(
                    width: 4,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 1),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dotColor,
                    ),
                  )
                else
                  const SizedBox(height: 1.6),
              ],
            ),
          );
        }),
      ),
    );
  }
}
