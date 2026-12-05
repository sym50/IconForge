import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import '../widgets/pixel_pet.dart';

/// 本地配置持久化与 Windows 右键菜单注册服务
/// 配置文件路径：%LOCALAPPDATA%\DeskMint\config.json
class DeskMintConfigService {
  Timer? _saveDebounce;

  static File get configFile {
    final base = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    return File('$base${Platform.pathSeparator}DeskMint${Platform.pathSeparator}config.json');
  }

  /// 启动时同步读取本地配置并恢复到 AppController
  static void loadInto(AppController controller, {File? source}) {
    try {
      final file = source ?? configFile;
      if (!file.existsSync()) return;
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map<String, dynamic>) return;

      final storedFolders = decoded['shortcutFolders'];
      if (storedFolders is List) {
        controller.restoreShortcutFolders(storedFolders.whereType<String>());
      }

      final pName = decoded['palette'] as String?;
      if (pName != null) {
        for (final p in PrismPalette.values) {
          if (p.name == pName) controller.palette = p;
        }
      }

      final aName = decoded['accent'] as String?;
      if (aName != null) {
        for (final a in YpmAccent.values) {
          if (a.name == aName) controller.accent = a;
        }
      }

      final petName = decoded['petStyle'] as String?;
      if (petName != null) {
        for (final s in PixelPetStyle.values) {
          if (s.name == petName) controller.petStyle = s;
        }
      }

      if (decoded['activeCustomPetId'] is String) {
        LocalPetGifLoader.activeCustomPetId = decoded['activeCustomPetId'] as String;
      }

      if (decoded['reduceMotion'] is bool) controller.reduceMotion = decoded['reduceMotion'] as bool;
      if (decoded['showPixelPet'] is bool) controller.showPixelPet = decoded['showPixelPet'] as bool;
      if (decoded['showRippleSea'] is bool) controller.showRippleSea = decoded['showRippleSea'] as bool;
      if (decoded['removeShortcutArrow'] is bool) controller.removeShortcutArrow = decoded['removeShortcutArrow'] as bool;
      if (decoded['removeUacShield'] is bool) controller.removeUacShield = decoded['removeUacShield'] as bool;
      if (decoded['autoHotRefreshTaskbar'] is bool) controller.autoHotRefreshTaskbar = decoded['autoHotRefreshTaskbar'] as bool;
      if (decoded['explorerContextMenu'] is bool) controller.explorerContextMenu = decoded['explorerContextMenu'] as bool;
      if (decoded['launchAtStartup'] is bool) controller.launchAtStartup = decoded['launchAtStartup'] as bool;
      if (decoded['autoRestoreOnUpgrade'] is bool) controller.autoRestoreOnUpgrade = decoded['autoRestoreOnUpgrade'] as bool;
      if (decoded['followSystemThemeIcons'] is bool) controller.followSystemThemeIcons = decoded['followSystemThemeIcons'] as bool;
      if (decoded['softShadowEnabled'] is bool) controller.softShadowEnabled = decoded['softShadowEnabled'] as bool;
      if (decoded['skeuoModeActive'] is bool) controller.skeuoModeActive = decoded['skeuoModeActive'] as bool;
      if (decoded['skeuoShadowStrength'] is num) {
        controller.skeuoShadowStrength = (decoded['skeuoShadowStrength'] as num).clamp(0.0, 45.0).toDouble();
      }
      if (decoded['communitySourceUrl'] is String && (decoded['communitySourceUrl'] as String).isNotEmpty) {
        controller.communitySourceUrl = decoded['communitySourceUrl'] as String;
      }

      final rawLayouts = decoded['layoutPresets'];
      if (rawLayouts is List) {
        final parsed = <DesktopLayoutSnapshot>[];
        for (final item in rawLayouts) {
          if (item is Map<String, dynamic>) {
            parsed.add(DesktopLayoutSnapshot(
              id: (item['id'] ?? '').toString(),
              name: (item['name'] ?? '桌面快照').toString(),
              resolution: (item['resolution'] ?? '1920×1080').toString(),
              iconCount: (item['iconCount'] is num) ? (item['iconCount'] as num).toInt() : 0,
              savedAt: (item['savedAt'] ?? '').toString(),
            ));
          }
        }
        if (parsed.isNotEmpty) {
          controller.layoutPresets
            ..clear()
            ..addAll(parsed);
        }
      }
    } catch (_) {}
  }

  /// 防抖保存（300ms 合并连续调节，避免高频写盘）
  void scheduleSave(AppController controller) {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 300), () => saveNow(controller));
  }

  static void saveNow(AppController controller, {File? destination}) {
    try {
      final file = destination ?? configFile;
      if (!file.parent.existsSync()) {
        file.parent.createSync(recursive: true);
      }
      final payload = <String, dynamic>{
        'palette': controller.palette.name,
        'shortcutFolders': controller.shortcutFolders,
        'accent': controller.accent.name,
        'petStyle': controller.petStyle.name,
        'activeCustomPetId': LocalPetGifLoader.activeCustomPetId,
        'reduceMotion': controller.reduceMotion,
        'showPixelPet': controller.showPixelPet,
        'showRippleSea': controller.showRippleSea,
        'removeShortcutArrow': controller.removeShortcutArrow,
        'removeUacShield': controller.removeUacShield,
        'autoHotRefreshTaskbar': controller.autoHotRefreshTaskbar,
        'explorerContextMenu': controller.explorerContextMenu,
        'launchAtStartup': controller.launchAtStartup,
        'autoRestoreOnUpgrade': controller.autoRestoreOnUpgrade,
        'followSystemThemeIcons': controller.followSystemThemeIcons,
        'softShadowEnabled': controller.softShadowEnabled,
        'skeuoModeActive': controller.skeuoModeActive,
        'skeuoShadowStrength': controller.skeuoShadowStrength,
        'communitySourceUrl': controller.communitySourceUrl,
        'layoutPresets': [
          for (final p in controller.layoutPresets)
            {
              'id': p.id,
              'name': p.name,
              'resolution': p.resolution,
              'iconCount': p.iconCount,
              'savedAt': p.savedAt,
            },
        ],
      };
      file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(payload));
    } catch (_) {}
  }

  /// 真实生效的 Windows 资源管理器右键菜单「在 DeskMint 中打开」开关（写入 HKCU，免提权）
  static Future<void> applyExplorerContextMenu(bool enabled) async {
    if (!Platform.isWindows) return;
    final exe = Platform.resolvedExecutable;
    const keys = <String>[
      r'HKCU\Software\Classes\Directory\shell\DeskMintFolderIcon',
      r'HKCU\Software\Classes\Directory\Background\shell\DeskMintFolderIcon',
    ];
    for (final key in keys) {
      if (enabled) {
        final arg = key.contains('Background') ? '%V' : '%1';
        await _runRegistry(['add', key, '/ve', '/d', '在 DeskMint 中打开', '/f']);
        await _runRegistry(['add', key, '/v', 'Icon', '/d', '$exe,0', '/f']);
        await _runRegistry(['add', '$key\\command', '/ve', '/d', '"$exe" --folder-icon "$arg"', '/f']);
      } else {
        // Deleting an already absent key should also succeed when retrying.
        final existing = await Process.run('reg.exe', ['query', key]);
        if (existing.exitCode == 0) await _runRegistry(['delete', key, '/f']);
      }
    }
  }

  static Future<void> _runRegistry(List<String> arguments) async {
    final result = await Process.run('reg.exe', arguments);
    if (result.exitCode != 0) {
      throw ProcessException('reg.exe', arguments, result.stderr.toString(), result.exitCode);
    }
  }

  void dispose() {
    _saveDebounce?.cancel();
  }
}
