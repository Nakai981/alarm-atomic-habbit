import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/habit.dart';
import '../models/replacement_plan.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/atoms_background.dart';
import '../widgets/plan_narrative_text.dart';

class PlanFormSheet extends StatefulWidget {
  const PlanFormSheet({super.key, this.existing});

  final ReplacementPlan? existing;

  @override
  State<PlanFormSheet> createState() => _PlanFormSheetState();
}

class _PlanFormSheetState extends State<PlanFormSheet> {
  String? _selectedTemplateId;
  String? _sourceHabitId;
  String? _targetHabitId;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  bool _endNextDay = false;
  late final TextEditingController _locationController;
  late final FocusNode _locationFocusNode;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final store = context.read<HabitStore>();
    final now = store.now;
    final allHabits = store.habits;
    final goodHabits = store.habitsOfType(HabitType.good);

    final existing = widget.existing;
    if (existing != null) {
      _sourceHabitId = existing.sourceHabitId;
      _targetHabitId = existing.targetHabitId;
      _startTime = minutesToTimeOfDay(existing.startMinutes);
      _endNextDay = existing.endMinutes >= 1440;
      _endTime = minutesToTimeOfDay(existing.endMinutes % 1440);
      _locationController = TextEditingController(text: existing.location);
    } else {
      final defaultSource =
          store.habitsOfType(HabitType.bad).firstOrNull ?? allHabits.firstOrNull;
      _sourceHabitId = defaultSource?.id;
      _targetHabitId = goodHabits
              .where((h) => h.id != _sourceHabitId)
              .firstOrNull
              ?.id ??
          goodHabits.firstOrNull?.id;

      final defaultStart = minutesSinceMidnight(now) + 1;
      final defaultEnd = defaultStart + 15;
      _startTime = minutesToTimeOfDay(defaultStart.clamp(0, 1439));
      _endNextDay = defaultEnd >= 1440;
      _endTime = minutesToTimeOfDay(defaultEnd % 1440);
      _locationController = TextEditingController();

      if (_sourceHabitId != null) {
        _adjustTimesForParent(store, _sourceHabitId!, now);
      }
    }
    _locationFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _locationController.dispose();
    _locationFocusNode.dispose();
    super.dispose();
  }

  void _adjustTimesForParent(
    HabitStore store,
    String sourceId,
    DateTime planDate,
  ) {
    final parent = store.findParentPlanForSource(
      sourceId,
      planDate,
      excludePlanId: widget.existing?.id,
    );
    if (parent != null && parent.endMinutes < 1440) {
      final currentStart = timeOfDayToMinutes(_startTime);
      if (currentStart < parent.endMinutes) {
        _startTime = minutesToTimeOfDay(parent.endMinutes);
        final currentEnd =
            timeOfDayToMinutes(_endTime) + (_endNextDay ? 1440 : 0);
        if (currentEnd <= parent.endMinutes) {
          final nextEnd = parent.endMinutes + 15;
          _endNextDay = nextEnd >= 1440;
          _endTime = minutesToTimeOfDay(nextEnd % 1440);
        }
      }
    }
  }

  void _onSourceChanged(
    HabitStore store,
    String? newSourceId,
    DateTime planDate,
  ) {
    if (newSourceId == null) return;
    setState(() {
      _sourceHabitId = newSourceId;
      _errorText = null;
      _adjustTimesForParent(store, newSourceId, planDate);

      final parent = store.findParentPlanForSource(
        newSourceId,
        planDate,
        excludePlanId: widget.existing?.id,
      );
      final src = store.habitById(newSourceId);
      final effectiveTriggerId =
          (parent != null && src?.type == HabitType.bad)
              ? parent.targetHabitId
              : newSourceId;
      final goodHabits = store.habitsOfType(HabitType.good);
      if (_targetHabitId == effectiveTriggerId && goodHabits.length > 1) {
        _targetHabitId =
            goodHabits.firstWhere((h) => h.id != effectiveTriggerId).id;
      }
    });
  }

  void _applyTemplate(
    HabitStore store,
    ReplacementPlan template,
    DateTime planDate,
  ) {
    setState(() {
      _selectedTemplateId = template.id;
      _sourceHabitId = template.sourceHabitId;
      _targetHabitId = template.targetHabitId;
      _startTime = minutesToTimeOfDay(template.startMinutes);
      _endNextDay = template.endMinutes >= 1440;
      _endTime = minutesToTimeOfDay(template.endMinutes % 1440);
      _locationController.text = template.location;
      _errorText = null;
      _adjustTimesForParent(store, template.sourceHabitId, planDate);
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
        _errorText = null;
      });
    }
  }

  Future<void> _submit() async {
    final store = context.read<HabitStore>();
    final planDate = widget.existing?.planDay ?? store.now;

    if (_sourceHabitId == null || _targetHabitId == null) {
      setState(
        () => _errorText = 'Vui lòng chọn thói quen bắt đầu và thói quen tốt.',
      );
      return;
    }

    final parentPlan = store.findParentPlanForSource(
      _sourceHabitId!,
      planDate,
      excludePlanId: widget.existing?.id,
    );
    final sourceHabit = store.habitById(_sourceHabitId!);
    final effectiveTriggerId =
        (parentPlan != null && sourceHabit?.type == HabitType.bad)
            ? parentPlan.targetHabitId
            : _sourceHabitId;

    if (effectiveTriggerId == _targetHabitId) {
      setState(
        () => _errorText = 'Thói quen tiếp theo phải khác thói quen trước đó.',
      );
      return;
    }

    final startMins = timeOfDayToMinutes(_startTime);
    final endMins = timeOfDayToMinutes(_endTime) + (_endNextDay ? 1440 : 0);

    if (endMins <= startMins) {
      setState(
        () => _errorText =
            'Giờ kết thúc phải sau giờ bắt đầu (hoặc chọn "Hôm sau").',
      );
      return;
    }
    if (endMins - startMins > 1440) {
      setState(
        () => _errorText =
            'Khoảng thời gian chỉ được tối đa trong 1 ngày (24 giờ).',
      );
      return;
    }

    if (parentPlan != null) {
      if (parentPlan.endMinutes >= 1440) {
        setState(
          () => _errorText =
              'Kế hoạch trước kết thúc vào ngày hôm sau (${formatPlanTimeVi(parentPlan.endMinutes)}), không thể nối tiếp thêm trong hôm nay.',
        );
        return;
      }
      if (startMins < parentPlan.endMinutes) {
        setState(
          () => _errorText =
              'Giờ bắt đầu phải từ ${formatPlanTimeVi(parentPlan.endMinutes)} trở đi (sau khi kết thúc kế hoạch trước).',
        );
        return;
      }
    }

    final location = _locationController.text.trim();
    if (location.isEmpty) {
      setState(() => _errorText = 'Vui lòng nhập địa điểm thực hiện.');
      return;
    }

    if (widget.existing == null) {
      await store.addPlan(
        sourceHabitId: _sourceHabitId!,
        targetHabitId: _targetHabitId!,
        startMinutes: startMins,
        endMinutes: endMins,
        location: location,
      );
    } else {
      await store.updatePlan(
        widget.existing!.id,
        sourceHabitId: _sourceHabitId!,
        targetHabitId: _targetHabitId!,
        startMinutes: startMins,
        endMinutes: endMins,
        location: location,
      );
    }
    await NotificationService.instance.rescheduleAll(store);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final allHabits = store.habits;
    final goodHabits = store.habitsOfType(HabitType.good);
    final locations = store.savedLocations;
    final templates = widget.existing == null
        ? store.repeatablePlanTemplates()
        : const <ReplacementPlan>[];

    final planDate = widget.existing?.planDay ?? store.now;
    final parentPlan = _sourceHabitId == null
        ? null
        : store.findParentPlanForSource(
            _sourceHabitId!,
            planDate,
            excludePlanId: widget.existing?.id,
          );
    final sourceHabit =
        _sourceHabitId == null ? null : store.habitById(_sourceHabitId!);
    final isReplacement =
        sourceHabit != null &&
        sourceHabit.type == HabitType.bad &&
        parentPlan == null;

    final formTitle = widget.existing == null
        ? (isReplacement
            ? 'Kế hoạch thay thế thói quen'
            : 'Kế hoạch tiếp nối thói quen')
        : (isReplacement ? 'Sửa kế hoạch thay thế' : 'Sửa kế hoạch tiếp nối');

    final previewStart = timeOfDayToMinutes(_startTime);
    final rawEnd = timeOfDayToMinutes(_endTime) + (_endNextDay ? 1440 : 0);
    final previewValid =
        _sourceHabitId != null &&
        _targetHabitId != null &&
        rawEnd > previewStart &&
        rawEnd - previewStart <= 1440;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AtomsSheetHeader(title: formTitle),
            const SizedBox(height: 16),
            if (templates.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue:
                    templates.any((t) => t.id == _selectedTemplateId)
                        ? _selectedTemplateId
                        : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Lặp lại kế hoạch đã tạo trước đó',
                  prefixIcon: Icon(Icons.history_outlined),
                ),
                items: templates.map((t) {
                  final sName = store.habitById(t.sourceHabitId)?.name ?? '';
                  final dName = store.habitById(t.targetHabitId)?.name ?? '';
                  return DropdownMenuItem<String>(
                    value: t.id,
                    child: Text(
                      '$sName ➜ $dName (${formatPlanTimeVi(t.startMinutes)}–${formatPlanTimeVi(t.endMinutes)} • ${t.location})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (id) {
                  if (id == null) return;
                  final t = templates.firstWhere((e) => e.id == id);
                  _applyTemplate(store, t, planDate);
                },
              ),
              const SizedBox(height: 12),
            ],
            if (allHabits.isEmpty || goodHabits.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: ShapeDecoration(
                  color: Colors.white,
                  shape: AppTheme.squircle(
                    radius: 28,
                    side: const BorderSide(color: AppTheme.amber),
                  ),
                ),
                child: const Text(
                  'Bạn cần có thói quen ở menu Thói quen (và ít nhất 1 thói quen tốt +) trước khi tạo kế hoạch.',
                ),
              )
            else ...[
              DropdownButtonFormField<String>(
                initialValue:
                    allHabits.any((h) => h.id == _sourceHabitId)
                        ? _sourceHabitId
                        : allHabits.first.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Thói quen đang tiếp diễn (+ / - / =)',
                  prefixIcon: Icon(Icons.play_arrow_outlined),
                ),
                items: allHabits
                    .map(
                      (h) => DropdownMenuItem<String>(
                        value: h.id,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '[${h.type.symbol}] ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: h.type.color,
                                ),
                              ),
                              TextSpan(text: h.name),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => _onSourceChanged(store, v, planDate),
              ),
              if (parentPlan != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: ShapeDecoration(
                    color: const Color(0xFFFFFBF0),
                    shape: AppTheme.squircle(
                      radius: 28,
                      side: const BorderSide(color: AppTheme.amber),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.link,
                        size: 17,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          sourceHabit?.type == HabitType.bad
                              ? "Thói quen '${sourceHabit!.name}' đã được thay bằng '${store.habitById(parentPlan.targetHabitId)?.name ?? ''}' (kết thúc ${formatPlanTimeVi(parentPlan.endMinutes)}). Kế hoạch này sẽ tiếp nối sau '${store.habitById(parentPlan.targetHabitId)?.name ?? ''}' và bắt đầu từ ${formatPlanTimeVi(parentPlan.endMinutes)} trở đi."
                              : "Tiếp nối sau '${store.habitById(parentPlan.targetHabitId)?.name ?? ''}' (kết thúc ${formatPlanTimeVi(parentPlan.endMinutes)}). Giờ bắt đầu phải từ ${formatPlanTimeVi(parentPlan.endMinutes)} trở đi.",
                          style: const TextStyle(fontSize: 12.5, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue:
                    goodHabits.any((h) => h.id == _targetHabitId)
                        ? _targetHabitId
                        : goodHabits.first.id,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: isReplacement
                      ? 'Thói quen tốt thay thế (+)'
                      : 'Thói quen tốt tiếp nối (+)',
                  prefixIcon: const Icon(Icons.bolt_outlined),
                ),
                items: goodHabits
                    .map(
                      (h) => DropdownMenuItem<String>(
                        value: h.id,
                        child: Text(
                          h.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() {
                  _targetHabitId = v;
                  _errorText = null;
                }),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: ShapeDecoration(
                  color: Colors.white,
                  shape: AppTheme.squircle(
                    radius: 28,
                    side: const BorderSide(color: AppTheme.border),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.schedule_outlined,
                      size: 18,
                      color: AppTheme.ink,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Giờ bắt đầu (Hôm nay)',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _pickTime(isStart: true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: ShapeDecoration(
                          color: const Color(0xFFFFFAF0),
                          shape: AppTheme.squircle(
                            radius: 18,
                            side: const BorderSide(
                              color: AppTheme.amber,
                              width: 1.3,
                            ),
                          ),
                        ),
                        child: Text(
                          formatMinutes(timeOfDayToMinutes(_startTime)),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: ShapeDecoration(
                  color: Colors.white,
                  shape: AppTheme.squircle(
                    radius: 28,
                    side: const BorderSide(color: AppTheme.border),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_outlined,
                          size: 18,
                          color: AppTheme.ink,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Giờ kết thúc',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _pickTime(isStart: false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: ShapeDecoration(
                              color: const Color(0xFFFFFAF0),
                              shape: AppTheme.squircle(
                                radius: 18,
                                side: const BorderSide(
                                  color: AppTheme.amber,
                                  width: 1.3,
                                ),
                              ),
                            ),
                            child: Text(
                              formatMinutes(timeOfDayToMinutes(_endTime)),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _DayTogglePill(
                            label: 'Hôm nay',
                            selected: !_endNextDay,
                            onTap: () => setState(() {
                              _endNextDay = false;
                              _errorText = null;
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _DayTogglePill(
                            label: 'Hôm sau',
                            selected: _endNextDay,
                            onTap: () => setState(() {
                              _endNextDay = true;
                              _errorText = null;
                            }),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              RawAutocomplete<String>(
                textEditingController: _locationController,
                focusNode: _locationFocusNode,
                optionsBuilder: (textEditingValue) {
                  final query = textEditingValue.text.trim().toLowerCase();
                  if (query.isEmpty) return locations;
                  return locations.where(
                    (loc) => loc.toLowerCase().contains(query),
                  );
                },
                onSelected: (selection) {
                  _locationController.text = selection;
                  setState(() => _errorText = null);
                },
                optionsViewBuilder: (context, onSelected, options) {
                  return Align(
                    alignment: Alignment.topLeft,
                    child: Material(
                      elevation: 4,
                      borderRadius: BorderRadius.circular(14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxHeight: 160,
                          maxWidth: 320,
                        ),
                        child: ListView.builder(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          itemCount: options.length,
                          itemBuilder: (context, idx) {
                            final opt = options.elementAt(idx);
                            return ListTile(
                              dense: true,
                              leading: const Icon(Icons.place_outlined, size: 18),
                              title: Text(opt),
                              onTap: () => onSelected(opt),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
                fieldViewBuilder: (
                  context,
                  textController,
                  focusNode,
                  onFieldSubmitted,
                ) {
                  return TextField(
                    controller: textController,
                    focusNode: focusNode,
                    onChanged: (_) => setState(() => _errorText = null),
                    decoration: const InputDecoration(
                      labelText: 'Địa điểm thực hiện',
                      hintText: 'Ví dụ: Phòng ngủ, Bàn học...',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                  );
                },
              ),
              if (locations.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: locations
                      .take(6)
                      .map(
                        (loc) => OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 4,
                            ),
                            side: const BorderSide(color: AppTheme.border),
                          ),
                          onPressed: () {
                            _locationController.text = loc;
                            setState(() => _errorText = null);
                          },
                          child: Text(
                            loc,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.ink,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              if (previewValid) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: ShapeDecoration(
                    color: Colors.white,
                    shape: AppTheme.squircle(
                      radius: 32,
                      side: const BorderSide(color: AppTheme.border),
                    ),
                    shadows: AppTheme.softShadow,
                  ),
                  child: PlanNarrativeText(
                    fontSize: 14,
                    plan: ReplacementPlan(
                      id: widget.existing?.id ?? 'preview',
                      date: dateKey(planDate),
                      sourceHabitId: _sourceHabitId!,
                      targetHabitId: _targetHabitId!,
                      parentPlanId: parentPlan?.id,
                      startMinutes: previewStart,
                      endMinutes: rawEnd,
                      location: _locationController.text.trim(),
                      createdAt: planDate,
                    ),
                  ),
                ),
              ],
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: ShapeDecoration(
                    color: Colors.white,
                    shape: AppTheme.squircle(
                      radius: 22,
                      side: const BorderSide(color: AppTheme.bad),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 17,
                        color: AppTheme.bad,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorText!,
                          style: const TextStyle(
                            color: AppTheme.bad,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _submit,
                child: const Text('Lưu kế hoạch'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DayTogglePill extends StatelessWidget {
  const _DayTogglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = AppTheme.squircle(
      radius: 20,
      side: BorderSide(
        color: selected ? AppTheme.amber : AppTheme.border,
        width: selected ? 1.5 : 1.0,
      ),
    );
    return Material(
      color: selected ? const Color(0xFFFFFAF0) : Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppTheme.primary : AppTheme.muted,
            ),
          ),
        ),
      ),
    );
  }
}
