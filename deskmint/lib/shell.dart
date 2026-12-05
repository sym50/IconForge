import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'models/shortcut_item.dart';
import 'motion/prism_motion.dart';
import 'pages/guard_page.dart';
import 'pages/library_page.dart';
import 'pages/skeuo_page.dart';
import 'pages/other_pages.dart';
import 'pages/resource_modal.dart';
import 'pages/studio_page.dart';
import 'theme/ypm_theme.dart';
import 'widgets/floating_dock.dart';
import 'widgets/nav_icons.dart';
import 'widgets/pixel_pet.dart';
import 'widgets/ripple_backdrop.dart';
import 'widgets/tap.dart';
import 'widgets/titlebar.dart';

class DeskMintShell extends StatelessWidget {
  final AppController controller;

  const DeskMintShell({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final ambientColor = controller.selected?.bgStart ?? theme.accentColor;
    final pageKey = ValueKey('${controller.activePage.name}-${controller.editingId ?? ''}');

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (controller.resourceModalOpen) {
            controller.setResourceModal(false);
          } else if (controller.editingId != null) {
            controller.closeEditor();
          } else if (controller.batchMode) {
            controller.toggleBatchMode();
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): controller.undo,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): controller.redo,
        const SingleActivator(LogicalKeyboardKey.keyD, control: true): controller.toggleDark,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () => controller.setPage(NavPage.library),
      },
      child: Focus(
        autofocus: true,
        child: Container(
      color: theme.ground,
      child: Stack(
        children: [
          if (theme.enableHorizonAurora)
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 520),
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.55, -0.65),
                      radius: 1.15,
                      colors: [
                        ambientColor.withValues(alpha: theme.dark ? 0.20 : 0.11),
                        theme.ground.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          Column(
            children: [
              const YpmTitleBar(),
              Expanded(
                child: Row(
                  children: [
                    _NavigationRail(controller: controller),
                    Expanded(
                      child: InteractiveRippleBackdrop(
                        enabled: controller.showRippleSea && !controller.reduceMotion,
                        child: Stack(
                          children: [
                          Positioned.fill(
                            child: RepaintBoundary(
                              child: _ArrivingPageSwitcher(
                                switchKey: pageKey,
                                reduceMotion: controller.reduceMotion,
                                child: switch (controller.activePage) {
                                  NavPage.library => controller.editingId != null
                                      ? StudioPage(controller: controller)
                                      : LibraryPage(controller: controller),
                                  NavPage.skeuo => SkeuoPage(controller: controller),
                                  NavPage.guard => GuardPage(controller: controller),
                                  NavPage.settings => SettingsPage(controller: controller),
                                },
                              ),
                            ),
                          ),
                          if (controller.showDock)
                            Positioned(
                              left: 20,
                              right: 20,
                              bottom: 16,
                              child: FloatingDock(controller: controller),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (controller.showPixelPet && !controller.showDock)
            PixelPetCompanion(style: controller.petStyle, reactionText: controller.toastMessage),

          if (controller.resourceModalOpen) ResourceModal(controller: controller),

          if (controller.toastMessage != null)
            Positioned(
              top: 48,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
                decoration: BoxDecoration(
                  color: theme.ink,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  controller.toastMessage!,
                  style: theme.text(size: 12.5, weight: FontWeight.w600, color: theme.ground),
                ),
              ),
            ),
        ],
      ),
    ),
      ),
    );
  }
}

/// 使用 ArrivingSimulation 驱动的零尾震弹性切页容器（不锁连点、按整像素平移）
class _ArrivingPageSwitcher extends StatefulWidget {
  final Key switchKey;
  final bool reduceMotion;
  final Widget child;

  const _ArrivingPageSwitcher({
    required this.switchKey,
    required this.reduceMotion,
    required this.child,
  });

  @override
  State<_ArrivingPageSwitcher> createState() => _ArrivingPageSwitcherState();
}

class _ArrivingPageSwitcherState extends State<_ArrivingPageSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void didUpdateWidget(covariant _ArrivingPageSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.switchKey != widget.switchKey) {
      if (widget.reduceMotion) {
        _ctrl.value = 1.0;
      } else {
        // 首帧超前起动（0.08 起步），配合 ArrivingSimulation 到界即停
        _ctrl.animateWith(ArrivingSimulation(PrismSprings.fluid, 0.08, 1.0, 2.2));
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      child: widget.child,
      builder: (context, child) {
        final v = _ctrl.value.clamp(0.0, 1.0);
        final dy = ((1.0 - v) * 14.0).roundToDouble();
        final scale = 0.985 + 0.015 * v;
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }
}

class _NavigationRail extends StatelessWidget {
  final AppController controller;
  const _NavigationRail({required this.controller});

  static const _items = <(NavPage, RailIconKind, String)>[
    (NavPage.library, RailIconKind.library, '图标库'),
    (NavPage.skeuo, RailIconKind.skeuo, '拟物'),
    (NavPage.guard, RailIconKind.guard, '守护'),
    (NavPage.settings, RailIconKind.settings, '设置'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    return Container(
      width: 68,
      decoration: BoxDecoration(
        color: theme.sidebarBg.withValues(alpha: 0.92),
        border: Border(right: BorderSide(color: theme.line, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Image.asset(
              'assets/deskmint_icon.png',
              width: 40,
              height: 40,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                color: theme.accentColor,
                child: Text('DM', style: theme.text(size: 13, weight: FontWeight.w800, color: theme.accentInk)),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Column(
              children: [
                for (final (page, iconKind, tooltip) in _items) ...[
                  _RailButton(
                    iconKind: iconKind,
                    tooltip: tooltip,
                    active: controller.activePage == page,
                    onTap: () => controller.setPage(page),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          _RailButton(
            iconKind: controller.dark ? RailIconKind.moon : RailIconKind.sun,
            tooltip: controller.dark ? '浅色' : '深色',
            active: false,
            onTap: controller.toggleDark,
          ),
        ],
      ),
    );
  }
}

class _RailButton extends StatefulWidget {
  final RailIconKind iconKind;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const _RailButton({
    required this.iconKind,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  @override
  State<_RailButton> createState() => _RailButtonState();
}

class _RailButtonState extends State<_RailButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (widget.active)
            Positioned(
              left: -13,
              child: Container(
                width: 3,
                height: 20,
                decoration: BoxDecoration(
                  color: theme.accentColor,
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(3)),
                ),
              ),
            ),
          Tap(
            radius: 14,
            normalBg: widget.active ? theme.accentSoft : const Color(0x00000000),
            hoverBg: widget.active ? theme.accentSoft : theme.hover,
            onTap: widget.onTap,
            child: SizedBox(
              width: 42,
              height: 42,
              child: Center(
                child: AnimatedRailIcon(
                  kind: widget.iconKind,
                  filled: widget.active,
                  color: widget.active ? theme.accentColor : (_hovered ? theme.ink : theme.muted),
                  size: 20,
                ),
              ),
            ),
          ),
          if (_hovered)
            Positioned(
              left: 54,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: ShapeDecoration(color: theme.ink, shape: theme.squircle(8)),
                  child: Text(widget.tooltip, style: theme.text(size: 11.5, weight: FontWeight.w600, color: theme.ground)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
