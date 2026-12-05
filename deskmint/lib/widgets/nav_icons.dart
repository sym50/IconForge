import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import '../motion/prism_motion.dart';

enum RailIconKind { library, skeuo, guard, settings, moon, sun }

/// 移植 FlClash AnimatedGlyph：选中时从描边向内连续填实 (fill 0->1)，细节自动镂空反白并带弹性 Pop
class AnimatedRailIcon extends StatelessWidget {
  final RailIconKind kind;
  final Color color;
  final bool filled;
  final double size;

  const AnimatedRailIcon({
    super.key,
    required this.kind,
    required this.color,
    required this.filled,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: filled ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 240),
      curve: PrismSprings.detentCurve,
      builder: (context, t, _) {
        final fill = t.clamp(0.0, 1.0);
        // 填充中段轻微弹性 Pop（最高 1.08x）
        final popScale = 1.0 + math.sin(fill * math.pi) * 0.08;
        return Transform.scale(
          scale: popScale,
          child: SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _MorphGlyphPainter(kind: kind, color: color, fill: fill),
            ),
          ),
        );
      },
    );
  }
}

class _MorphGlyphPainter extends CustomPainter {
  final RailIconKind kind;
  final Color color;
  final double fill;

  _MorphGlyphPainter({required this.kind, required this.color, required this.fill});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final bounds = Offset.zero & size;

    // 单层离屏合成：保证半透明色均匀不叠加，且 BlendMode.clear 仅镂空图标自身像素
    canvas.saveLayer(bounds, Paint()..color = Color.fromRGBO(255, 255, 255, color.a));
    final opaqueColor = color.withValues(alpha: 1.0);

    final strokeP = Paint()
      ..color = opaqueColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (1.85 + 0.35 * fill) * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillP = Paint()
      ..color = opaqueColor.withValues(alpha: fill)
      ..style = PaintingStyle.fill;

    final cutoutP = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case RailIconKind.library:
        for (final rect in [
          Rect.fromLTWH(3 * s, 3 * s, 7.2 * s, 7.2 * s),
          Rect.fromLTWH(13.8 * s, 3 * s, 7.2 * s, 7.2 * s),
          Rect.fromLTWH(3 * s, 13.8 * s, 7.2 * s, 7.2 * s),
          Rect.fromLTWH(13.8 * s, 13.8 * s, 7.2 * s, 7.2 * s),
        ]) {
          final rr = RRect.fromRectAndRadius(rect, Radius.circular(2.3 * s));
          if (fill > 0.01) canvas.drawRRect(rr, fillP);
          canvas.drawRRect(rr, strokeP);
        }
        break;

      case RailIconKind.skeuo:
        // 方案 B：经典锤子圆徽章（17x17 光学包围盒，选中时外圆连续填实、内部锤形镂空反白）
        final center = Offset(12 * s, 12 * s);
        final r = 8.6 * s;
        if (fill > 0.01) canvas.drawCircle(center, r, fillP);
        canvas.drawCircle(center, r, strokeP);

        final hammer = Path()
          ..moveTo(8.5 * s, 9.2 * s)
          ..lineTo(15.5 * s, 9.2 * s)
          ..moveTo(12 * s, 9.2 * s)
          ..lineTo(12 * s, 15.8 * s);
        if (fill < 0.5) {
          canvas.drawPath(
            hammer,
            Paint()
              ..color = opaqueColor.withValues(alpha: 1.0 - fill * 2)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0 * s
              ..strokeCap = StrokeCap.round,
          );
        } else {
          canvas.drawPath(hammer, cutoutP);
        }
        break;

      case RailIconKind.guard:
        final shield = Path()
          ..moveTo(12 * s, 2.8 * s)
          ..lineTo(19.5 * s, 5.8 * s)
          ..lineTo(19.5 * s, 11.8 * s)
          ..quadraticBezierTo(19.5 * s, 17.6 * s, 12 * s, 21.2 * s)
          ..quadraticBezierTo(4.5 * s, 17.6 * s, 4.5 * s, 11.8 * s)
          ..lineTo(4.5 * s, 5.8 * s)
          ..close();
        if (fill > 0.01) canvas.drawPath(shield, fillP);
        canvas.drawPath(shield, strokeP);

        final check = Path()
          ..moveTo(8.8 * s, 12.1 * s)
          ..lineTo(11.1 * s, 14.4 * s)
          ..lineTo(15.5 * s, 9.8 * s);
        // 前半程淡出描边，后半程转为镂空反白（与 FlClash GlyphPainter 一致）
        if (fill < 0.5) {
          canvas.drawPath(
            check,
            Paint()
              ..color = opaqueColor.withValues(alpha: 1.0 - fill * 2)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.9 * s
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
        } else {
          canvas.drawPath(check, cutoutP);
        }
        break;

      case RailIconKind.settings:
        canvas.drawLine(Offset(3.5 * s, 5.5 * s), Offset(20.5 * s, 5.5 * s), strokeP);
        canvas.drawLine(Offset(3.5 * s, 12 * s), Offset(20.5 * s, 12 * s), strokeP);
        canvas.drawLine(Offset(3.5 * s, 18.5 * s), Offset(20.5 * s, 18.5 * s), strokeP);
        final knobP = Paint()
          ..color = opaqueColor
          ..style = PaintingStyle.fill;
        final shift = fill * 2.2 * s;
        final r = (2.2 + 0.4 * fill) * s;
        canvas.drawCircle(Offset(9 * s + shift, 5.5 * s), r, knobP);
        canvas.drawCircle(Offset(15.5 * s - shift, 12 * s), r, knobP);
        canvas.drawCircle(Offset(10.5 * s + shift, 18.5 * s), r, knobP);
        break;

      case RailIconKind.moon:
        final moon = Path()
          ..moveTo(19.5 * s, 14.5 * s)
          ..arcToPoint(Offset(9.5 * s, 4.5 * s), radius: Radius.circular(8.2 * s), clockwise: true, largeArc: true)
          ..arcToPoint(Offset(19.5 * s, 14.5 * s), radius: Radius.circular(6.5 * s), clockwise: false)
          ..close();
        if (fill > 0.01) canvas.drawPath(moon, fillP);
        canvas.drawPath(moon, strokeP);
        break;

      case RailIconKind.sun:
        canvas.drawCircle(Offset(12 * s, 12 * s), 4.2 * s, strokeP);
        for (int i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            Offset(12 * s + math.cos(a) * 6.8 * s, 12 * s + math.sin(a) * 6.8 * s),
            Offset(12 * s + math.cos(a) * 9.0 * s, 12 * s + math.sin(a) * 9.0 * s),
            strokeP,
          );
        }
        break;

      default:
        canvas.drawCircle(Offset(12 * s, 12 * s), 7 * s, strokeP);
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MorphGlyphPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color || oldDelegate.fill != fill;
}
