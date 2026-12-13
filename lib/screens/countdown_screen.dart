import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/daily_record.dart';
import '../models/replacement_plan.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/atom_celebration_overlay.dart';
import '../widgets/atoms_background.dart';
import '../widgets/atoms_icons.dart';
import '../widgets/plan_narrative_text.dart';

class CountdownScreen extends StatefulWidget {
  const CountdownScreen({super.key, required this.planId});

  final String planId;

  @override
  State<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends State<CountdownScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final plan = store.planById(widget.planId);

    if (plan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Đếm ngược')),
        body: const Center(child: Text('Kế hoạch không tồn tại.')),
      );
    }

    final now = store.now;
    final startDt = plan.startDateTime;
    final endDt = plan.endDateTime;
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    Widget content = Scaffold(
      backgroundColor: AppTheme.background,
      body: AtomsBackground(
        child: Column(
          children: [
            AppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: AppTheme.ink,
              title: Text(store.planKindTitle(plan)),
              actions: [
                if (plan.location.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Center(
                      child: Text(
                        plan.location,
                        style: const TextStyle(color: AppTheme.muted),
                      ),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 6,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PlanNarrativeText(
                        plan: plan,
                        textAlign: TextAlign.center,
                        fontSize: 14.5,
                      ),
                      const SizedBox(height: 14),
                      _buildTimerBody(
                        context,
                        store,
                        plan,
                        now,
                        startDt,
                        endDt,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (isPortrait) {
      content = RotatedBox(quarterTurns: 1, child: content);
    }
    return content;
  }

  Widget _buildTimerBody(
    BuildContext context,
    HabitStore store,
    ReplacementPlan plan,
    DateTime now,
    DateTime startDt,
    DateTime endDt,
  ) {
    if (now.isBefore(startDt)) {
      final untilStart = startDt.difference(now);
      return AtomOrbitRing(
        progress: 0.0,
        size: 154,
        color: AppTheme.amber,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Bắt đầu sau',
              style: TextStyle(color: AppTheme.muted, fontSize: 12),
            ),
            const SizedBox(height: 2),
            Text(
              formatDuration(untilStart),
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 25,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    if (now.isBefore(endDt)) {
      final remaining = endDt.difference(now);
      final totalSeconds = endDt.difference(startDt).inSeconds;
      final elapsedSeconds = now.difference(startDt).inSeconds;
      final progress = totalSeconds > 0
          ? (elapsedSeconds / totalSeconds).clamp(0.0, 1.0)
          : 1.0;

      return AtomOrbitRing(
        progress: progress,
        size: 160,
        color: AppTheme.primary,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Còn lại',
              style: TextStyle(color: AppTheme.muted, fontSize: 12),
            ),
            const SizedBox(height: 2),
            Text(
              formatDuration(remaining),
              style: const TextStyle(
                color: AppTheme.ink,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Đã kết thúc',
          style: TextStyle(
            color: AppTheme.ink,
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (plan.status == RecordStatus.completed)
          const Text(
            'Đã hoàn thành',
            style: TextStyle(
              color: AppTheme.good,
              fontSize: 16.5,
              fontWeight: FontWeight.w600,
            ),
          )
        else if (plan.status == RecordStatus.failed)
          const Text(
            'Chưa hoàn thành',
            style: TextStyle(
              color: AppTheme.bad,
              fontSize: 16.5,
              fontWeight: FontWeight.w600,
            ),
          )
        else ...[
          const Text(
            'Bạn đã hoàn thành thói quen này chưa?',
            style: TextStyle(color: AppTheme.muted, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.bad, width: 1.5),
                  foregroundColor: AppTheme.bad,
                ),
                onPressed: () async {
                  await store.setStatus(
                    plan.id,
                    RecordStatus.failed,
                    flipRelatedHabits: true,
                  );
                  await NotificationService.instance.rescheduleAll(store);
                },
                child: const Text('Chưa hoàn thành'),
              ),
              const SizedBox(width: 14),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.good, width: 1.5),
                  foregroundColor: AppTheme.good,
                ),
                onPressed: () async {
                  AtomCelebration.show(context);
                  await store.setStatus(
                    plan.id,
                    RecordStatus.completed,
                    flipRelatedHabits: true,
                  );
                  await NotificationService.instance.rescheduleAll(store);
                },
                child: const Text('Đã hoàn thành'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
