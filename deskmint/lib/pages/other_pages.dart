import 'package:flutter/widgets.dart';
import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import '../widgets/tap.dart';

class SettingsPage extends StatefulWidget {
  final AppController controller;
  const SettingsPage({super.key, required this.controller});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _sourceCtrl;
  final FocusNode _sourceFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _sourceCtrl = TextEditingController(text: widget.controller.communitySourceUrl);
  }

  @override
  void dispose() {
    _sourceCtrl.dispose();
    _sourceFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final controller = widget.controller;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      children: [
        Text('设置', style: theme.text(size: 26, weight: FontWeight.w800)),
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
              Text('色板', style: theme.text(size: 13, weight: FontWeight.w700, color: theme.muted)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in PrismPalette.values)
                    Tap(
                      radius: 12,
                      normalBg: controller.palette == p ? theme.accentSoft : theme.ground,
                      hoverBg: theme.raised,
                      borderColor: controller.palette == p ? theme.accentColor : theme.line,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      onTap: () => controller.setPalette(p),
                      child: Text(
                        p.label,
                        style: theme.text(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: controller.palette == p ? theme.accentColor : theme.muted,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('强调色', style: theme.text(size: 13, weight: FontWeight.w700, color: theme.muted)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in YpmAccent.values)
                    Tap(
                      radius: 99,
                      normalBg: controller.accent == a ? theme.accentSoft : theme.ground,
                      hoverBg: theme.raised,
                      borderColor: controller.accent == a ? theme.accentColor : theme.line,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      onTap: () => controller.setAccent(a),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 10, height: 10, decoration: BoxDecoration(color: theme.accentOf(a), shape: BoxShape.circle)),
                          const SizedBox(width: 7),
                          Text(a.label, style: theme.text(size: 12)),
                        ],
                      ),
                    ),
                ],
              ),
              Container(height: 1, color: theme.line, margin: const EdgeInsets.symmetric(vertical: 14)),
              Row(
                children: [
                  Expanded(child: Text('字符波纹背景', style: theme.text(size: 13.5, weight: FontWeight.w600))),
                  Tap(
                    radius: 99,
                    normalBg: controller.showRippleSea ? theme.accentColor : theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    onTap: controller.toggleRippleSea,
                    child: Text(
                      controller.showRippleSea ? '已开启' : '关闭',
                      style: theme.text(size: 12, weight: FontWeight.w600, color: controller.showRippleSea ? theme.accentInk : theme.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 在线图标源（默认预填，支持自定义修改）
        Container(
          padding: const EdgeInsets.all(18),
          decoration: ShapeDecoration(
            color: theme.glassSurface(),
            shape: theme.squircle(20, borderColor: theme.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('在线图标源', style: theme.text(size: 13, weight: FontWeight.w700, color: theme.muted)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: ShapeDecoration(
                  color: theme.ground,
                  shape: theme.squircle(12, borderColor: theme.line),
                ),
                child: EditableText(
                  controller: _sourceCtrl,
                  focusNode: _sourceFocus,
                  style: theme.text(size: 12.5),
                  cursorColor: theme.accentColor,
                  backgroundCursorColor: theme.raised,
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Tap(
                    radius: 99,
                    normalBg: theme.accentColor,
                    hoverBg: theme.accentColor.withValues(alpha: 0.88),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    onTap: () => controller.subscribeCommunitySource(_sourceCtrl.text),
                    child: Text('保存图标源地址', style: theme.text(size: 12, weight: FontWeight.w700, color: theme.accentInk)),
                  ),
                  const SizedBox(width: 8),
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    onTap: () {
                      controller.resetCommunitySource();
                      _sourceCtrl.text = controller.communitySourceUrl;
                    },
                    child: Text('恢复默认', style: theme.text(size: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(18),
          decoration: ShapeDecoration(
            color: theme.glassSurface(),
            shape: theme.squircle(20, borderColor: theme.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('数据与维护', style: theme.text(size: 13, weight: FontWeight.w700, color: theme.muted)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text('WebDAV 备份 · 待接入', style: theme.text(size: 12)),
                  ),
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text('还原原始图标 · 待接入', style: theme.text(size: 12)),
                  ),
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text('修复系统图标缓存 · 待接入', style: theme.text(size: 12)),
                  ),
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text('创建微软商店快捷方式 · 待接入', style: theme.text(size: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
