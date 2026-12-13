import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/daily_record.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/atoms_background.dart';
import '../widgets/plan_item_card.dart';
import 'countdown_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = context.read<HabitStore>().now;
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = dateOnly(now);
  }

  void _changeMonth(int delta) {
    setState(() {
      _focusedMonth = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + delta,
        1,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final today = dateOnly(store.now);
    final selectedPlans = store.plansForDate(_selectedDate);
    final completedCount =
        selectedPlans.where((p) => p.status == RecordStatus.completed).length;

    final daysInMonth =
        DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final firstWeekday = _focusedMonth.weekday; // 1 = Mon .. 7 = Sun
    final leadingEmpty = firstWeekday - 1;
    final totalCells = leadingEmpty + daysInMonth;

    const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return AtomsBackground(
      child: Column(
        children: [
          AtomsTopBar(
            title: 'Lịch sử',
            trailing: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                side: const BorderSide(color: AppTheme.ink, width: 1.2),
              ),
              onPressed: () {
                setState(() {
                  _focusedMonth = DateTime(today.year, today.month, 1);
                  _selectedDate = today;
                });
              },
              child: const Text(
                'Hôm nay',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  color: AppTheme.ink,
                ),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: AppTheme.squircle(
                radius: 44,
                side: const BorderSide(color: AppTheme.border),
              ),
              shadows: AppTheme.softShadow,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _changeMonth(-1),
                      icon: const Icon(
                        Icons.chevron_left,
                        color: AppTheme.ink,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Tháng ${_focusedMonth.month}/${_focusedMonth.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _changeMonth(1),
                      icon: const Icon(
                        Icons.chevron_right,
                        color: AppTheme.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: weekdays
                      .map(
                        (d) => Expanded(
                          child: Text(
                            d,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.muted,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 6),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: 1.15,
                  ),
                  itemCount: totalCells,
                  itemBuilder: (context, idx) {
                    if (idx < leadingEmpty) {
                      return const SizedBox.shrink();
                    }
                    final dayNum = idx - leadingEmpty + 1;
                    final day = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month,
                      dayNum,
                    );
                    final isSelected = day == _selectedDate;
                    final isToday = day == today;
                    final dayPlans = store.plansForDate(day);

                    Color? dotColor;
                    if (dayPlans.isNotEmpty) {
                      if (dayPlans.any((p) => p.status == RecordStatus.failed)) {
                        dotColor = AppTheme.bad;
                      } else if (dayPlans.every(
                        (p) => p.status == RecordStatus.completed,
                      )) {
                        dotColor = AppTheme.good;
                      } else {
                        dotColor = AppTheme.amber;
                      }
                    }

                    return GestureDetector(
                      onTap: () => setState(() => _selectedDate = day),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.all(2),
                        decoration: ShapeDecoration(
                          color: isSelected
                              ? AppTheme.ink
                              : (isToday
                                  ? const Color(0xFFFFF8E6)
                                  : Colors.white),
                          shape: AppTheme.squircle(
                            radius: 22,
                            side: isToday && !isSelected
                                ? const BorderSide(
                                    color: AppTheme.amber,
                                    width: 1.4,
                                  )
                                : BorderSide.none,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected || isToday
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color:
                                    isSelected ? Colors.white : AppTheme.ink,
                              ),
                            ),
                            if (dotColor != null)
                              Container(
                                margin: const EdgeInsets.only(top: 2),
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected ? AppTheme.gold : dotColor,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Row(
              children: [
                Text(
                  formatDisplayDate(_selectedDate),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                const Spacer(),
                if (selectedPlans.isNotEmpty)
                  Text(
                    '$completedCount/${selectedPlans.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: selectedPlans.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 70),
                      child: Text(
                        'Không có kế hoạch nào trong ngày này.',
                        style: TextStyle(color: AppTheme.muted),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 108),
                    itemCount: selectedPlans.length,
                    itemBuilder: (context, idx) {
                      final plan = selectedPlans[idx];
                      final isTodayPlan = _selectedDate == today;
                      return PlanItemCard(
                        key: ValueKey(plan.id),
                        plan: plan,
                        onTap: isTodayPlan
                            ? () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        CountdownScreen(planId: plan.id),
                                  ),
                                );
                              }
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
