import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/daily_record.dart';
import '../models/replacement_plan.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import 'atom_celebration_overlay.dart';
import 'plan_narrative_text.dart';

class PlanItemCard extends StatelessWidget {
  const PlanItemCard({
    super.key,
    required this.plan,
    this.onTap,
    this.onLongPress,
    this.onMoreTap,
    this.onHoldComplete,
  });

  final ReplacementPlan plan;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMoreTap;
  final ValueChanged<Offset?>? onHoldComplete;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final parentPlan =
        plan.parentPlanId != null ? store.planById(plan.parentPlanId!) : null;
    final failedByCascade = plan.status == RecordStatus.failed &&
        parentPlan?.status == RecordStatus.failed;

    final cardFill = switch (plan.status) {
      RecordStatus.completed => AppTheme.goodSoft,
      RecordStatus.failed => AppTheme.badSoft,
      RecordStatus.pending => AppTheme.surface,
    };

    return AnimatedPressScale(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: ShapeDecoration(
          color: cardFill,
          shape: AppTheme.squircle(radius: 44),
          shadows: AppTheme.softShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: _HoldToCompletePebble(
                      status: plan.status,
                      onHoldComplete: onHoldComplete,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PlanNarrativeText(plan: plan, fontSize: 15),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (onMoreTap != null) AtomsMorePill(onTap: onMoreTap!),
                      if (onTap != null) ...[
                        const SizedBox(height: 8),
                        Material(
                          color: const Color(0xFFFFECC7),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: onTap,
                            child: const Tooltip(
                              message: 'Đếm ngược',
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: Icon(
                                  Icons.timer_outlined,
                                  size: 18,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(left: 48, right: 4),
                child: switch (plan.status) {
                  RecordStatus.completed => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.good,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check, size: 13, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Đã hoàn thành',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RecordStatus.failed => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.bad,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.close, size: 13, color: Colors.white),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            failedByCascade
                                ? 'Chưa hoàn thành • chuỗi trước chưa đạt'
                                : 'Chưa hoàn thành',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  RecordStatus.pending => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.sand,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${formatPlanTimeVi(plan.startMinutes)} – ${formatPlanTimeVi(plan.endMinutes)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoldToCompletePebble extends StatefulWidget {
  const _HoldToCompletePebble({
    required this.status,
    this.onHoldComplete,
  });

  final RecordStatus status;
  final ValueChanged<Offset?>? onHoldComplete;

  @override
  State<_HoldToCompletePebble> createState() => _HoldToCompletePebbleState();
}

class _HoldToCompletePebbleState extends State<_HoldToCompletePebble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _holdController;
  bool _completedHold = false;
  bool _midTicked = false;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )
      ..addListener(() {
        if (!_midTicked && _holdController.value >= 0.5) {
          _midTicked = true;
          HapticFeedback.selectionClick();
        }
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_completedHold) {
          _completedHold = true;
          final box = context.findRenderObject() as RenderBox?;
          final origin = box?.localToGlobal(const Offset(18, 18));
          widget.onHoldComplete?.call(origin);
        }
      });
  }

  @override
  void dispose() {
    _holdController.dispose();
    super.dispose();
  }

  void _startHold() {
    if (widget.status != RecordStatus.pending || widget.onHoldComplete == null) {
      return;
    }
    _completedHold = false;
    _midTicked = false;
    HapticFeedback.selectionClick();
    _holdController.forward(from: 0);
  }

  void _cancelHold() {
    if (!_completedHold && _holdController.value > 0) {
      _holdController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.status == RecordStatus.completed) {
      return Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: AppTheme.good,
          shape: AppTheme.squircle(radius: 23),
          shadows: const [
            BoxShadow(
              color: Color(0x3315803D),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(Icons.check, size: 18, color: Colors.white),
      );
    }

    if (widget.status == RecordStatus.failed) {
      return Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: AppTheme.bad,
          shape: AppTheme.squircle(radius: 23),
          shadows: const [
            BoxShadow(
              color: Color(0x33D93829),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(Icons.close, size: 18, color: Colors.white),
      );
    }

    return Tooltip(
      message: 'Giữ để hoàn thành',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _startHold(),
        onPointerUp: (_) => _cancelHold(),
        onPointerCancel: (_) => _cancelHold(),
        child: AnimatedBuilder(
          animation: _holdController,
          builder: (context, _) {
            final p = _holdController.value;
            return Transform.scale(
              scale: 1.0 + p * 0.15,
              child: SizedBox(
                width: 36,
                height: 36,
                child: CustomPaint(
                  painter: _PebbleHoldPainter(progress: p),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PebbleHoldPainter extends CustomPainter {
  _PebbleHoldPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    final pebbleShape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(22),
    );
    final path = pebbleShape.getOuterPath(rect);

    canvas.drawPath(
      path,
      Paint()
        ..color = progress > 0
            ? Color.lerp(const Color(0xFFFFECC7), AppTheme.gold, progress)!
            : const Color(0xFFFFECC7),
    );

    final c = Offset(size.width / 2, size.height / 2);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: size.width / 2 - 2.5),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = AppTheme.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }

    final coreR = 5.0 + progress * 5.5;
    final corePath = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(coreR * 1.4),
    ).getOuterPath(
      Rect.fromCenter(center: c, width: coreR * 2, height: coreR * 1.9),
    );
    canvas.drawPath(
      corePath,
      Paint()..color = AppTheme.primary,
    );
  }

  @override
  bool shouldRepaint(_PebbleHoldPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
