import 'package:flutter/widgets.dart';

import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import '../widgets/tap.dart';

class GuardPage extends StatelessWidget {
  final AppController controller;
  const GuardPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      children: [
        Text('守护', style: theme.text(size: 26, weight: FontWeight.w800)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          decoration: ShapeDecoration(
            color: theme.glassSurface(),
            shape: theme.squircle(20, borderColor: theme.line),
          ),
          child: Column(
            children: [
              _row(theme, '去除桌面小箭头'),
              _row(theme, '去除 UAC 盾牌角标'),
              _row(theme, '替换后刷新任务栏图标'),
              _row(
                theme,
                '资源管理器右键「在 DeskMint 中打开」',
                control: Tap(
                  radius: 99,
                  normalBg: controller.explorerContextMenu
                      ? theme.accentColor
                      : theme.raised,
                  hoverBg: theme.hover,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  onTap: controller.explorerContextMenuBusy
                      ? null
                      : controller.toggleExplorerContextMenu,
                  child: Text(
                    controller.explorerContextMenuBusy
                        ? '更新中…'
                        : controller.explorerContextMenu
                        ? '已开启'
                        : '关闭',
                    style: theme.text(
                      size: 12,
                      color: controller.explorerContextMenu
                          ? theme.accentInk
                          : theme.muted,
                    ),
                  ),
                ),
              ),
              _row(theme, '开机静默自启'),
              _row(theme, 'App 升级后自动换回自定义图标'),
              _row(theme, '随系统深浅切换图标', last: true),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: ShapeDecoration(
            color: theme.glassSurface(),
            shape: theme.squircle(20, borderColor: theme.line),
          ),
          child: Text(
            '桌面图标位置布局快照 · 待接入',
            style: theme.text(size: 13.5, color: theme.muted),
          ),
        ),
      ],
    );
  }

  Widget _row(
    YpmTheme theme,
    String title, {
    Widget? control,
    bool last = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: theme.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.text(size: 13.5, weight: FontWeight.w600),
            ),
          ),
          control ??
              Text('待接入', style: theme.text(size: 12, color: theme.faint)),
        ],
      ),
    );
  }
}
