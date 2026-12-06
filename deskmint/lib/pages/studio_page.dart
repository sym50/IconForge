import 'package:flutter/widgets.dart';
import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import '../widgets/icon_badge.dart';
import '../widgets/itunes_icon_picker.dart';
import '../widgets/tap.dart';

class StudioPage extends StatelessWidget {
  final AppController controller;
  const StudioPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final sel = controller.selected;
    if (sel == null) return const SizedBox.shrink();
    const sources = ['社区源', 'iTunes', '本地图片', '提取 EXE'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 108),
      children: [
        Row(
          children: [
            Tap(
              radius: 99,
              normalBg: theme.raised,
              hoverBg: theme.hover,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              onTap: controller.closeEditor,
              child: Text('← 返回', style: theme.text(size: 12, weight: FontWeight.w600)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(sel.name, style: theme.text(size: 22, weight: FontWeight.w800))),
            Tap(
              radius: 99,
              normalBg: theme.raised,
              hoverBg: theme.hover,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              onTap: controller.undo,
              child: Text('撤销', style: theme.text(size: 12)),
            ),
          ],
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 660;
            final preview = Container(
              padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
              decoration: ShapeDecoration(
                color: theme.glassSurface(),
                shape: theme.squircle(24, borderColor: theme.line),
              ),
              child: Center(child: IconBadge(item: sel, size: 152)),
            );

            final controls = Container(
              padding: const EdgeInsets.all(20),
              decoration: ShapeDecoration(
                color: theme.glassSurface(),
                shape: theme.squircle(24, borderColor: theme.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('换图来源', style: theme.text(size: 11.5, weight: FontWeight.w600, color: theme.muted)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: ShapeDecoration(color: theme.ground, shape: theme.squircle(12, borderColor: theme.line)),
                    child: Row(
                      children: [
                        for (final s in sources)
                          Expanded(
                            child: Tap(
                              radius: 9,
                              normalBg: controller.sourceTab == s ? theme.raised : const Color(0x00000000),
                              hoverBg: theme.hover,
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              onTap: () {
                                controller.setSourceTab(s);
                                if (s == '提取 EXE') controller.setResourceModal(true);
                              },
                              child: Center(child: Text(s, style: theme.text(size: 12, weight: FontWeight.w600))),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (controller.sourceTab == 'iTunes') ...[
                    const SizedBox(height: 10),
                    ITunesIconPicker(
                      key: ValueKey(sel.id),
                      initialQuery: sel.name,
                      onSelect: (bytes) => controller.previewItunesArtwork(sel.id, bytes),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('风格与多变体', style: theme.text(size: 11.5, weight: FontWeight.w600, color: theme.muted)),
                      Tap(
                        radius: 99,
                        normalBg: controller.softShadowEnabled ? theme.accentSoft : theme.raised,
                        hoverBg: theme.hover,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        onTap: controller.toggleSoftShadow,
                        child: Text(
                          controller.softShadowEnabled ? '拟物软投影 · 开' : '拟物软投影 · 关',
                          style: theme.text(size: 11, weight: FontWeight.w600, color: controller.softShadowEnabled ? theme.accentColor : theme.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Tap(
                        radius: 99,
                        normalBg: theme.accentSoft,
                        hoverBg: theme.hover,
                        borderColor: theme.accentColor,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        onTap: controller.applyWallpaperPalette,
                        child: Text('壁纸同色', style: theme.text(size: 12, weight: FontWeight.w600, color: theme.accentColor)),
                      ),
                      for (final p in AppController.presets)
                        Tap(
                          radius: 99,
                          normalBg: theme.raised,
                          hoverBg: theme.hover,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          onTap: () => controller.applyPreset(p),
                          child: Text(p.name, style: theme.text(size: 12)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('圆角', style: theme.text(size: 11.5, weight: FontWeight.w600, color: theme.muted)),
                      Text('${sel.radius.round()}%', style: theme.text(size: 11.5, color: theme.muted)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  YpmSlider(
                    value: sel.radius,
                    min: 0,
                    max: 50,
                    detents: const [0, 18, 24, 28, 50],
                    onChangeStart: controller.pushUndo,
                    onChanged: (v) => controller.updateSelected(radius: v),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('缩放', style: theme.text(size: 11.5, weight: FontWeight.w600, color: theme.muted)),
                      Text('${sel.scale.round()}%', style: theme.text(size: 11.5, color: theme.muted)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  YpmSlider(
                    value: sel.scale,
                    min: 50,
                    max: 96,
                    detents: const [64, 76, 86],
                    onChangeStart: controller.pushUndo,
                    onChanged: (v) => controller.updateSelected(scale: v),
                  ),
                ],
              ),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 10, child: preview),
                  const SizedBox(width: 18),
                  Expanded(flex: 12, child: controls),
                ],
              );
            }
            return Column(children: [preview, const SizedBox(height: 16), controls]);
          },
        ),
      ],
    );
  }
}
