import 'dart:ui';

import 'package:flutter/cupertino.dart';

import '../theme.dart';

/// A Liquid Glass surface: translucent fill, soft sheen and a bright rim.
///
/// Live blur is the expensive part of glass, so it is off by default. Turn on
/// [blur] only for fixed bars that content scrolls behind. Anything resting on
/// the smooth app background looks the same without it.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
    this.blur = false,
  });

  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final surface = CustomPaint(
      painter: _GlassPainter(
        fill: AppColors.glassFill.resolveFrom(context),
        rim: AppColors.glassRim.resolveFrom(context),
        radius: radius,
      ),
      child: Padding(padding: padding, child: child),
    );
    if (!blur) return surface;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      // "grouped" lets all bars share one blur pass (see BackdropGroup).
      child: BackdropFilter.grouped(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: surface,
      ),
    );
  }
}

class _GlassPainter extends CustomPainter {
  const _GlassPainter({
    required this.fill,
    required this.rim,
    required this.radius,
  });

  final Color fill;
  final Color rim;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(bounds, Radius.circular(radius));
    final faint = rim.withValues(alpha: rim.a * 0.15);

    canvas
      ..drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.alphaBlend(faint, fill), fill],
          ).createShader(bounds),
      )
      ..drawRRect(
        shape.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              rim,
              faint,
              rim.withValues(alpha: rim.a * 0.6),
            ],
          ).createShader(bounds),
      );
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.fill != fill || old.rim != rim || old.radius != radius;
}
