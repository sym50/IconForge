import 'package:flutter/widgets.dart';

import '../theme/ypm_theme.dart';

class PrismRimCard extends StatefulWidget {
  final Widget child;
  final double radius;
  final bool selected;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const PrismRimCard({
    super.key,
    required this.child,
    this.radius = 18,
    this.selected = false,
    this.padding = const EdgeInsets.all(12),
    this.onTap,
  });

  @override
  State<PrismRimCard> createState() => _PrismRimCardState();
}

class _PrismRimCardState extends State<PrismRimCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final interactive = widget.onTap != null;

    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: interactive ? (_) => setState(() => _hovered = true) : null,
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: widget.padding,
          decoration: ShapeDecoration(
            color: theme.glassSurface(
              widget.selected || _hovered ? 0.94 : null,
            ),
            shape: theme.squircle(
              widget.radius,
              borderColor: widget.selected ? theme.accentColor : theme.line,
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
