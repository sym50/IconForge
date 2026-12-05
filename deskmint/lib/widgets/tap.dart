import 'package:flutter/widgets.dart';
import '../motion/prism_motion.dart';
import '../theme/ypm_theme.dart';

class Tap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final double radius;
  final Color? normalBg;
  final Color? hoverBg;
  final Color? borderColor;
  final EdgeInsetsGeometry? padding;

  const Tap({
    super.key,
    required this.child,
    this.onTap,
    this.onDoubleTap,
    this.radius = 14,
    this.normalBg,
    this.hoverBg,
    this.borderColor,
    this.padding,
  });

  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final bg = _hovered ? (widget.hoverBg ?? widget.normalBg) : widget.normalBg;

    return MouseRegion(
      cursor: (widget.onTap != null || widget.onDoubleTap != null)
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        onDoubleTap: widget.onDoubleTap,
        child: AnimatedScale(
          scale: _pressed ? 1.035 : (_hovered ? 1.012 : 1.0),
          duration: const Duration(milliseconds: 120),
          curve: PrismSprings.detentCurve,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: PrismSprings.fluidCurve,
            padding: widget.padding,
            decoration: ShapeDecoration(
              color: bg,
              shape: theme.squircle(
                widget.radius,
                borderColor: widget.borderColor,
              ),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// 棘轮刻度迟滞吸附阻尼滑块（参考 Obsidian Prism / dsh-codex-effort-slider）
class YpmSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final List<double> detents;
  final ValueChanged<double> onChanged;
  final VoidCallback? onChangeStart;

  const YpmSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.detents = const [],
    required this.onChanged,
    this.onChangeStart,
  });

  void _update(double dx, double width) {
    if (width <= 0) return;
    final t = (dx / width).clamp(0.0, 1.0);
    double next = min + t * (max - min);
    // 刻度迟滞磁吸（进入 2.4% 阈值内自动吸附）
    final snapThreshold = (max - min) * 0.024;
    for (final d in detents) {
      if ((next - d).abs() <= snapThreshold) {
        next = d;
        break;
      }
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final ratio = ((value - min) / (max - min)).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) {
              onChangeStart?.call();
              _update(d.localPosition.dx, w);
            },
            onHorizontalDragStart: (d) {
              onChangeStart?.call();
              _update(d.localPosition.dx, w);
            },
            onHorizontalDragUpdate: (d) => _update(d.localPosition.dx, w),
            child: SizedBox(
              height: 24,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: theme.raised,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 90),
                    curve: PrismSprings.fluidCurve,
                    width: w * ratio,
                    height: 6,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.accentColor.withValues(alpha: 0.72),
                          theme.accentColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: [
                        BoxShadow(
                          color: theme.accentColor.withValues(alpha: theme.dark ? 0.38 : 0.22),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                  for (final d in detents)
                    Positioned(
                      left: (((d - min) / (max - min)).clamp(0.0, 1.0) * w - 1.5).clamp(2.0, (w - 5).clamp(2.0, w)),
                      child: Container(
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          color: d <= value ? theme.accentInk.withValues(alpha: 0.7) : theme.faint.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 90),
                    curve: PrismSprings.detentCurve,
                    left: (w * ratio - 8).clamp(0.0, (w - 16).clamp(0.0, w)),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: theme.ink,
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.accentColor, width: 2.2),
                        boxShadow: [
                          BoxShadow(
                            color: theme.accentColor.withValues(alpha: 0.45),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
