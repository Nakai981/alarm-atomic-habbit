import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/replacement_plan.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import 'atoms_background.dart';
import 'plan_narrative_text.dart';

class UnlockReminderSheet extends StatelessWidget {
  const UnlockReminderSheet({super.key, required this.plans});

  final List<ReplacementPlan> plans;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final now = store.now;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AtomsSheetHeader(title: 'Bạn đã thay đổi thói quen chưa?'),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: plans.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final p = plans[index];
                  final startDt = p.startDateTime;
                  final endDt = p.endDateTime;
                  final isActive = !now.isBefore(startDt) && now.isBefore(endDt);
                  final info = isActive
                      ? 'Còn lại: ${formatDuration(endDt.difference(now))}'
                      : 'Khung giờ: ${formatPlanTimeVi(p.startMinutes)} – ${formatPlanTimeVi(p.endMinutes)}';
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: ShapeDecoration(
                      color: Colors.white,
                      shape: AppTheme.squircle(
                        radius: 34,
                        side: const BorderSide(color: AppTheme.border),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PlanNarrativeText(plan: p, fontSize: 14),
                        const SizedBox(height: 6),
                        Text(
                          info,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isActive ? AppTheme.primary : AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đã hiểu'),
            ),
          ],
        ),
      ),
    );
  }
}
