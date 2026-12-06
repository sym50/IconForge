import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/ypm_theme.dart';

/// Draw the decorative wave in its own layer so scrolling and pointer motion
/// don't rebuild the page or invalidate the background.
class RippleBackdrop extends StatelessWidget {
  final bool enabled;
  final Widget child;

  const RippleBackdrop({super.key, required this.enabled, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final theme = YpmThemeScope.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _RipplePainter(theme.ink)),
          ),
        ),
        child,
      ],
    );
  }
}

class _RipplePainter extends CustomPainter {
  final Color ink;
  const _RipplePainter(this.ink);

  @override
  void paint(Canvas canvas, Size size) {
    for (var band = 0; band < 3; band++) {
      final dots = Path();
      for (double y = size.height * 0.47; y < size.height; y += 20) {
        for (double x = 12; x < size.width; x += 18) {
          final wave = math.sin(x * 0.018 + y * 0.024) + math.cos(y * 0.036);
          if ((wave - (band - 1) * 0.5).abs() > 0.24) continue;
          dots.addOval(
            Rect.fromCircle(center: Offset(x, y - wave), radius: 0.7),
          );
        }
      }
      canvas.drawPath(
        dots,
        Paint()..color = ink.withValues(alpha: 0.04 + band * 0.025),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter oldDelegate) =>
      oldDelegate.ink != ink;
}
