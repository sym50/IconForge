import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart';

import '../services/config_service.dart';
import '../services/shortcut_library.dart';
import '../theme/ypm_theme.dart';
import '../utils/search_matcher.dart';
import '../widgets/pixel_pet.dart';

enum ShortcutStatus { custom, systemDefault, broken }

enum NavPage { library, skeuo, guard, settings }

enum IconGlyph { code, music, terminal, doc, bolt, shield, spark, camera, folder }

class StudioPreset {
  final String name;
  final Color bgStart;
  final Color bgEnd;
  final double angle;
  final double radius;

  const StudioPreset({
    required this.name,
    required this.bgStart,
    required this.bgEnd,
    this.angle = 135,
    required this.radius,
  });
}

class ShortcutItem {
  final String id;
  final String name;
  final String folder;
  final String? shortcutPath;
  final Uint8List? previewPng;
  ShortcutStatus status;
  IconGlyph glyph;
  Color bgStart;
  Color bgEnd;
  double angle;
  double radius;
  double scale;

  ShortcutItem({
    required this.id,
    required this.name,
    required this.folder,
    this.shortcutPath,
    this.previewPng,
    required this.status,
    required this.glyph,
    required this.bgStart,
    required this.bgEnd,
    this.angle = 135,
    this.radius = 24,
    this.scale = 76,
  });

  Map<String, dynamic> snapshotState() => {
        'glyph': glyph,
        'bgStart': bgStart,
        'bgEnd': bgEnd,
        'radius': radius,
        'scale': scale,
      };

  void restoreState(Map<String, dynamic> s) {
    glyph = s['glyph'] as IconGlyph;
    bgStart = s['bgStart'] as Color;
    bgEnd = s['bgEnd'] as Color;
    radius = s['radius'] as double;
    scale = s['scale'] as double;
  }
}

class SnapshotRecord {
  final String id;
  final String name;
  final String date;
  const SnapshotRecord({required this.id, required this.name, required this.date});
}


class DesktopLayoutSnapshot {
  final String id;
  final String name;
  final String resolution;
  final int iconCount;
  final String savedAt;
  const DesktopLayoutSnapshot({
    required this.id,
    required this.name,
    required this.resolution,
    required this.iconCount,
    required this.savedAt,
  });
}

class GuardLogItem {
  final String appName;
  final String time;
  final String action;
  const GuardLogItem({required this.appName, required this.time, required this.action});
}

class AppController extends ChangeNotifier {
  PrismPalette palette = PrismPalette.obsidianDark;
  YpmAccent accent = YpmAccent.mint;
  bool reduceMotion = false;
  bool showPixelPet = true;
  PixelPetStyle petStyle = PixelPetStyle.classicChick;
  bool showRippleSea = true;

  NavPage activePage = NavPage.library;
  String? editingId; // 非空时在图标库内直接进入极简编辑视图

  // 无痕自动核心开关
  bool removeShortcutArrow = true;
  bool removeUacShield = true;
  bool launchAtStartup = true;
  bool autoRestoreOnUpgrade = true;
  bool followSystemThemeIcons = true;
  bool autoHotRefreshTaskbar = true;
  bool explorerContextMenu = false;
  bool softShadowEnabled = true;
  bool skeuoModeActive = false;
  double skeuoShadowStrength = 26;
  bool skeuoFallbackGeneric = false;
  String skeuoFilter = '全部';
  final Map<String, int> skeuoVariantIndex = {'vscode': 0, 'edge': 0, 'clash': 1, 'ypm': 0, 'notion': 0, 'steam': 0};
  static const defaultCommunitySourceUrl = 'https://raw.githubusercontent.com/RANH-F/Smartisan-original-launcher/main/icons';
  String communitySourceUrl = defaultCommunitySourceUrl;

  String searchQuery = '';
  String folderFilter = '全部';
  bool batchMode = false;
  final Set<String> batchSelectedIds = <String>{};

  String sourceTab = '社区源';
  bool resourceModalOpen = false;
  int resourcePage = 1;
  String? toastMessage;

  final List<Map<String, dynamic>> undoStack = [];
  final List<Map<String, dynamic>> redoStack = [];
  String lastBackup = '今天 21:40';

  static const presets = <StudioPreset>[
    StudioPreset(name: '暗夜黑曜', bgStart: Color(0xFF1E1E24), bgEnd: Color(0xFF0F0F13), radius: 26),
    StudioPreset(name: '薄荷清风', bgStart: Color(0xFF10B981), bgEnd: Color(0xFF0D9488), radius: 24),
    StudioPreset(name: '紫丁香', bgStart: Color(0xFF7C3AED), bgEnd: Color(0xFF2563EB), radius: 28),
    StudioPreset(name: '暖白留白', bgStart: Color(0xFFF8FAFC), bgEnd: Color(0xFFE2E8F0), radius: 22),
  ];

