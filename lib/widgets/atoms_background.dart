import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'atoms_icons.dart';

/// Rich warm sand-parchment background with 3D blind-embossed letterpress typography ("chữ nổi nền").
class AtomsBackground extends StatelessWidget {
  const AtomsBackground({
    super.key,
    required this.child,
    this.watermark = 'ATOMIC',
    this.subWatermark = '1%',
  });

  final Widget child;
  final String watermark;
  final String subWatermark;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.backgroundTop,
            AppTheme.background,
            AppTheme.backgroundBottom,
          ],
          stops: [0.0, 0.52, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _AtomsEmbossedBackdropPainter(
                  watermark: watermark,
                  subWatermark: subWatermark,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AtomsEmbossedBackdropPainter extends CustomPainter {
  const _AtomsEmbossedBackdropPainter({
    required this.watermark,
    required this.subWatermark,
  });

  final String watermark;
  final String subWatermark;

  void _paintEmbossedText(
    Canvas canvas, {
    required String text,
    required Offset position,
    required double fontSize,
    double rotation = 0.0,
    double letterSpacing = 2.0,
  }) {
    canvas.save();
    canvas.translate(position.dx, position.dy);
    if (rotation != 0.0) {
      canvas.rotate(rotation);
    }

    TextPainter buildTp(Color color) {
      return TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'BeVietnamPro',
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: letterSpacing,
            height: 0.95,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    }

    // 1. Lower-right cast shadow (umber depth under raised paper bevel)
    final shadowTp = buildTp(const Color(0x2B8B7250));
    shadowTp.paint(canvas, const Offset(2.0, 2.4));

    // 2. Upper-left sunlit bevel highlight (crisp cream-white ridge)
    final highlightTp = buildTp(const Color(0xB8FFFDF8));
    highlightTp.paint(canvas, const Offset(-1.7, -1.7));

    // 3. Raised letterpress paper face (slightly lighter warm sand than canvas)
    final faceTp = buildTp(const Color(0xFFEDE3D0));
    faceTp.paint(canvas, Offset.zero);

    canvas.restore();
  }

  void _paintEmbossedPebble(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double rotation,
  }) {
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 1.35),
    );
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: radius * 2,
      height: radius * 1.88,
    );
    final path = shape.getOuterPath(box);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    canvas.drawPath(
      path.shift(const Offset(2.2, 2.6)),
      Paint()..color = const Color(0x228B7250),
    );
    canvas.drawPath(
      path.shift(const Offset(-1.8, -1.8)),
      Paint()..color = const Color(0x9EFFFDF8),
    );
    canvas.drawPath(
      path,
      Paint()..color = const Color(0xFFECE2CE),
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final full = Rect.fromLTWH(0, 0, size.width, size.height);

    // Warm golden sunlight wash top-right & soft terracotta glow bottom-left.
    canvas.drawRect(
      full,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.85, -0.78),
          radius: 0.95,
          colors: [
            Color(0x36FFCF48),
            Color(0x00E9DFCB),
          ],
        ).createShader(full),
    );
    canvas.drawRect(
      full,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.85, 0.75),
          radius: 1.0,
          colors: [
            Color(0x1FEA580C),
            Color(0x00E2D5BC),
          ],
        ).createShader(full),
    );

    // Tactile embossed organic pebble shapes in background.
    _paintEmbossedPebble(
      canvas,
      center: Offset(size.width * 0.86, size.height * 0.20),
      radius: 58,
      rotation: -0.22,
    );
    _paintEmbossedPebble(
      canvas,
      center: Offset(size.width * 0.14, size.height * 0.72),
      radius: 68,
      rotation: 0.18,
    );

    // Monumental 3D blind-embossed typography ("chữ nổi nền").
    _paintEmbossedText(
      canvas,
      text: subWatermark,
      position: Offset(size.width * 0.54, size.height * 0.11),
      fontSize: 112,
      letterSpacing: -2.0,
      rotation: -0.04,
    );

    _paintEmbossedText(
      canvas,
      text: watermark,
      position: Offset(-12, size.height * 0.36),
      fontSize: 74,
      letterSpacing: 4.0,
      rotation: -0.05,
    );

    _paintEmbossedText(
      canvas,
      text: 'HABITS',
      position: Offset(size.width * 0.14, size.height * 0.50),
      fontSize: 68,
      letterSpacing: 5.0,
      rotation: -0.05,
    );

    _paintEmbossedText(
      canvas,
      text: 'TINY CHANGES',
      position: Offset(16, size.height * 0.79),
      fontSize: 32,
      letterSpacing: 3.5,
    );

    // Delicate top-right dot-matrix book texture.
    final focal = Offset(size.width * 0.86, 36);
    final maxDist = math.max(size.width * 0.62, 200.0);
    const step = 12.0;
    for (double y = 10; y < 230 && y < size.height; y += step) {
      for (double x = 10; x < size.width; x += step) {
        final d = (Offset(x, y) - focal).distance;
        if (d >= maxDist) continue;
        final t = 1.0 - (d / maxDist);
        final alpha = (t * t * 0.36).clamp(0.0, 0.36);
        if (alpha < 0.02) continue;
        canvas.drawCircle(
          Offset(x, y),
          1.25,
          Paint()..color = const Color(0xFF9E8E76).withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_AtomsEmbossedBackdropPainter oldDelegate) =>
      oldDelegate.watermark != watermark ||
      oldDelegate.subWatermark != subWatermark;
}

/// Editorial iOS header bar (Logo squircle + title with filled amber pebble dot + top-right action).
class AtomsTopBar extends StatelessWidget {
  const AtomsTopBar({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
        child: Row(
          children: [
            const AtomsAppLogo(size: 38),
            const SizedBox(width: 11),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.only(left: 3),
                    decoration: ShapeDecoration(
                      color: AppTheme.primary,
                      shape: AppTheme.squircle(radius: 4),
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Modal bottom-sheet header (grabber bar + title + filled sand circular × close button).
class AtomsSheetHeader extends StatelessWidget {
  const AtomsSheetHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFC7BCA9),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            Material(
              color: AppTheme.ink,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).pop(),
                child: const SizedBox(
                  width: 30,
                  height: 30,
                  child: Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
