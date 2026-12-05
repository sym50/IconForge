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
              _row(theme, '去除桌面小箭头', controller.removeShortcutArrow, controller.toggleRemoveArrow),
              _divider(theme),
              _row(theme, '去除 UAC 盾牌角标', controller.removeUacShield, controller.toggleRemoveShield),
              _divider(theme),
              _row(theme, '替换后无感热刷新任务栏图标', controller.autoHotRefreshTaskbar, controller.toggleAutoHotRefreshTaskbar),
              _divider(theme),
              _row(theme, '资源管理器右键「用 DeskMint 换图标」', controller.explorerContextMenu, controller.toggleExplorerContextMenu),
              _divider(theme),
              _row(theme, '开机静默自启（免弹窗）', controller.launchAtStartup, controller.toggleLaunchAtStartup),
              _divider(theme),
              _row(theme, 'App 升级后自动换回自定义图标', controller.autoRestoreOnUpgrade, controller.toggleAutoRestore),
              _divider(theme),
              _row(theme, '随系统深浅自动切换两套图标', controller.followSystemThemeIcons, controller.toggleFollowSystemThemeIcons),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 桌面图标位置布局快照（防外接屏/切分辨率打乱）
        Container(
          padding: const EdgeInsets.all(18),
          decoration: ShapeDecoration(
            color: theme.glassSurface(),
            shape: theme.squircle(20, borderColor: theme.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('桌面图标位置布局快照', style: theme.text(size: 13.5, weight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('保存单屏 / 外接屏图标坐标，切分辨率打乱时一键还原', style: theme.text(size: 11.5, color: theme.muted)),
                      ],
                    ),
                  ),
                  Tap(
                    radius: 99,
                    normalBg: theme.accentColor,
                    hoverBg: theme.accentColor.withValues(alpha: 0.88),
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                    onTap: controller.saveCurrentLayoutPreset,
                    child: Text('保存当前布局', style: theme.text(size: 12, weight: FontWeight.w700, color: theme.accentInk)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (int i = 0; i < controller.layoutPresets.length; i++) ...[
                if (i > 0) _divider(theme),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(controller.layoutPresets[i].name, style: theme.text(size: 13, weight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(
                              '${controller.layoutPresets[i].resolution} · ${controller.layoutPresets[i].iconCount} 个图标 · ${controller.layoutPresets[i].savedAt}',
                              style: theme.text(size: 11.5, color: theme.faint),
                            ),
                          ],
                        ),
                      ),
                      Tap(
                        radius: 99,
                        normalBg: theme.raised,
                        hoverBg: theme.hover,
                        borderColor: theme.line,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        onTap: () => controller.restoreLayoutPreset(controller.layoutPresets[i].id),
                        child: Text('一键还原', style: theme.text(size: 12, weight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 6),
                      Tap(
                        radius: 99,
                        normalBg: theme.ground,
                        hoverBg: const Color(0xFFC42B1C),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        onTap: () => controller.deleteLayoutPreset(controller.layoutPresets[i].id),
                        child: Text('×', style: theme.text(size: 12, weight: FontWeight.w700, color: theme.muted)),
                      ),
                    ],
                  ),
                ),
              ],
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('最近自动守护', style: theme.text(size: 13, weight: FontWeight.w700, color: theme.muted)),
              const SizedBox(height: 10),
              for (int i = 0; i < controller.guardLogs.length; i++) ...[
                if (i > 0) _divider(theme),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${controller.guardLogs[i].appName} · ${controller.guardLogs[i].action}',
                          style: theme.text(size: 13),
                        ),
                      ),
                      Text(controller.guardLogs[i].time, style: theme.text(size: 11.5, color: theme.faint)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _divider(YpmTheme theme) => Container(height: 1, color: theme.line);

  Widget _row(YpmTheme theme, String title, bool active, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(child: Text(title, style: theme.text(size: 13.5, weight: FontWeight.w600))),
          Tap(
            radius: 99,
            normalBg: active ? theme.accentColor : theme.raised,
            hoverBg: active ? theme.accentColor.withValues(alpha: 0.9) : theme.hover,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            onTap: onTap,
            child: Text(
              active ? '已开启' : '关闭',
              style: theme.text(size: 12, weight: FontWeight.w700, color: active ? theme.accentInk : theme.muted),
            ),
          ),
        ],
      ),
    );
  }
}