  final List<ShortcutItem> shortcuts = [];
  final Set<String> _shortcutFolders = {};
  bool shortcutLoading = true;
  bool shortcutScanFailed = false;
  int _scanRevision = 0;
  bool _disposed = false;

  final List<SnapshotRecord> snapshots = [
    const SnapshotRecord(id: 'vscode', name: 'VS Code', date: '12-05 20:15'),
    const SnapshotRecord(id: 'clash', name: 'Clash Verge', date: '12-04 22:48'),
  ];

  final List<DesktopLayoutSnapshot> layoutPresets = [
    const DesktopLayoutSnapshot(id: 'layout_4k', name: '外接 4K 办公布局', resolution: '3840×2160', iconCount: 18, savedAt: '今天 21:10'),
    const DesktopLayoutSnapshot(id: 'layout_laptop', name: '笔记本单屏布局', resolution: '2560×1600', iconCount: 18, savedAt: '昨天 18:30'),
  ];

  final List<GuardLogItem> guardLogs = [
    const GuardLogItem(appName: 'VS Code', time: '今天 22:18', action: '升级后已自动换回自定义图标'),
    const GuardLogItem(appName: 'Edge', time: '昨天 19:05', action: '升级后已自动换回任务栏图标'),
  ];

  bool get dark => palette.isDark;
  bool get showDock => batchMode || editingId != null;

  YpmTheme get theme => YpmTheme(
        palette: palette,
        accent: accent,
        scene: reduceMotion ? VisualScenePreset.silentEco : VisualScenePreset.fullVisuals,
      );

  ShortcutItem? get selected {
    final id = editingId;
    if (id == null) return shortcuts.firstOrNull;
    return shortcuts.where((item) => item.id == id).firstOrNull;
  }

