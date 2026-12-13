import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

class AtomCelebration {
  static void show(BuildContext context, {Offset? origin}) {
    HapticFeedback.mediumImpact();
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: _AtomBurstWidget(
          origin: origin,
          onComplete: () {
            if (entry.mounted) entry.remove();
          },
        ),
      ),
    );
    overlay.insert(entry);
  }
}

class _AtomBurstWidget extends StatefulWidget {
  const _AtomBurstWidget({required this.onComplete, this.origin});

  final Offset? origin;
  final VoidCallback onComplete;

  @override
  State<_AtomBurstWidget> createState() => _AtomBurstWidgetState();
}

class _AtomBurstWidgetState extends State<_AtomBurstWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward().whenComplete(widget.onComplete);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          size: MediaQuery.sizeOf(context),
          painter: _AtomBurstPainter(
            progress: _controller.value,
            origin: widget.origin,
          ),
        );
      },
    );
  }
}

class _AtomBurstPainter extends CustomPainter {
  _AtomBurstPainter({required this.progress, this.origin});

  final double progress;
  final Offset? origin;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOutCubic.transform(progress);
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final center = origin ?? Offset(size.width / 2, size.height * 0.45);
    final maxRadius = math.min(size.width, size.height) * 0.48;

    if (t > 0.01) {
      final waveRadius = maxRadius * t;
      final waveRect = Rect.fromCircle(center: center, radius: waveRadius);
      canvas.drawCircle(
        center,
        waveRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppTheme.gold.withValues(alpha: 0.0),
              AppTheme.gold.withValues(alpha: opacity * 0.28),
              AppTheme.primary.withValues(alpha: opacity * 0.08),
            ],
            stops: const [0.45, 0.85, 1.0],
          ).createShader(waveRect),
      );
    }

    canvas.drawCircle(
      center,
      maxRadius * 0.85 * t,
      Paint()
        ..color = AppTheme.primary.withValues(alpha: opacity * 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(
      center,
      maxRadius * 0.55 * t,
      Paint()
        ..color = AppTheme.good.withValues(alpha: opacity * 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    const palette = [
      AppTheme.gold,
      AppTheme.amber,
      AppTheme.primary,
      AppTheme.good,
    ];
    const count = 16;
    for (var i = 0; i < count; i++) {
      final angle = (2 * math.pi * i / count) + (i.isEven ? 0.1 : -0.06);
      final dist = maxRadius * (0.35 + (i % 4) * 0.20) * t;
      final pos = Offset(
        center.dx + dist * math.cos(angle),
        center.dy + dist * math.sin(angle),
      );
      final r = (6.5 - 3.8 * progress).clamp(1.5, 7.0);
      final paint = Paint()
        ..color = palette[i % palette.length].withValues(alpha: opacity * 0.94);

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle + progress * 1.4);
      final pebblePath = ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(r * 1.4),
      ).getOuterPath(
        Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 1.85),
      );
      canvas.drawPath(pebblePath, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_AtomBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.origin != origin;
}

class AnimatedPressScale extends StatefulWidget {
  const AnimatedPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  State<AnimatedPressScale> createState() => _AnimatedPressScaleState();
}

class _AnimatedPressScaleState extends State<AnimatedPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    Widget body = Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.978 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );

    if (widget.onTap != null || widget.onLongPress != null) {
      body = GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: body,
      );
    }
    return body;
  }
}

/// Solid dark-espresso "+" pill button with golden-marigold inner circle (matching Atoms iOS screenshot 3).
class AtomsHeaderAddButton extends StatefulWidget {
  const AtomsHeaderAddButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<AtomsHeaderAddButton> createState() => _AtomsHeaderAddButtonState();
}

class _AtomsHeaderAddButtonState extends State<AtomsHeaderAddButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.selectionClick();
    _controller.forward(from: 0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final shape = AppTheme.squircle(radius: 24);
    return Tooltip(
      message: widget.tooltip,
      child: Material(
        color: AppTheme.espresso,
        elevation: 2,
        shadowColor: const Color(0x381E1C1A),
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: _handleTap,
          child: SizedBox(
            width: 46,
            height: 36,
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final angle = _controller.value * (math.pi / 2);
                  final scale =
                      1.0 + math.sin(_controller.value * math.pi) * 0.14;
                  return Transform.rotate(
                    angle: angle,
                    child: Transform.scale(scale: scale, child: child),
                  );
                },
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.gold,
                  ),
                  child: const Icon(
                    Icons.add,
                    size: 16,
                    color: AppTheme.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft warm-sand filled "⋯" pill button.
class AtomsMorePill extends StatelessWidget {
  const AtomsMorePill({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Tùy chọn',
      child: Material(
        color: AppTheme.sand,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: const SizedBox(
            width: 34,
            height: 22,
            child: Icon(
              Icons.more_horiz,
              size: 16,
              color: AppTheme.ink,
            ),
          ),
        ),
      ),
    );
  }
}
