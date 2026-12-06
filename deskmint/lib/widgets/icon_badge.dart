import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import '../models/shortcut_item.dart';

class IconBadge extends StatelessWidget {
  final ShortcutItem item;
  final double size;

  const IconBadge({
    super.key,
    required this.item,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final preview = item.artworkBytes ?? item.previewPng;
    final rad = item.angle * math.pi / 180.0;
    final alignStart = Alignment(-math.cos(rad), -math.sin(rad));
    final alignEnd = Alignment(math.cos(rad), math.sin(rad));
    final isLightBg = item.bgStart.computeLuminance() > 0.72;
    final fg = isLightBg ? const Color(0xFF18181B) : const Color(0xFFFFFFFF);
    final corner = (item.radius / 100.0) * size;

    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: alignStart,
          end: alignEnd,
          colors: [item.bgStart, item.bgEnd],
        ),
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(corner * 2.1),
        ),
        shadows: [
          BoxShadow(
            color: const Color(0x55000000),
            blurRadius: (size * 0.22).clamp(4.0, 24.0),
            offset: Offset(0, (size * 0.08).clamp(2.0, 10.0)),
          ),
        ],
      ),
      child: Center(
        child: SizedBox(
          width: size * (item.scale / 100.0) * 0.56,
          height: size * (item.scale / 100.0) * 0.56,
          child: preview != null
              ? Image.memory(
                  preview,
                  fit: BoxFit.contain,
                  cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
                  errorBuilder: (_, __, ___) => CustomPaint(painter: _GlyphPainter(item.glyph, fg)),
                )
              : CustomPaint(painter: _GlyphPainter(item.glyph, fg)),
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  final IconGlyph glyph;
  final Color color;

  _GlyphPainter(this.glyph, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.width * 0.11).clamp(1.4, 4.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    switch (glyph) {
      case IconGlyph.code:
        final left = Path()
          ..moveTo(w * 0.36, h * 0.22)
          ..lineTo(w * 0.10, h * 0.50)
          ..lineTo(w * 0.36, h * 0.78);
        final right = Path()
          ..moveTo(w * 0.64, h * 0.22)
          ..lineTo(w * 0.90, h * 0.50)
          ..lineTo(w * 0.64, h * 0.78);
        canvas.drawPath(left, p);
        canvas.drawPath(right, p);
        break;
      case IconGlyph.music:
        canvas.drawLine(Offset(w * 0.35, h * 0.74), Offset(w * 0.35, h * 0.20), p);
        canvas.drawLine(Offset(w * 0.80, h * 0.66), Offset(w * 0.80, h * 0.12), p);
        canvas.drawLine(Offset(w * 0.35, h * 0.20), Offset(w * 0.80, h * 0.12), p);
        canvas.drawCircle(Offset(w * 0.24, h * 0.76), w * 0.12, p);
        canvas.drawCircle(Offset(w * 0.69, h * 0.68), w * 0.12, p);
        break;
      case IconGlyph.terminal:
        final chevron = Path()
          ..moveTo(w * 0.15, h * 0.26)
          ..lineTo(w * 0.44, h * 0.52)
          ..lineTo(w * 0.15, h * 0.78);
        canvas.drawPath(chevron, p);
        canvas.drawLine(Offset(w * 0.52, h * 0.78), Offset(w * 0.88, h * 0.78), p);
        break;
      case IconGlyph.doc:
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.18, h * 0.10, w * 0.64, h * 0.80), Radius.circular(w * 0.10)),
          p,
        );
        canvas.drawLine(Offset(w * 0.34, h * 0.42), Offset(w * 0.66, h * 0.42), p);
        canvas.drawLine(Offset(w * 0.34, h * 0.62), Offset(w * 0.58, h * 0.62), p);
        break;
      case IconGlyph.bolt:
        final bolt = Path()
          ..moveTo(w * 0.58, h * 0.08)
          ..lineTo(w * 0.18, h * 0.56)
          ..lineTo(w * 0.50, h * 0.56)
          ..lineTo(w * 0.42, h * 0.92)
          ..lineTo(w * 0.82, h * 0.44)
          ..lineTo(w * 0.50, h * 0.44)
          ..close();
        canvas.drawPath(bolt, p);
        break;
      case IconGlyph.shield:
        final shield = Path()
          ..moveTo(w * 0.50, h * 0.10)
          ..lineTo(w * 0.84, h * 0.24)
          ..lineTo(w * 0.84, h * 0.52)
          ..quadraticBezierTo(w * 0.84, h * 0.80, w * 0.50, h * 0.92)
          ..quadraticBezierTo(w * 0.16, h * 0.80, w * 0.16, h * 0.52)
          ..lineTo(w * 0.16, h * 0.24)
          ..close();
        canvas.drawPath(shield, p);
        break;
      case IconGlyph.spark:
        final star = Path()
          ..moveTo(w * 0.50, h * 0.08)
          ..quadraticBezierTo(w * 0.50, h * 0.50, w * 0.92, h * 0.50)
          ..quadraticBezierTo(w * 0.50, h * 0.50, w * 0.50, h * 0.92)
          ..quadraticBezierTo(w * 0.50, h * 0.50, w * 0.08, h * 0.50)
          ..quadraticBezierTo(w * 0.50, h * 0.50, w * 0.50, h * 0.08);
        canvas.drawPath(star, p);
        break;
      case IconGlyph.camera:
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.10, h * 0.26, w * 0.80, h * 0.56), Radius.circular(w * 0.12)),
          p,
        );
        canvas.drawCircle(Offset(w * 0.50, h * 0.54), w * 0.16, p);
        break;
      case IconGlyph.folder:
        final f = Path()
          ..moveTo(w * 0.10, h * 0.24)
          ..lineTo(w * 0.40, h * 0.24)
          ..lineTo(w * 0.50, h * 0.36)
          ..lineTo(w * 0.90, h * 0.36)
          ..lineTo(w * 0.90, h * 0.80)
          ..lineTo(w * 0.10, h * 0.80)
          ..close();
        canvas.drawPath(f, p);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph || oldDelegate.color != color;
}
