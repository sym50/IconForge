import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';
import '../theme/ypm_theme.dart';

/// Windows 11 极简无边框自绘标题栏（46×32 按钮，关闭悬停 #C42B1C）
class YpmTitleBar extends StatelessWidget {
  const YpmTitleBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);

    return Container(
      height: 36,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.line, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: DragToMoveArea(
              child: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'DeskMint',
                    style: theme.text(size: 12, weight: FontWeight.w600, color: theme.muted),
                  ),
                ),
              ),
            ),
          ),
          _CaptionButton(
            label: '─',
            onTap: () => windowManager.minimize(),
          ),
          _CaptionButton(
            label: '□',
            onTap: () async {
              if (await windowManager.isMaximized()) {
                await windowManager.unmaximize();
              } else {
                await windowManager.maximize();
              }
            },
          ),
          _CaptionButton(
            label: '✕',
            isClose: true,
            onTap: () => windowManager.close(),
          ),
        ],
      ),
    );
  }
}

class _CaptionButton extends StatefulWidget {
  final String label;
  final bool isClose;
  final VoidCallback onTap;

  const _CaptionButton({
    required this.label,
    required this.onTap,
    this.isClose = false,
  });

  @override
  State<_CaptionButton> createState() => _CaptionButtonState();
}

class _CaptionButtonState extends State<_CaptionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final bg = _hovered
        ? (widget.isClose ? const Color(0xFFC42B1C) : theme.hover)
        : const Color(0x00000000);
    final fg = _hovered
        ? (widget.isClose ? const Color(0xFFFFFFFF) : theme.ink)
        : theme.muted;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 46,
          height: 36,
          color: bg,
          alignment: Alignment.center,
          child: Text(widget.label, style: theme.text(size: 12, color: fg)),
        ),
      ),
    );
  }
}
