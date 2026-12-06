import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart';

import '../services/config_service.dart';
import '../services/shortcut_library.dart';
import '../theme/ypm_theme.dart';
import '../utils/search_matcher.dart';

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
  Uint8List? artworkBytes;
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
        'artworkBytes': artworkBytes,
        'bgStart': bgStart,
        'bgEnd': bgEnd,
        'radius': radius,
        'scale': scale,
      };

  void restoreState(Map<String, dynamic> s) {
    glyph = s['glyph'] as IconGlyph;
    artworkBytes = s['artworkBytes'] as Uint8List?;
    bgStart = s['bgStart'] as Color;
    bgEnd = s['bgEnd'] as Color;
    radius = s['radius'] as double;
    scale = s['scale'] as double;
  }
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

class AppController extends ChangeNotifier {
  PrismPalette palette = PrismPalette.obsidianDark;
  YpmAccent accent = YpmAccent.mint;
  bool reduceMotion = false;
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
  String skeuoFilter = '全部';
  final Map<String, int> _skeuoVariants = {};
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

  static const presets = <StudioPreset>[
    StudioPreset(name: '暗夜黑曜', bgStart: Color(0xFF1E1E24), bgEnd: Color(0xFF0F0F13), radius: 26),
    StudioPreset(name: '薄荷清风', bgStart: Color(0xFF10B981), bgEnd: Color(0xFF0D9488), radius: 24),
    StudioPreset(name: '紫丁香', bgStart: Color(0xFF7C3AED), bgEnd: Color(0xFF2563EB), radius: 28),
    StudioPreset(name: '暖白留白', bgStart: Color(0xFFF8FAFC), bgEnd: Color(0xFFE2E8F0), radius: 22),
  ];

  final List<ShortcutItem> shortcuts = [];
  final Map<String, String> _shortcutFolders = {};
  List<String> get shortcutFolders => List.unmodifiable(_shortcutFolders.values);
  bool explorerContextMenuBusy = false;
  bool shortcutLoading = true;
  bool shortcutScanFailed = false;
  int _scanRevision = 0;
  bool _disposed = false;

  final List<DesktopLayoutSnapshot> layoutPresets = [];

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
      final results = await ShortcutLibrary.scan(shortcutFolders);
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
      _skeuoVariants.removeWhere((id, _) => !ids.contains(id));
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

  void toggleReduceMotion() {
    reduceMotion = !reduceMotion;
    notifyListeners();
  }

  void toggleSkeuoMode() {
    skeuoModeActive = !skeuoModeActive;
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

  int skeuoVariant(ShortcutItem item) => _skeuoVariants[item.id] ?? 0;

  void cycleSkeuoVariant(ShortcutItem item) {
    if (item.previewPng == null || !skeuoModeActive) return;
    _skeuoVariants[item.id] = (skeuoVariant(item) + 1) % 3;
    notifyListeners();
  }

  void toggleSoftShadow() {
    softShadowEnabled = !softShadowEnabled;
    notifyListeners();
  }

  void subscribeCommunitySource(String url) {
    final trimmed = url.trim();
    communitySourceUrl = trimmed.isEmpty ? defaultCommunitySourceUrl : trimmed;
    showToast('已保存图标源地址，在线同步尚未接入');
    notifyListeners();
  }

  void resetCommunitySource() {
    communitySourceUrl = defaultCommunitySourceUrl;
    showToast('已恢复默认在线图标源');
    notifyListeners();
  }


  Future<void> toggleExplorerContextMenu() async {
    if (explorerContextMenuBusy) return;
    explorerContextMenuBusy = true;
    notifyListeners();
    final enabled = !explorerContextMenu;
    try {
      await DeskMintConfigService.applyExplorerContextMenu(enabled);
      if (_disposed) return;
      explorerContextMenu = enabled;
      showToast(enabled ? '已添加资源管理器右键菜单' : '已移除资源管理器右键菜单');
    } catch (error) {
      if (_disposed) return;
      debugPrint('DeskMint context menu: $error');
      showToast('右键菜单更新失败，请重试');
    } finally {
      explorerContextMenuBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  void restoreShortcutFolders(Iterable<String> paths) {
    for (final path in paths) {
      _registerShortcutFolder(path);
    }
  }

  String? _registerShortcutFolder(String path) {
    final folder = Directory(path);
    if (!folder.isAbsolute) return null;
    final normalized = folder.uri.normalizePath();
    final key = normalized.toFilePath()
        .replaceAll(String.fromCharCode(92), '/')
        .replaceFirst(RegExp(r'/+$'), '')
        .toLowerCase();
    final id = 'folder:$key';
    if (_shortcutFolders.containsKey(id)) return id;
    _shortcutFolders[id] = folder.path;
    final name = normalized.pathSegments.where((part) => part.isNotEmpty).lastOrNull ?? folder.path;
    shortcuts.insert(
      0,
      ShortcutItem(
        id: id,
        name: name.isEmpty ? folder.path : name,
        folder: '文件夹',
        status: ShortcutStatus.systemDefault,
        glyph: IconGlyph.folder,
        bgStart: const Color(0xFF10B981),
        bgEnd: const Color(0xFF0D9488),
        radius: 24,
      ),
    );
    return id;
  }

  void addDroppedFolder(String folderPath) {
    final previousCount = _shortcutFolders.length;
    final id = _registerShortcutFolder(folderPath);
    if (id == null) return;
    final added = _shortcutFolders.length != previousCount;
    if (added) DeskMintConfigService.saveNow(this);
    folderFilter = '全部';
    openEditor(id);
    if (added && _scanRevision > 0) refreshShortcuts();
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
    showToast('已预览薄荷配色');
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

  void previewItunesArtwork(String shortcutId, Uint8List bytes) {
    final item = selected;
    if (editingId != shortcutId || item == null || bytes.isEmpty) return;
    pushUndo();
    item.artworkBytes = bytes;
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
