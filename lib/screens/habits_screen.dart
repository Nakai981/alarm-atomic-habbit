import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/habit.dart';
import '../theme/app_theme.dart';
import '../widgets/atom_celebration_overlay.dart';
import '../widgets/atoms_background.dart';
import '../widgets/atoms_icons.dart';
import '../widgets/flip_habit_card.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final habits = store.habits;

    return AtomsBackground(
      child: Column(
        children: [
          AtomsTopBar(
            title: 'Thói quen',
            trailing: AtomsHeaderAddButton(
              tooltip: 'Thêm thói quen',
              onPressed: () => _showHabitSheet(context),
            ),
          ),
          Expanded(
            child: habits.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AtomsAppLogo(size: 52),
                          SizedBox(height: 16),
                          Text(
                            'Nhấn + ở góc trên để thêm thói quen đầu tiên.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.only(top: 6, bottom: 108),
                    proxyDecorator: (child, index, animation) {
                      return Material(
                        color: Colors.transparent,
                        child: Transform.scale(scale: 1.02, child: child),
                      );
                    },
                    onReorder: (oldIndex, newIndex) {
                      context
                          .read<HabitStore>()
                          .reorderHabits(oldIndex, newIndex);
                    },
                    itemCount: habits.length,
                    itemBuilder: (context, index) {
                      final habit = habits[index];
                      return FlipHabitCard(
                        key: ValueKey(habit.id),
                        habit: habit,
                        dragIndex: index,
                        onMoreTap: () => _showHabitActions(context, habit),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showHabitActions(BuildContext context, Habit habit) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AtomsSheetHeader(title: habit.name),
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
                        Icons.edit_outlined,
                        color: AppTheme.ink,
                      ),
                      title: const Text('Sửa thói quen'),
                      onTap: () => Navigator.pop(ctx, 'edit'),
                    ),
                    const Divider(height: 1, color: AppTheme.border),
                    ListTile(
                      leading: const Icon(
                        Icons.delete_outline,
                        color: AppTheme.bad,
                      ),
                      title: const Text(
                        'Xóa thói quen',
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
    if (action == 'edit') {
      await _showHabitSheet(context, existing: habit);
    } else if (action == 'delete') {
      await context.read<HabitStore>().deleteHabit(habit.id);
    }
  }

  Future<void> _showHabitSheet(BuildContext context, {Habit? existing}) async {
    final controller = TextEditingController(text: existing?.name ?? '');
    var selectedType = existing?.type ?? HabitType.good;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AtomsSheetHeader(
                  title: existing == null ? 'Thói quen mới' : 'Sửa thói quen',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Tên thói quen',
                    prefixIcon: Icon(Icons.edit_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (var i = 0; i < HabitType.values.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _TypeChoiceCard(
                          type: HabitType.values[i],
                          selected: selectedType == HabitType.values[i],
                          onTap: () => setModalState(
                            () => selectedType = HabitType.values[i],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    if (controller.text.trim().isNotEmpty) {
                      Navigator.pop(ctx, true);
                    }
                  },
                  child: const Text('Lưu'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true && context.mounted) {
      final store = context.read<HabitStore>();
      if (existing == null) {
        await store.addHabit(name: controller.text, type: selectedType);
      } else {
        await store.updateHabit(
          existing.id,
          name: controller.text,
          type: selectedType,
        );
      }
    }
  }
}

class _TypeChoiceCard extends StatelessWidget {
  const _TypeChoiceCard({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final HabitType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shortLabel = switch (type) {
      HabitType.good => 'Tốt',
      HabitType.bad => 'Xấu',
      HabitType.neutral => 'Trung',
    };
    final shape = AppTheme.squircle(
      radius: 26,
      side: BorderSide(
        color: selected ? AppTheme.amber : AppTheme.border,
        width: selected ? 1.6 : 1.0,
      ),
    );
    return Material(
      color: selected ? const Color(0xFFFFFAF0) : Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          child: Column(
            children: [
              Text(
                type.symbol,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppTheme.primary : AppTheme.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                shortLabel,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppTheme.primary : AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
