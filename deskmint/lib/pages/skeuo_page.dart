import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import '../widgets/icon_badge.dart';
import '../widgets/prism_card.dart';
import '../widgets/shortcut_grid.dart';
import '../widgets/tap.dart';

/// 用 Windows 提取的图标预览不同的软投影样式。
class SkeuoPage extends StatelessWidget {
  final AppController controller;
  const SkeuoPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final all = controller.shortcuts;
    final previewCount = all.where((item) => item.previewPng != null).length;
    final items = all.where((s) {
      if (controller.skeuoFilter == '可预览') return s.previewPng != null;
      if (controller.skeuoFilter == '无原图') return s.previewPng == null;
      return true;
    }).toList();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          sliver: SliverList.list(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '拟物',
                          style: theme.text(
                            size: 26,
                            weight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$previewCount / ${all.length} 可预览',
                          style: theme.text(
                            size: 13.5,
                            weight: FontWeight.w600,
                            color: theme.faint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Tap(
                    radius: 99,
                    normalBg: controller.skeuoModeActive
                        ? theme.raised
                        : theme.accentColor,
                    hoverBg: controller.skeuoModeActive
                        ? theme.hover
                        : theme.accentColor.withValues(alpha: 0.88),
                    borderColor: controller.skeuoModeActive
                        ? theme.accentColor
                        : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    onTap: controller.toggleSkeuoMode,
                    child: Text(
                      controller.skeuoModeActive ? '关闭拟物预览' : '开启拟物预览',
                      style: theme.text(
                        size: 12.5,
                        weight: FontWeight.w700,
                        color: controller.skeuoModeActive
                            ? theme.accentColor
                            : theme.accentInk,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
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
                        for (final f in const ['全部', '可预览', '无原图'])
                          Tap(
                            radius: 99,
                            normalBg: controller.skeuoFilter == f
                                ? theme.accentColor
                                : theme.ground,
                            hoverBg: theme.hover,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            onTap: () => controller.setSkeuoFilter(f),
                            child: Text(
                              f,
                              style: theme.text(
                                size: 12,
                                weight: controller.skeuoFilter == f
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: controller.skeuoFilter == f
                                    ? theme.accentInk
                                    : theme.muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '软投影 ${controller.skeuoShadowStrength.round()}%',
                          style: theme.text(size: 12, color: theme.muted),
                        ),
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
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          sliver: ShortcutGrid(
            count: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _SkeuoCard(
                key: ValueKey(item.id),
                item: item,
                variantIndex: controller.skeuoVariant(item),
                shadow: controller.skeuoModeActive
                    ? controller.skeuoShadowStrength.clamp(0.0, 45.0) / 45
                    : 0,
                onTap: item.previewPng != null && controller.skeuoModeActive
                    ? () => controller.cycleSkeuoVariant(item)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SkeuoCard extends StatelessWidget {
  final ShortcutItem item;
  final double shadow;
  final int variantIndex;
  final VoidCallback? onTap;

  const _SkeuoCard({
    super.key,
    required this.item,
    required this.shadow,
    required this.variantIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final png = item.previewPng;
    final icon = png == null
        ? null
        : Image.memory(png, width: 48, height: 48, fit: BoxFit.contain);
    return PrismRimCard(
      radius: 18,
      selected: icon != null && shadow > 0,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          if (icon == null)
            IconBadge(item: item, size: 48)
          else
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (shadow > 0)
                  Transform.translate(
                    offset: Offset(0, 2 + variantIndex * 2),
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(
                        sigmaX: 2 + shadow * (3 + variantIndex),
                        sigmaY: 2 + shadow * (3 + variantIndex),
                      ),
                      child: ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          const Color(0xFF000000)
                              .withValues(alpha: 0.7 * shadow),
                          BlendMode.srcIn,
                        ),
                        child: icon,
                      ),
                    ),
                  ),
                icon,
              ],
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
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
                  icon == null
                      ? '无原始图标'
                      : shadow > 0
                      ? '投影变体 ${variantIndex + 1} / 3'
                      : '原始图标',
                  style: theme.text(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: icon != null && shadow > 0
                        ? theme.accentColor
                        : theme.faint,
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
