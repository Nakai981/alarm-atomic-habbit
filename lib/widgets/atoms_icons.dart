import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../theme/app_theme.dart';

/// Authentic Atoms layered organic superellipse-pebble app logo.
class AtomsAppLogo extends StatelessWidget {
  const AtomsAppLogo({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    final shape = AppTheme.squircle(radius: size * 0.62);
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: shape,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFDF6B),
            Color(0xFFFFC93C),
            Color(0xFFF2991A),
          ],
        ),
        shadows: const [
          BoxShadow(
            color: Color(0x36D97706),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: CustomPaint(
          size: Size.square(size),
          painter: _AtomsLayeredPebblesPainter(),
        ),
      ),
    );
  }
}

class _AtomsLayeredPebblesPainter extends CustomPainter {
  void _drawPebble(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double rotation,
    required double fillAlpha,
    required double strokeAlpha,
    bool shadow = false,
  }) {
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 1.35),
    );
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: radius * 2,
      height: radius * 1.9,
    );
    final path = shape.getOuterPath(box);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    if (shadow) {
      canvas.drawPath(
        path.shift(Offset(0, radius * 0.1)),
        Paint()..color = const Color(0x28B86200),
      );
    }

    canvas.drawPath(
      path,
      Paint()..color = Colors.white.withValues(alpha: fillAlpha),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: strokeAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    _drawPebble(
      canvas,
      center: Offset(s * 0.37, s * 0.54),
      radius: s * 0.25,
      rotation: -0.22,
      fillAlpha: 0.36,
      strokeAlpha: 0.58,
    );
    _drawPebble(
      canvas,
      center: Offset(s * 0.48, s * 0.51),
      radius: s * 0.255,
      rotation: -0.07,
      fillAlpha: 0.70,
      strokeAlpha: 0.86,
      shadow: true,
    );
    _drawPebble(
      canvas,
      center: Offset(s * 0.585, s * 0.49),
      radius: s * 0.26,
      rotation: 0.08,
      fillAlpha: 1.0,
      strokeAlpha: 1.0,
      shadow: true,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum AtomNavKind { habits, replace, history }

class AtomNavIcon extends StatelessWidget {
  const AtomNavIcon({
    super.key,
    required this.kind,
    required this.selected,
    this.size = 22,
  });

  final AtomNavKind kind;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _AtomNavIconPainter(
        kind: kind,
        selected: selected,
      ),
    );
  }
}

class _AtomNavIconPainter extends CustomPainter {
  _AtomNavIconPainter({required this.kind, required this.selected});

  final AtomNavKind kind;
  final bool selected;

  Path _pebblePath(Offset center, double w, double h) {
    return ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(math.min(w, h) * 0.82),
    ).getOuterPath(Rect.fromCenter(center: center, width: w, height: h));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    // Active sits on golden-amber pill -> deep obsidian ink; Inactive sits on dark espresso dock -> warm cream.
    final mainColor = selected ? AppTheme.ink : const Color(0xFFD6CEC0);
    final accentColor = selected ? AppTheme.primary : AppTheme.gold;

    final stroke = Paint()
      ..color = mainColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case AtomNavKind.habits:
        final pMain = _pebblePath(Offset(s * 0.60, s * 0.60), s * 0.48, s * 0.46);
        final pTop = _pebblePath(Offset(s * 0.53, s * 0.24), s * 0.28, s * 0.26);
        final pLeft = _pebblePath(Offset(s * 0.25, s * 0.56), s * 0.30, s * 0.30);

        if (selected) {
          canvas.drawPath(
            pMain,
            Paint()..color = AppTheme.ink.withValues(alpha: 0.14),
          );
        }
        canvas.drawPath(pMain, stroke);
        canvas.drawPath(pTop, stroke);
        canvas.drawPath(pLeft, stroke);

      case AtomNavKind.replace:
        final c = Offset(s / 2, s / 2);
        final rect = Rect.fromCircle(center: c, radius: s * 0.35);
        final arcStroke = Paint()
          ..color = mainColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.75
          ..strokeCap = StrokeCap.round;

        canvas.drawArc(rect, -math.pi * 0.84, math.pi * 0.70, false, arcStroke);
        canvas.drawArc(rect, math.pi * 0.16, math.pi * 0.70, false, arcStroke);

        final topEnd = Offset(
          c.dx + rect.width / 2 * math.cos(-math.pi * 0.14),
          c.dy + rect.height / 2 * math.sin(-math.pi * 0.14),
        );
        canvas.drawLine(topEnd, topEnd + Offset(-s * 0.13, -s * 0.04), arcStroke);
        canvas.drawLine(topEnd, topEnd + Offset(s * 0.02, -s * 0.14), arcStroke);

