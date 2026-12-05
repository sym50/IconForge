import 'package:flutter/widgets.dart';
import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import '../widgets/icon_badge.dart';
import '../widgets/prism_card.dart';
import '../widgets/tap.dart';

/// 专属「拟物模式」页：自动匹配预填锤子图标源，强制免底板透明轮廓 + 柔和物理投影，支持一键来回切换
class SkeuoPage extends StatelessWidget {
  final AppController controller;
  const SkeuoPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final all = controller.shortcuts;
    final matchedCount = all.where((s) => controller.isSkeuoMatched(s.id)).length;
    final items = all.where((s) {
      if (controller.skeuoFilter == '已匹配') return controller.isSkeuoMatched(s.id);
      if (controller.skeuoFilter == '未匹配') return !controller.isSkeuoMatched(s.id);
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('拟物', style: theme.text(size: 26, weight: FontWeight.w800, letterSpacing: -0.5)),
                  const SizedBox(width: 10),
                  Text('$matchedCount / ${all.length}', style: theme.text(size: 13.5, weight: FontWeight.w600, color: theme.faint)),
                ],
              ),
            ),
            Tap(
              radius: 99,
              normalBg: controller.skeuoModeActive ? theme.raised : theme.accentColor,
              hoverBg: controller.skeuoModeActive ? theme.hover : theme.accentColor.withValues(alpha: 0.88),
              borderColor: controller.skeuoModeActive ? theme.accentColor : null,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              onTap: controller.toggleSkeuoMode,
              child: Text(
                controller.skeuoModeActive ? '拟物已启用 · 切回超椭圆' : '一键启用拟物桌面',
                style: theme.text(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: controller.skeuoModeActive ? theme.accentColor : theme.accentInk,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 极简筛选 + 投影强度与未匹配兜底一行收口
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: ShapeDecoration(
            color: theme.glassSurface(),
            shape: theme.squircle(18, borderColor: theme.line),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  for (final f in const ['全部', '已匹配', '未匹配'])
                    Tap(
                      radius: 99,
                      normalBg: controller.skeuoFilter == f ? theme.accentColor : theme.ground,
                      hoverBg: theme.hover,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      onTap: () => controller.setSkeuoFilter(f),
                      child: Text(
                        f,
                        style: theme.text(
                          size: 12,
                          weight: controller.skeuoFilter == f ? FontWeight.w700 : FontWeight.w500,
                          color: controller.skeuoFilter == f ? theme.accentInk : theme.muted,
                        ),
                      ),
                    ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('软投影 ${controller.skeuoShadowStrength.round()}%', style: theme.text(size: 12, color: theme.muted)),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: YpmSlider(
                      value: controller.skeuoShadowStrength,
                      min: 0,
                      max: 45,
                      detents: const [0, 24, 36],
                      onChanged: controller.setSkeuoShadow,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    onTap: controller.toggleSkeuoFallback,
                    child: Text(
                      controller.skeuoFallbackGeneric ? '未匹配：通用拟物' : '未匹配：原图加投影',
                      style: theme.text(size: 11.5, color: theme.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        LayoutBuilder(
          builder: (context, constraints) {
            final cols = (constraints.maxWidth / 210).floor().clamp(1, 4);
            final cardW = (constraints.maxWidth - (cols - 1) * 12) / cols;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final item in items)
                  SizedBox(
                    width: cardW,
                    child: _SkeuoCard(
                      item: item,
                      matched: controller.isSkeuoMatched(item.id),
                      variantIndex: (controller.skeuoVariantIndex[item.id] ?? 0) + 1,
                      onTap: () => controller.isSkeuoMatched(item.id)
                          ? controller.cycleSkeuoVariant(item.id)
                          : controller.showToast('已打开社区源为「${item.name}」搜图'),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SkeuoCard extends StatelessWidget {
  final ShortcutItem item;
  final bool matched;
  final int variantIndex;
  final VoidCallback onTap;

  const _SkeuoCard({
    required this.item,
    required this.matched,
    required this.variantIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    return PrismRimCard(
      radius: 18,
      selected: matched,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          IconBadge(item: item, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.text(size: 13.5, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  matched ? '变体 $variantIndex / 3' : '自动投影兜底',
                  style: theme.text(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: matched ? theme.accentColor : theme.faint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
