import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/daily_record.dart';
import '../models/replacement_plan.dart';
import '../services/alarm_service.dart';
import '../services/notification_service.dart';
import '../services/scheduler_service.dart';
import '../theme/app_theme.dart';
import '../widgets/atom_celebration_overlay.dart';
import '../widgets/atoms_background.dart';
import '../widgets/atoms_icons.dart';
import '../widgets/plan_narrative_text.dart';

class AlarmScreen extends StatefulWidget {
  const AlarmScreen({
    super.key,
    required this.plan,
    required this.phase,
  });

  final ReplacementPlan plan;
  final AlarmPhase phase;

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen>
    with SingleTickerProviderStateMixin {
  final AlarmService _alarm = AlarmService();
  late final AnimationController _bellController;

  @override
  void initState() {
    super.initState();
    _bellController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..repeat(reverse: true);
    _alarm.start();
  }

  @override
  void dispose() {
    _bellController.dispose();
    _alarm.dispose();
    super.dispose();
  }

  Future<void> _answer(RecordStatus status) async {
    await _alarm.stop();
    if (!mounted) return;
    if (status == RecordStatus.completed) {
      AtomCelebration.show(context);
    }
    final store = context.read<HabitStore>();
    await store.setStatus(
      widget.plan.id,
      status,
      flipRelatedHabits: true,
    );
    await NotificationService.instance.rescheduleAll(store);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _dismissStart() async {
    await _alarm.stop();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final kindTitle = store.planKindTitle(widget.plan);
    final isEnd = widget.phase == AlarmPhase.end;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: AtomsBackground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  AtomOrbitRing(
                    progress: isEnd ? 1.0 : 0.78,
                    size: 128,
                    color: isEnd ? AppTheme.good : AppTheme.amber,
                    child: AnimatedBuilder(
                      animation: _bellController,
                      builder: (context, child) {
                        final angle = (_bellController.value - 0.5) * 0.4;
                        final scale = 1.0 + _bellController.value * 0.1;
                        return Transform.rotate(
                          angle: angle * math.pi,
                          child: Transform.scale(scale: scale, child: child),
                        );
                      },
                      child: Icon(
                        Icons.notifications_none_outlined,
                        size: 50,
                        color: isEnd ? AppTheme.good : AppTheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    isEnd ? 'Kết thúc: $kindTitle' : 'Bắt đầu: $kindTitle',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: ShapeDecoration(
                      color: Colors.white,
                      shape: AppTheme.squircle(
                        radius: 40,
                        side: const BorderSide(color: AppTheme.border),
                      ),
                      shadows: AppTheme.softShadow,
                    ),
                    child: PlanNarrativeText(
                      plan: widget.plan,
                      textAlign: TextAlign.center,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  if (!isEnd)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AppTheme.primary,
                            width: 1.5,
                          ),
                          foregroundColor: AppTheme.primary,
                        ),
                        onPressed: _dismissStart,
                        child: const Text(
                          'Tôi đã bắt đầu',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    )
                  else ...[
                    const Text(
                      'Bạn đã hoàn thành thói quen này chưa?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: AppTheme.bad,
                                  width: 1.5,
                                ),
                                foregroundColor: AppTheme.bad,
                              ),
                              onPressed: () => _answer(RecordStatus.failed),
                              child: const Text(
                                'Chưa hoàn thành',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: AppTheme.good,
                                  width: 1.5,
                                ),
                                foregroundColor: AppTheme.good,
                              ),
                              onPressed: () => _answer(RecordStatus.completed),
                              child: const Text(
                                'Đã hoàn thành',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
