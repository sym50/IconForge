import 'dart:ui';
import 'package:flutter/widgets.dart';
import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import 'icon_badge.dart';
import 'tap.dart';

class FloatingDock extends StatelessWidget {
  final AppController controller;
  const FloatingDock({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final sel = controller.selected;

    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 62,
          padding: const EdgeInsets.only(left: 14, right: 12),
          decoration: BoxDecoration(
            color: theme.glassDock(),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: theme.lineStrong, width: 1),
          ),
          child: Row(
            children: [
              if (!controller.batchMode) ...[
                IconBadge(item: sel, size: 38),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  controller.batchMode
                      ? '已选 ${controller.batchSelectedIds.length} 项'
                      : sel.name,
                  style: theme.text(size: 13.5, weight: FontWeight.w600),
                ),
              ),
              Tap(
                radius: 99,
                normalBg: theme.accentColor,
                hoverBg: theme.accentColor.withValues(alpha: 0.88),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                onTap: () {
                  if (controller.batchMode) {
                    controller.applyBatchPreset(AppController.presets[1]);
                  } else {
                    controller.updateSelected();
                    controller.closeEditor();
                    controller.showToast('已应用并自动刷新桌面');
                  }
                },
                child: Text(
                  controller.batchMode ? '✓ 批量套用风格' : '✓ 应用',
                  style: theme.text(size: 12.5, weight: FontWeight.w700, color: theme.accentInk),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