        final botEnd = Offset(
          c.dx + rect.width / 2 * math.cos(math.pi * 0.86),
          c.dy + rect.height / 2 * math.sin(math.pi * 0.86),
        );
        canvas.drawLine(botEnd, botEnd + Offset(s * 0.13, s * 0.04), arcStroke);
        canvas.drawLine(botEnd, botEnd + Offset(-s * 0.02, s * 0.14), arcStroke);

        canvas.drawPath(
          _pebblePath(c, s * 0.21, s * 0.21),
          Paint()..color = accentColor,
        );

      case AtomNavKind.history:
        final frame = _pebblePath(Offset(s * 0.5, s * 0.54), s * 0.72, s * 0.66);
        canvas.drawPath(frame, stroke);
        canvas.drawLine(
          Offset(s * 0.34, s * 0.14),
          Offset(s * 0.34, s * 0.26),
          stroke,
        );
        canvas.drawLine(
          Offset(s * 0.66, s * 0.14),
          Offset(s * 0.66, s * 0.26),
          stroke,
        );
        final dotFill = Paint()..color = mainColor;
        canvas.drawCircle(Offset(s * 0.37, s * 0.47), s * 0.055, dotFill);
        canvas.drawCircle(Offset(s * 0.63, s * 0.47), s * 0.055, dotFill);
        canvas.drawCircle(Offset(s * 0.37, s * 0.67), s * 0.055, dotFill);
        canvas.drawCircle(
          Offset(s * 0.63, s * 0.67),
          s * 0.068,
          Paint()..color = accentColor,
        );
    }
  }

  @override
  bool shouldRepaint(_AtomNavIconPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.selected != selected;
}

/// Solid/gradient-filled organic squircle pebble badge for habit types (+, -, =).
class AtomPebbleBadge extends StatelessWidget {
  const AtomPebbleBadge({
    super.key,
    required this.type,
    this.highlighted = false,
    this.size = 40,
  });

  final HabitType type;
  final bool highlighted;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (gradColors, symColor, shadowColor) = switch (type) {
      HabitType.good => (
        const [Color(0xFF28B463), Color(0xFF15803D)],
        Colors.white,
        const Color(0x2E15803D),
      ),
      HabitType.bad => (
        const [Color(0xFFF97316), Color(0xFFD93829)],
        Colors.white,
        const Color(0x2ED93829),
      ),
      HabitType.neutral => (
        const [Color(0xFFE7DEC9), Color(0xFFD7CBB3)],
        AppTheme.ink,
        const Color(0x1E5C564E),
      ),
    };

    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradColors,
        ),
        shape: AppTheme.squircle(radius: size * 0.65),
        shadows: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _PebbleSymbolPainter(type: type, color: symColor),
      ),
    );
  }
}

class _PebbleSymbolPainter extends CustomPainter {
  _PebbleSymbolPainter({required this.type, required this.color});

  final HabitType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final arm = size.width * 0.16;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    switch (type) {
      case HabitType.good:
        canvas.drawLine(Offset(c.dx - arm, c.dy), Offset(c.dx + arm, c.dy), paint);
        canvas.drawLine(Offset(c.dx, c.dy - arm), Offset(c.dx, c.dy + arm), paint);
      case HabitType.bad:
        canvas.drawLine(Offset(c.dx - arm, c.dy), Offset(c.dx + arm, c.dy), paint);
      case HabitType.neutral:
        final dy = size.height * 0.065;
        canvas.drawLine(Offset(c.dx - arm, c.dy - dy), Offset(c.dx + arm, c.dy - dy), paint);
        canvas.drawLine(Offset(c.dx - arm, c.dy + dy), Offset(c.dx + arm, c.dy + dy), paint);
    }
  }

  @override
  bool shouldRepaint(_PebbleSymbolPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}

class AtomOrbitRing extends StatelessWidget {
  const AtomOrbitRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 200,
    this.color = AppTheme.primary,
  });

  final double progress;
  final Widget child;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.surface,
        boxShadow: [
          BoxShadow(
            color: Color(0x18382E1E),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _AtomOrbitPainter(progress: progress, color: color),
        child: Center(child: child),
      ),
    );
  }
}

class _AtomOrbitPainter extends CustomPainter {
  _AtomOrbitPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 12;

    final dotPaint = Paint()..color = AppTheme.border;
    for (var i = 0; i < 24; i++) {
      final a = 2 * math.pi * i / 24;
      canvas.drawCircle(
        Offset(c.dx + (r + 7) * math.cos(a), c.dy + (r + 7) * math.sin(a)),
        1.15,
        dotPaint,
      );
    }

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppTheme.sand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      final sweep = 2 * math.pi * clamped;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round,
      );

      final tipAngle = -math.pi / 2 + sweep;
      final tip = Offset(c.dx + r * math.cos(tipAngle), c.dy + r * math.sin(tipAngle));
      canvas.drawCircle(tip, 6.5, Paint()..color = Colors.white);
      canvas.drawCircle(tip, 4.8, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_AtomOrbitPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
