import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/habit.dart';
import '../models/replacement_plan.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';

String buildPlanPlainNarrative(ReplacementPlan plan, HabitStore store) {
  final source = store.habitById(plan.sourceHabitId);
  final target = store.habitById(plan.targetHabitId);
  final parent =
      plan.parentPlanId != null ? store.planById(plan.parentPlanId!) : null;
  final startStr = formatPlanTimeVi(plan.startMinutes);
  final endStr = formatPlanTimeVi(plan.endMinutes);
  final locPart = plan.location.isEmpty ? '' : ' tại ${plan.location}';

  final targetName = target?.name ?? '';
  if (source?.type == HabitType.bad && parent == null) {
    return "Tôi đã thay đổi '${source!.name}' thành '$targetName' vào $startStr tới $endStr$locPart";
  }

  final firstName = (source?.type == HabitType.bad && parent != null)
      ? (store.habitById(parent.targetHabitId)?.name ?? source!.name)
      : (source?.name ?? '');
  return "Sau khi tôi làm '$firstName' thì tôi sẽ làm tiếp '$targetName' vào $startStr tới $endStr$locPart";
}

class PlanNarrativeText extends StatelessWidget {
  const PlanNarrativeText({
    super.key,
    required this.plan,
    this.darkBackground = false,
    this.fontSize = 15,
    this.textAlign = TextAlign.start,
  });

  final ReplacementPlan plan;
  final bool darkBackground;
  final double fontSize;
  final TextAlign textAlign;

  TextSpan _kw(String text, Color fg, Color bg) {
    return TextSpan(
      text: ' $text ',
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: fg,
        backgroundColor: bg,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final source = store.habitById(plan.sourceHabitId);
    final target = store.habitById(plan.targetHabitId);
    final parent =
        plan.parentPlanId != null ? store.planById(plan.parentPlanId!) : null;

    final startStr = formatPlanTimeVi(plan.startMinutes);
    final endStr = formatPlanTimeVi(plan.endMinutes);

    final baseColor = darkBackground ? Colors.white70 : const Color(0xFF433E37);

    final goodFg =
        darkBackground ? Colors.greenAccent.shade200 : const Color(0xFF0F6B32);
    final goodBg = darkBackground
        ? Colors.green.withValues(alpha: 0.25)
        : const Color(0xFFDDF4E6);

    final badFg =
        darkBackground ? Colors.redAccent.shade100 : const Color(0xFFB92518);
    final badBg = darkBackground
        ? Colors.red.withValues(alpha: 0.25)
        : const Color(0xFFFCE2DE);

    final neutralFg = darkBackground ? Colors.white : AppTheme.ink;
    final neutralBg = darkBackground
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFFEBE4D5);

    const timeFg = Color(0xFFC2410C);
    const timeBg = Color(0xFFFFECC7);

    final locFg = darkBackground ? Colors.white : AppTheme.ink;
    final locBg = darkBackground
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFFF1E9D8);

    final isCaseA = source?.type == HabitType.bad && parent == null;
    final targetName = target?.name ?? '';

    final String firstName;
    final Color firstFg;
    final Color firstBg;
    if (isCaseA) {
      firstName = source!.name;
      firstFg = badFg;
      firstBg = badBg;
    } else if (source?.type == HabitType.bad && parent != null) {
      firstName = store.habitById(parent.targetHabitId)?.name ?? source!.name;
      firstFg = goodFg;
      firstBg = goodBg;
    } else {
      firstName = source?.name ?? '';
      firstFg = source?.type == HabitType.good ? goodFg : neutralFg;
      firstBg = source?.type == HabitType.good ? goodBg : neutralBg;
    }

    final spans = <InlineSpan>[
      if (isCaseA) ...[
        const TextSpan(text: 'Tôi đã thay đổi '),
        _kw("'$firstName'", firstFg, firstBg),
        const TextSpan(text: ' thành '),
        _kw("'$targetName'", goodFg, goodBg),
      ] else ...[
        const TextSpan(text: 'Sau khi tôi làm '),
        _kw("'$firstName'", firstFg, firstBg),
        const TextSpan(text: ' thì tôi sẽ làm tiếp '),
        _kw("'$targetName'", goodFg, goodBg),
      ],
      const TextSpan(text: ' vào '),
      _kw(startStr, timeFg, timeBg),
      const TextSpan(text: ' tới '),
      _kw(endStr, timeFg, timeBg),
      if (plan.location.isNotEmpty) ...[
        const TextSpan(text: ' tại '),
        _kw(plan.location, locFg, locBg),
      ],
    ];

    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          height: 1.65,
          color: baseColor,
        ),
        children: spans,
      ),
      textAlign: textAlign,
    );
  }
}
