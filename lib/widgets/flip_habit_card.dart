import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/daily_record.dart';
import '../models/habit.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import 'atom_celebration_overlay.dart';
import 'atoms_icons.dart';

class FlipHabitCard extends StatefulWidget {
  const FlipHabitCard({
    super.key,
    required this.habit,
    required this.onMoreTap,
    this.dragIndex,
  });

  final Habit habit;
  final VoidCallback onMoreTap;
  final int? dragIndex;

  @override
  State<FlipHabitCard> createState() => _FlipHabitCardState();
}

class _FlipHabitCardState extends State<FlipHabitCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final isFlipped = context.read<HabitStore>().isHabitFlipped(widget.habit.id);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: isFlipped ? 1.0 : 0.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isFlipped =
        context.watch<HabitStore>().isHabitFlipped(widget.habit.id);
    if (isFlipped &&
        _controller.status != AnimationStatus.forward &&
        _controller.value < 1.0) {
      _controller.animateTo(1.0, curve: Curves.easeInOutCubic);
    } else if (!isFlipped &&
        _controller.status != AnimationStatus.reverse &&
        _controller.value > 0.0) {
      _controller.animateBack(0.0, curve: Curves.easeInOutCubic);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final todayStatus = store.statusForHabitOnDate(widget.habit.id, store.now);

    return AnimatedPressScale(
      onTap: () => store.toggleHabitFlipped(widget.habit.id),
      onLongPress: widget.onMoreTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final angle = _controller.value * math.pi;
          final isBack = angle > math.pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: isBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _buildBack(context, store),
                  )
                : _buildFront(context, todayStatus),
          );
        },
      ),
    );
  }

  Widget _buildFront(BuildContext context, RecordStatus? todayStatus) {
    final habit = widget.habit;
    final cardFill = switch (todayStatus) {
      RecordStatus.completed => AppTheme.goodSoft,
      RecordStatus.failed => AppTheme.badSoft,
      _ => AppTheme.surface,
    };

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: ShapeDecoration(
        color: cardFill,
        shape: AppTheme.squircle(radius: 42),
        shadows: AppTheme.softShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 12, 14, 12),
        child: Row(
          children: [
            if (widget.dragIndex != null)
              ReorderableDragStartListener(
                index: widget.dragIndex!,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Icon(
                    Icons.drag_indicator,
                    color: AppTheme.muted,
                    size: 18,
                  ),
                ),
              )
            else
              const SizedBox(width: 8),
            AtomPebbleBadge(
              type: habit.type,
              highlighted: todayStatus == RecordStatus.completed,
              size: 40,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                habit.name,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.ink,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            if (todayStatus == RecordStatus.completed ||
                todayStatus == RecordStatus.failed)
              Container(
                width: 22,
                height: 22,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: todayStatus == RecordStatus.completed
                      ? AppTheme.good
                      : AppTheme.bad,
                ),
                child: Icon(
                  todayStatus == RecordStatus.completed
                      ? Icons.check
                      : Icons.close,
                  size: 13,
                  color: Colors.white,
                ),
              ),
            AtomsMorePill(onTap: widget.onMoreTap),
          ],
        ),
      ),
    );
  }

  /// Rich dark-espresso weekly flip card inspired by Atoms' floating dark progress cards.
  Widget _buildBack(BuildContext context, HabitStore store) {
    final habit = widget.habit;
    final hasPlans = store.plansForHabit(habit.id).isNotEmpty;
    final weekDays = currentWeekDays(store.now);
    final today = dateOnly(store.now);
    const dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: ShapeDecoration(
        color: AppTheme.espresso,
        shape: AppTheme.squircle(radius: 42),
        shadows: const [
          BoxShadow(
            color: Color(0x2E1E1C1A),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    habit.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFFDF8EE),
                    ),
                  ),
                ),
                const Icon(
                  Icons.sync_alt_outlined,
                  size: 16,
                  color: AppTheme.gold,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!hasPlans)
              const Text(
                'Chưa có kế hoạch',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFFA89F91),
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final day = weekDays[i];
                  final isToday = day == today;
                  final status = store.statusForHabitOnDate(habit.id, day);
                  final Color cellFill = switch (status) {
                    RecordStatus.completed => const Color(0xFF1E9E5A),
                    RecordStatus.failed => const Color(0xFFE04636),
                    RecordStatus.pending || null =>
                      isToday ? AppTheme.gold : const Color(0xFF36312C),
                  };
                  return Column(
                    children: [
                      Text(
                        dayLabels[i],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.w500,
                          color: isToday
                              ? AppTheme.gold
                              : const Color(0xFFA89F91),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: ShapeDecoration(
                          color: cellFill,
                          shape: AppTheme.squircle(radius: 18),
                        ),
                        child: switch (status) {
                          RecordStatus.completed => const Icon(
                            Icons.check,
                            size: 15,
                            color: Colors.white,
                          ),
                          RecordStatus.failed => const Icon(
                            Icons.close,
                            size: 15,
                            color: Colors.white,
                          ),
                          _ => isToday
                              ? Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppTheme.ink,
                                  ),
                                )
                              : null,
                        },
                      ),
                    ],
                  );
                }),
              ),
          ],
        ),
      ),
    );
  }
}
