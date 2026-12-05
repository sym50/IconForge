import 'package:flutter/widgets.dart';

enum YpmAccent {
  lilac('Lilac 紫丁香'),
  sky('Sky 天蓝'),
  mint('Mint 薄荷'),
  sun('Sun 暖阳'),
  rose('Rose 玫瑰'),
  flame('Flame 火焰');

  final String label;
  const YpmAccent(this.label);
}

/// 吸收 Obsidian Prism 的四套旗舰亮暗色板（2 深 + 2 浅）
enum PrismPalette {
  obsidianDark('黑曜深空', true),
  warmCharcoal('暖炭微光', true),
  daylightCrystal('白昼冷晶', false),
  warmAlabaster('暖白画册', false);

  final String label;
  final bool isDark;
  const PrismPalette(this.label, this.isDark);
}

/// 三档场景性能预设（对标 Obsidian Prism: Full Visuals / Deep Focus / Silent Eco）
enum VisualScenePreset {
  fullVisuals('全效光学'),
  deepFocus('深度专注'),
  silentEco('静默节能');

  final String label;
  const VisualScenePreset(this.label);
}

class YpmTheme {
  final PrismPalette palette;
  final YpmAccent accent;
  final VisualScenePreset scene;

  const YpmTheme({
    this.palette = PrismPalette.obsidianDark,
    this.accent = YpmAccent.mint,
    this.scene = VisualScenePreset.fullVisuals,
  });

  bool get dark => palette.isDark;

  Color get sidebarBg => switch (palette) {
        PrismPalette.obsidianDark => const Color(0xFF09090B),
        PrismPalette.warmCharcoal => const Color(0xFF10100F),
        PrismPalette.daylightCrystal => const Color(0xFFE8EEF6),
        PrismPalette.warmAlabaster => const Color(0xFFEBE6DC),
      };

  Color get ground => switch (palette) {
        PrismPalette.obsidianDark => const Color(0xFF0E0E11),
        PrismPalette.warmCharcoal => const Color(0xFF141413),
        PrismPalette.daylightCrystal => const Color(0xFFF4F7FB),
        PrismPalette.warmAlabaster => const Color(0xFFF6F4EE),
      };

  Color get surface => switch (palette) {
        PrismPalette.obsidianDark => const Color(0xFF17171B),
        PrismPalette.warmCharcoal => const Color(0xFF1C1B19),
        PrismPalette.daylightCrystal => const Color(0xFFFFFFFF),
        PrismPalette.warmAlabaster => const Color(0xFFFDFBF7),
      };

  Color get raised => switch (palette) {
        PrismPalette.obsidianDark => const Color(0xFF232329),
        PrismPalette.warmCharcoal => const Color(0xFF272522),
        PrismPalette.daylightCrystal => const Color(0xFFE2E8F0),
        PrismPalette.warmAlabaster => const Color(0xFFE8E2D6),
      };

  Color get hover => switch (palette) {
        PrismPalette.obsidianDark => const Color(0xFF2E2E36),
        PrismPalette.warmCharcoal => const Color(0xFF33302C),
        PrismPalette.daylightCrystal => const Color(0xFFD5DFEC),
        PrismPalette.warmAlabaster => const Color(0xFFDDD5C7),
      };

  Color get line => dark ? const Color(0x16FFFFFF) : const Color(0x140B0B0D);
  Color get lineStrong => dark ? const Color(0x28FFFFFF) : const Color(0x260B0B0D);
  Color get ink => dark ? const Color(0xFFF7F7F8) : const Color(0xFF111114);
  Color get muted => dark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B);
  Color get faint => dark ? const Color(0xFF85858F) : const Color(0xFF71717A);
  Color get accentInk => dark ? const Color(0xFF09090B) : const Color(0xFFFFFFFF);

  bool get enablePrismRim => scene == VisualScenePreset.fullVisuals;
  bool get enableHorizonAurora => scene != VisualScenePreset.silentEco;

  Color accentOf(YpmAccent a) => switch ((a, dark)) {
        (YpmAccent.lilac, true) => const Color(0xFFD6B0FA),
        (YpmAccent.sky, true) => const Color(0xFF8EC5FF),
        (YpmAccent.mint, true) => const Color(0xFF8FE3C0),
        (YpmAccent.sun, true) => const Color(0xFFF6C453),
        (YpmAccent.rose, true) => const Color(0xFFFF9EB5),
        (YpmAccent.flame, true) => const Color(0xFFFF9A5C),
        (YpmAccent.lilac, false) => const Color(0xFF7C3AED),
        (YpmAccent.sky, false) => const Color(0xFF2563EB),
        (YpmAccent.mint, false) => const Color(0xFF059669),
        (YpmAccent.sun, false) => const Color(0xFFD97706),
        (YpmAccent.rose, false) => const Color(0xFFE11D48),
        (YpmAccent.flame, false) => const Color(0xFFEA580C),
      };

  Color get accentColor => accentOf(accent);
  Color get accentSoft => accentColor.withValues(alpha: dark ? 0.16 : 0.12);

  ShapeBorder squircle(double radius, {Color? borderColor, double borderWidth = 1}) {
    return ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 2.1),
      side: borderColor != null
          ? BorderSide(color: borderColor, width: borderWidth)
          : BorderSide.none,
    );
  }

  Color glassSurface([double? opacity]) =>
      surface.withValues(alpha: opacity ?? (dark ? 0.78 : 0.86));

  Color glassDock() =>
      (dark ? sidebarBg : surface).withValues(alpha: dark ? 0.88 : 0.92);

  static const fontFallback = <String>[
    'Google Sans',
    'MiSans',
    'PingFang SC',
    'Microsoft YaHei UI',
    'Noto Sans CJK SC',
  ];

  TextStyle text({
    double size = 13,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: 'Google Sans',
      fontFamilyFallback: fontFallback,
      fontSize: size,
      fontWeight: weight,
      color: color ?? ink,
      letterSpacing: letterSpacing,
      decoration: TextDecoration.none,
    );
  }
}

class YpmThemeScope extends InheritedWidget {
  final YpmTheme theme;

  const YpmThemeScope({
    super.key,
    required this.theme,
    required super.child,
  });

  static YpmTheme of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<YpmThemeScope>();
    assert(scope != null, 'YpmThemeScope not found in widget tree');
    return scope!.theme;
  }

  @override
  bool updateShouldNotify(YpmThemeScope oldWidget) =>
      theme.palette != oldWidget.theme.palette ||
      theme.accent != oldWidget.theme.accent ||
      theme.scene != oldWidget.theme.scene;
}
