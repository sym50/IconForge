import 'dart:ui';
import 'package:flutter/widgets.dart';
import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import '../widgets/icon_badge.dart';
import '../widgets/tap.dart';

class ResourceModal extends StatefulWidget {
  final AppController controller;

  const ResourceModal({super.key, required this.controller});

  @override
  State<ResourceModal> createState() => _ResourceModalState();
}

class _ResourceModalState extends State<ResourceModal> {
  int _pickedIndex = 0;

  static final _samples = <ShortcutItem>[
    ShortcutItem(id: 'r1', name: '文件夹', folder: 'shell32', status: ShortcutStatus.custom, glyph: IconGlyph.folder, bgStart: const Color(0xFFF59E0B), bgEnd: const Color(0xFFD97706)),
    ShortcutItem(id: 'r2', name: '终端', folder: 'shell32', status: ShortcutStatus.custom, glyph: IconGlyph.terminal, bgStart: const Color(0xFF27272A), bgEnd: const Color(0xFF09090B)),
    ShortcutItem(id: 'r3', name: '音乐', folder: 'shell32', status: ShortcutStatus.custom, glyph: IconGlyph.music, bgStart: const Color(0xFFEC4899), bgEnd: const Color(0xFF8B5CF6)),
    ShortcutItem(id: 'r4', name: '代码', folder: 'shell32', status: ShortcutStatus.custom, glyph: IconGlyph.code, bgStart: const Color(0xFF3B82F6), bgEnd: const Color(0xFF1D4ED8)),
    ShortcutItem(id: 'r5', name: '文档', folder: 'shell32', status: ShortcutStatus.custom, glyph: IconGlyph.doc, bgStart: const Color(0xFF06B6D4), bgEnd: const Color(0xFF2563EB)),
    ShortcutItem(id: 'r6', name: '闪电', folder: 'shell32', status: ShortcutStatus.custom, glyph: IconGlyph.bolt, bgStart: const Color(0xFFF97316), bgEnd: const Color(0xFFEF4444)),
    ShortcutItem(id: 'r7', name: '护盾', folder: 'shell32', status: ShortcutStatus.custom, glyph: IconGlyph.shield, bgStart: const Color(0xFF10B981), bgEnd: const Color(0xFF047857)),
    ShortcutItem(id: 'r8', name: '相机', folder: 'shell32', status: ShortcutStatus.custom, glyph: IconGlyph.camera, bgStart: const Color(0xFF8B5CF6), bgEnd: const Color(0xFF6366F1)),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final ctrl = widget.controller;

    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: const Color(0x88000000),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(20),
          child: Container(
            width: 460,
            padding: const EdgeInsets.all(20),
            decoration: ShapeDecoration(
              color: theme.surface,
              shape: theme.squircle(24, borderColor: theme.lineStrong),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('提取程序资源图标', style: theme.text(size: 17, weight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(r'C:\Windows\System32\shell32.dll', style: theme.text(size: 12, color: theme.muted)),
                        ],
                      ),
                    ),
                    Tap(
                      radius: 99,
                      normalBg: theme.raised,
                      hoverBg: theme.hover,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      onTap: () => ctrl.setResourceModal(false),
                      child: Text('关闭', style: theme.text(size: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (int i = 0; i < _samples.length; i++)
                      SizedBox(
                        width: 97,
                        child: Tap(
                          radius: 16,
                          normalBg: _pickedIndex == i ? theme.accentSoft : theme.ground,
                          hoverBg: theme.raised,
                          borderColor: _pickedIndex == i ? theme.accentColor : theme.line,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          onTap: () => setState(() => _pickedIndex = i),
                          child: Column(
                            children: [
                              IconBadge(item: _samples[i], size: 42),
                              const SizedBox(height: 6),
                              Text(
                                '#${((ctrl.resourcePage - 1) * 8 + i + 1).toString().padLeft(3, '0')}',
                                style: theme.text(size: 11, color: theme.muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Tap(
                          radius: 99,
                          normalBg: theme.raised,
                          hoverBg: theme.hover,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          onTap: () => ctrl.setResourcePage(ctrl.resourcePage > 1 ? ctrl.resourcePage - 1 : 14),
                          child: Text('上一页', style: theme.text(size: 12)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text('${ctrl.resourcePage} / 14', style: theme.text(size: 12, color: theme.muted)),
                        ),
                        Tap(
                          radius: 99,
                          normalBg: theme.raised,
                          hoverBg: theme.hover,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          onTap: () => ctrl.setResourcePage(ctrl.resourcePage < 14 ? ctrl.resourcePage + 1 : 1),
                          child: Text('下一页', style: theme.text(size: 12)),
                        ),
                      ],
                    ),
                    Tap(
                      radius: 99,
                      normalBg: theme.accentColor,
                      hoverBg: theme.accentColor.withValues(alpha: 0.88),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      onTap: () {
                        final picked = _samples[_pickedIndex];
                        ctrl.updateSelected(
                          glyph: picked.glyph,
                          bgStart: picked.bgStart,
                          bgEnd: picked.bgEnd,
                          recordUndo: true,
                        );
                        ctrl.setResourceModal(false);
                        ctrl.showToast('已导入 EXE/DLL 内嵌图标');
                      },
                      child: Text('选定使用', style: theme.text(size: 12.5, weight: FontWeight.w700, color: theme.accentInk)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