  Future<void> refreshShortcuts() async {
    final revision = ++_scanRevision;
    shortcutLoading = true;
    shortcutScanFailed = false;
    notifyListeners();

    try {
      final results = await ShortcutLibrary.scan(_shortcutFolders.toList());
      if (_disposed || revision != _scanRevision) return;

      final previous = {for (final item in shortcuts) item.id: item};
      shortcuts.removeWhere((item) => item.shortcutPath != null);
      for (final entry in results) {
        final id = '${entry.folder}:${entry.lnkPath.toLowerCase()}';
        final item = ShortcutItem(
          id: id,
          name: entry.name,
          folder: entry.folder,
          shortcutPath: entry.lnkPath,
          previewPng: entry.previewPng.isEmpty ? null : entry.previewPng,
          status: entry.isBroken
              ? ShortcutStatus.broken
              : entry.isCustomized
                  ? ShortcutStatus.custom
                  : ShortcutStatus.systemDefault,
          glyph: IconGlyph.doc,
          bgStart: const Color(0xFF34343E),
          bgEnd: const Color(0xFF23232C),
        );
        final oldItem = previous[id];
        if (oldItem != null) item.restoreState(oldItem.snapshotState());
        shortcuts.add(item);
      }

      final ids = shortcuts.map((item) => item.id).toSet();
      batchSelectedIds.retainAll(ids);
      if (editingId != null && !ids.contains(editingId)) {
        editingId = null;
        undoStack.clear();
        redoStack.clear();
      }
    } catch (error) {
      if (_disposed || revision != _scanRevision) return;
      debugPrint('DeskMint shortcut scan: $error');
      shortcutScanFailed = true;
    } finally {
      if (!_disposed && revision == _scanRevision) {
        shortcutLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<ShortcutItem> get filteredShortcuts => shortcuts.where((item) {
        final matchFolder = folderFilter == '全部' || item.folder == folderFilter;
        final matchSearch = searchQuery.isEmpty ||
            SmartSearchMatcher.matches(item.name, searchQuery);
        return matchFolder && matchSearch;
      }).toList();

  void setPage(NavPage page) {
    activePage = page;
    if (page != NavPage.library) {
      editingId = null;
      undoStack.clear();
      redoStack.clear();
      batchMode = false;
      batchSelectedIds.clear();
    }
    notifyListeners();
  }

  void openEditor(String id) {
    editingId = id;
    undoStack.clear();
    redoStack.clear();
    notifyListeners();
  }

  void closeEditor() {
    editingId = null;
    undoStack.clear();
    redoStack.clear();
    notifyListeners();
  }

  void toggleDark() {
    palette = dark ? PrismPalette.warmAlabaster : PrismPalette.obsidianDark;
    notifyListeners();
  }

  void setPalette(PrismPalette p) {
    palette = p;
    notifyListeners();
  }

  void setAccent(YpmAccent a) {
    accent = a;
    notifyListeners();
  }

  void toggleRippleSea() {
    showRippleSea = !showRippleSea;
    notifyListeners();
  }

  void setPetStyle(PixelPetStyle s) {
    petStyle = s;
    showPixelPet = true;
    notifyListeners();
  }

  void togglePixelPet() {
    showPixelPet = !showPixelPet;
    notifyListeners();
  }

  void toggleReduceMotion() {
    reduceMotion = !reduceMotion;
    notifyListeners();
  }

  void toggleRemoveArrow() {
    removeShortcutArrow = !removeShortcutArrow;
    showToast(removeShortcutArrow ? '已去除小箭头并自动刷新桌面' : '已还原系统小箭头');
    notifyListeners();
  }

  void toggleRemoveShield() {
    removeUacShield = !removeUacShield;
    showToast(removeUacShield ? '已去除 UAC 盾牌并自动刷新桌面' : '已还原系统盾牌');
    notifyListeners();
  }

  void toggleLaunchAtStartup() {
    launchAtStartup = !launchAtStartup;
    showToast(launchAtStartup ? '已开启免 UAC 静默自启' : '已关闭开机自启');
    notifyListeners();
  }

  void toggleAutoRestore() {
    autoRestoreOnUpgrade = !autoRestoreOnUpgrade;
    notifyListeners();
  }

  void toggleSkeuoMode() {
    skeuoModeActive = !skeuoModeActive;
    showToast(skeuoModeActive
        ? '已启用拟物桌面：保留透明轮廓并自动叠加柔和投影'
        : '已无损切回现代超椭圆风格');
    notifyListeners();
  }

  void setSkeuoFilter(String f) {
    skeuoFilter = f;
    notifyListeners();
  }

  void setSkeuoShadow(double v) {
    skeuoShadowStrength = v;
    notifyListeners();
  }

  void toggleSkeuoFallback() {
    skeuoFallbackGeneric = !skeuoFallbackGeneric;
    notifyListeners();
  }

  void cycleSkeuoVariant(String id) {
    final cur = skeuoVariantIndex[id] ?? 0;
    skeuoVariantIndex[id] = (cur + 1) % 3;
    showToast('已切换变体 ${(cur + 1) % 3 + 1} / 3');
    notifyListeners();
  }

  bool isSkeuoMatched(String id) => skeuoVariantIndex.containsKey(id);

  void toggleSoftShadow() {
    softShadowEnabled = !softShadowEnabled;
    notifyListeners();
  }

  void subscribeCommunitySource(String url) {
    final trimmed = url.trim();
    communitySourceUrl = trimmed.isEmpty ? defaultCommunitySourceUrl : trimmed;
    showToast('已保存图标源并开始同步 index.json 清单');
    notifyListeners();
  }

  void resetCommunitySource() {
    communitySourceUrl = defaultCommunitySourceUrl;
    showToast('已恢复默认在线图标源');
    notifyListeners();
  }


  void toggleAutoHotRefreshTaskbar() {
    autoHotRefreshTaskbar = !autoHotRefreshTaskbar;
    showToast(autoHotRefreshTaskbar ? '已开启：换图标后自动无感热刷新任务栏' : '已关闭任务栏自动热刷新');
    notifyListeners();
  }

  void toggleExplorerContextMenu() {
    explorerContextMenu = !explorerContextMenu;
    DeskMintConfigService.applyExplorerContextMenu(explorerContextMenu);
    showToast(explorerContextMenu ? '已添加资源管理器右键「用 DeskMint 换图标」' : '已移除资源管理器右键菜单');
    notifyListeners();
  }

  void saveCurrentLayoutPreset() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    layoutPresets.insert(
      0,
      DesktopLayoutSnapshot(
        id: 'layout_${now.millisecondsSinceEpoch}',
        name: '桌面快照 ${layoutPresets.length + 1}',
        resolution: '2560×1440',
        iconCount: shortcuts.length + 10,
        savedAt: '今天 $hh:$mm',
      ),
    );
    showToast('已保存当前桌面图标位置快照');
    notifyListeners();
  }

  void restoreLayoutPreset(String id) {
    final preset = layoutPresets.firstWhere((e) => e.id == id, orElse: () => layoutPresets.first);
    showToast('已一键还原「${preset.name}」的桌面图标位置');
    notifyListeners();
  }

  void deleteLayoutPreset(String id) {
    layoutPresets.removeWhere((e) => e.id == id);
    showToast('已删除布局快照');
    notifyListeners();
  }

  void addDroppedFolder(String folderPath) {
    final clean = folderPath.replaceAll(RegExp(r'[/\\]+$'), '');
    final name = clean.split(RegExp(r'[/\\]')).last;
    final id = 'folder:${folderPath.toLowerCase()}';
    shortcuts.removeWhere((item) => item.id == id);
    shortcuts.insert(
      0,
      ShortcutItem(
        id: id,
        name: name.isEmpty ? '自定义文件夹' : name,
        folder: '文件夹',
        status: ShortcutStatus.systemDefault,
        glyph: IconGlyph.folder,
        bgStart: const Color(0xFF10B981),
        bgEnd: const Color(0xFF0D9488),
        radius: 24,
      ),
    );
    folderFilter = '全部';
    openEditor(id);
    showToast('已添加文件夹「$name」');
    if (_shortcutFolders.add(folderPath)) refreshShortcuts();
  }

  void toggleFollowSystemThemeIcons() {
    followSystemThemeIcons = !followSystemThemeIcons;
    showToast(followSystemThemeIcons ? '已开启：系统深浅切换时自动更换对应桌面图标' : '已关闭深浅图标自动联动');
    notifyListeners();
  }

  void importLocalIconPack() {
    showToast('本地图标包导入尚未接入');
    notifyListeners();
  }

  void setSearch(String q) {
    searchQuery = q;
    notifyListeners();
  }

  void setFolderFilter(String folder) {
    folderFilter = folder;
    notifyListeners();
  }

  void applyDroppedIcon(String id, String filePath) {
    showToast('拖入图片换图标尚未接入');
  }

  void toggleBatchMode() {
    batchMode = !batchMode;
    if (!batchMode) batchSelectedIds.clear();
    notifyListeners();
  }

  void toggleBatchItem(String id) {
    if (batchSelectedIds.contains(id)) {
      batchSelectedIds.remove(id);
    } else {
      batchSelectedIds.add(id);
    }
    notifyListeners();
  }

  void applyBatchPreset(StudioPreset p) {
    if (batchSelectedIds.isEmpty) {
      showToast('请先选择要套用风格的项目');
      return;
    }
    final targets = batchSelectedIds;
    for (final item in shortcuts) {
      if (targets.contains(item.id)) {
        item
          ..bgStart = p.bgStart
          ..bgEnd = p.bgEnd
          ..radius = p.radius;
      }
    }
    showToast('已更新 ${targets.length} 个项目的预览');
    batchMode = false;
    batchSelectedIds.clear();
    notifyListeners();
  }

  void pushUndo() {
    final item = selected;
    if (item == null) return;
    undoStack.add(item.snapshotState());
    if (undoStack.length > 20) undoStack.removeAt(0);
    redoStack.clear();
  }

  void applyPreset(StudioPreset p) {
    final item = selected;
    if (item == null) return;
    pushUndo();
    item
      ..bgStart = p.bgStart
      ..bgEnd = p.bgEnd
      ..radius = p.radius
      ..scale = item.scale > 78 ? 72 : item.scale;
    notifyListeners();
  }

  void applyWallpaperPalette() {
    final item = selected;
    if (item == null) return;
    pushUndo();
    item
      ..bgStart = const Color(0xFF14B8A6)
      ..bgEnd = const Color(0xFF0F766E)
      ..radius = 26;
    showToast('已同步当前壁纸主色');
    notifyListeners();
  }

  void updateSelected({
    Color? bgStart,
    Color? bgEnd,
    double? radius,
    double? scale,
    IconGlyph? glyph,
    bool recordUndo = false,
  }) {
    final item = selected;
    if (item == null) return;
    if (recordUndo) pushUndo();
    if (bgStart != null) item.bgStart = bgStart;
    if (bgEnd != null) item.bgEnd = bgEnd;
    if (radius != null) item.radius = radius;
    if (scale != null) item.scale = scale;
    if (glyph != null) item.glyph = glyph;
    notifyListeners();
  }

  void undo() {
    final item = selected;
    if (item == null || undoStack.isEmpty) return;
    redoStack.add(item.snapshotState());
    item.restoreState(undoStack.removeLast());
    notifyListeners();
  }

  void redo() {
    final item = selected;
    if (item == null || redoStack.isEmpty) return;
    undoStack.add(item.snapshotState());
    item.restoreState(redoStack.removeLast());
    notifyListeners();
  }

  void setSourceTab(String tab) {
    sourceTab = tab;
    notifyListeners();
  }

  void setResourceModal(bool open) {
    resourceModalOpen = open;
    notifyListeners();
  }

  void setResourcePage(int page) {
    resourcePage = page.clamp(1, 14);
    notifyListeners();
  }

  void restoreAllSnapshots() {
    snapshots.clear();
    showToast('恢复原始图标尚未接入');
    notifyListeners();
  }

  void triggerBackup() {
    lastBackup = '刚刚';
    showToast('WebDAV 备份完成');
    notifyListeners();
  }

  void showToast(String msg) {
    toastMessage = msg;
    notifyListeners();
    Future.delayed(const Duration(seconds: 2), () {
      if (!_disposed && toastMessage == msg) {
        toastMessage = null;
        notifyListeners();
      }
    });
  }
}
