import 'package:flutter/widgets.dart';
import '../theme/ypm_theme.dart';

/// 240px 实时追光棱镜边框卡片（参考 Obsidian Prism 240px Prism Rim Glow）
/// 仅在鼠标悬停活跃时重绘局部边界高光，移出后 0fps 静止。
class PrismRimCard extends StatefulWidget {
  final Widget child;
  final double radius;
  final bool selected;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;

  const PrismRimCard({
    super.key,
    required this.child,
    this.radius = 18,
    this.selected = false,
    this.padding = const EdgeInsets.all(12),
    this.onTap,
    this.onDoubleTap,
  });

  @override
  State<PrismRimCard> createState() => _PrismRimCardState();
}

class _PrismRimCardState extends State<PrismRimCard> {
  Offset? _pointer;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final showRim = theme.enablePrismRim && _pointer != null;

    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onHover: (e) => setState(() => _pointer = e.localPosition),
      onExit: (_) => setState(() => _pointer = null),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        onDoubleTap: widget.onDoubleTap,
        child: AnimatedScale(
          scale: _pressed ? 0.972 : (_pointer != null ? 1.008 : 1.0),
          duration: const Duration(milliseconds: 140),
          curve: const Cubic(0.22, 1.0, 0.36, 1.0),
          child: CustomPaint(
            foregroundPainter: showRim
                ? _PrismRimPainter(
                    pointer: _pointer!,
                    radius: widget.radius,
                    glowColor: theme.accentColor,
                    dark: theme.dark,
                  )
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: widget.padding,
              decoration: ShapeDecoration(
                color: widget.selected
                    ? theme.glassSurface(0.94)
                    : (_pointer != null ? theme.glassSurface(0.90) : theme.glassSurface()),
                shape: theme.squircle(
                  widget.radius,
                  borderColor: widget.selected ? theme.accentColor : theme.line,
                ),
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class _PrismRimPainter extends CustomPainter {
  final Offset pointer;
  final double radius;
  final Color glowColor;
  final bool dark;

  _PrismRimPainter({
    required this.pointer,
    required this.radius,
    required this.glowColor,
    required this.dark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.75), Radius.circular(radius));

    // 240px 半径实时追光棱镜折射高光边框
    final shader = RadialGradient(
      center: Alignment(
        (pointer.dx / size.width) * 2 - 1,
        (pointer.dy / size.height) * 2 - 1,
      ),
      radius: 240.0 / (size.longestSide == 0 ? 240.0 : size.longestSide),
      colors: [
        glowColor.withValues(alpha: dark ? 0.85 : 0.65),
        glowColor.withValues(alpha: dark ? 0.22 : 0.14),
        glowColor.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.45, 1.0],
    ).createShader(rect);

    final paint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _PrismRimPainter oldDelegate) =>
      oldDelegate.pointer != pointer || oldDelegate.glowColor != glowColor;
}
