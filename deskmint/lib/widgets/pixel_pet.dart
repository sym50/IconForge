import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/widgets.dart';
import '../motion/prism_motion.dart';
import '../theme/ypm_theme.dart';

enum PixelPetStyle {
  classicChick('抱球中分鸡', 'assets/pets/pet_basketball.png'),
  coolShadesChick('墨镜大佬鸡', 'assets/pets/pet_shades.png'),
  sleepyChick('睡帽摸鱼鸡', 'assets/pets/pet_sleepy.png'),
  happyChick('开心蹦跳鸡', 'assets/pets/pet_happy.png');

  final String label;
  final String assetPath;
  const PixelPetStyle(this.label, this.assetPath);
}

/// 桌宠动作状态：与 DeskMint 操作事件自动联动
enum PetMood {
  idle('待机'),
  working('干活中'),
  done('换好啦 ✨'),
  waiting('等你呢'),
  sleep('摸鱼中…');

  final String label;
  const PetMood(this.label);
}

/// 统一的本地桌宠条目：既可代表单张 GIF/WebP/PNG，也可代表解压后的多状态宠物包
class LocalPetEntry {
  final String id;
  final String name;
  final String storagePath;
  final bool isPack;
  final Map<PetMood, File> states;

  const LocalPetEntry({
    required this.id,
    required this.name,
    required this.storagePath,
    required this.isPack,
    required this.states,
  });

  File? assetFor(PetMood mood) {
    return states[mood] ?? states[PetMood.idle] ?? (states.values.isNotEmpty ? states.values.first : null);
  }

  File? get previewFile => assetFor(PetMood.idle);
  int get stateCount => states.length;
}

/// 管理用户本地桌宠目录：%LOCALAPPDATA%\DeskMint\pets\
/// 支持：
/// 1. 直接上传/拖入 .zip 多状态宠物包（自动解压并按 manifest.json/pet.json 或文件名关键词映射待机/干活/完成/等待/睡觉）
/// 2. 直接拖入包含多张动图的文件夹
/// 3. 直接上传/拖入单张 .gif / .webp / .png
class LocalPetGifLoader {
  static final ValueNotifier<int> libraryVersion = ValueNotifier<int>(0);
  static String? activeCustomPetId;

  static const _supportedImageExts = <String>['.gif', '.webp', '.png'];

  static Directory get petsDir {
    final base = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    return Directory('$base${Platform.pathSeparator}DeskMint${Platform.pathSeparator}pets');
  }

  static Directory get packsDir => Directory('${petsDir.path}${Platform.pathSeparator}packs');

  static bool isSupportedImage(String path) {
    final lower = path.toLowerCase();
    return _supportedImageExts.any(lower.endsWith);
  }

  static bool isSupportedImport(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.zip') || isSupportedImage(lower) || FileSystemEntity.isDirectorySync(path);
  }

  static List<LocalPetEntry> listLocalEntries() {
    final entries = <LocalPetEntry>[];
    try {
      final root = petsDir;
      if (!root.existsSync()) return const [];

      // 1. 扫描多状态宠物包目录：%LOCALAPPDATA%\DeskMint\pets\packs\<pack_name>\
      if (packsDir.existsSync()) {
        final dirs = packsDir.listSync().whereType<Directory>().toList()
          ..sort((a, b) => a.path.compareTo(b.path));
        for (final dir in dirs) {
          final parsed = _parsePackDirectory(dir);
          if (parsed != null) entries.add(parsed);
        }
      }

      // 2. 扫描单张自定义动图/贴纸：%LOCALAPPDATA%\DeskMint\pets\*.{gif,webp,png}
      final files = root
          .listSync()
          .whereType<File>()
          .where((f) => isSupportedImage(f.path))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final f in files) {
        final name = _baseName(f.path);
        entries.add(LocalPetEntry(
          id: f.path,
          name: name,
          storagePath: f.path,
          isPack: false,
          states: {PetMood.idle: f},
        ));
      }
    } catch (_) {}
    return entries;
  }

  static LocalPetEntry? _parsePackDirectory(Directory dir) {
    final allImages = dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => isSupportedImage(f.path))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    if (allImages.isEmpty) return null;

    var packName = _baseName(dir.path);
    final states = <PetMood, File>{};

    // 优先读取可选的 manifest.json / pet.json（如果宠物包自带状态映射表）
    for (final metaName in const ['pet.json', 'manifest.json', 'pack.json']) {
      final metaFile = File('${dir.path}${Platform.pathSeparator}$metaName');
      if (metaFile.existsSync()) {
        try {
          final decoded = jsonDecode(metaFile.readAsStringSync());
          if (decoded is Map<String, dynamic>) {
            final rawName = decoded['name'] ?? decoded['title'];
            if (rawName is String && rawName.trim().isNotEmpty) {
              packName = rawName.trim();
            }
            final rawStates = decoded['states'] ?? decoded['animations'] ?? decoded['actions'];
            if (rawStates is Map) {
              for (final entry in rawStates.entries) {
                final mood = _matchMoodKey(entry.key.toString());
                if (mood == null) continue;
                final rel = entry.value is String
                    ? entry.value as String
                    : (entry.value is Map ? (entry.value['file'] ?? entry.value['path'])?.toString() : null);
                if (rel == null || rel.isEmpty) continue;
                final candidate = File('${dir.path}${Platform.pathSeparator}${rel.replaceAll('/', Platform.pathSeparator)}');
                if (candidate.existsSync() && isSupportedImage(candidate.path)) {
                  states[mood] = candidate;
                }
              }
            }
          }
        } catch (_) {}
        break;
      }
    }

    // 按文件名关键词自动补全未显式声明的状态
    for (final img in allImages) {
      final key = _baseName(img.path).toLowerCase();
      final mood = _matchMoodKey(key);
      if (mood != null && !states.containsKey(mood)) {
        states[mood] = img;
      }
    }

    // 兜底：至少保证 idle 有图
    states.putIfAbsent(PetMood.idle, () => allImages.first);

    return LocalPetEntry(
      id: dir.path,
      name: packName,
      storagePath: dir.path,
      isPack: true,
      states: states,
    );
  }

  static PetMood? _matchMoodKey(String raw) {
    final s = raw.toLowerCase();
    if (_containsAny(s, const ['work', 'code', 'coding', 'busy', 'run', 'type', 'typing', 'write', '干活', '敲代码'])) {
      return PetMood.working;
    }
    if (_containsAny(s, const ['done', 'finish', 'happy', 'flip', 'cheer', 'success', 'celebrate', 'win', '完成', '开心'])) {
      return PetMood.done;
    }
    if (_containsAny(s, const ['wait', 'ask', 'hand', 'confirm', 'alert', 'hover', 'think', '等待', '确认', '举手'])) {
      return PetMood.waiting;
    }
    if (_containsAny(s, const ['sleep', 'zzz', 'nap', 'rest', 'afk', 'lazy', 'doze', '睡觉', '摸鱼'])) {
      return PetMood.sleep;
    }
    if (_containsAny(s, const ['idle', 'stand', 'normal', 'default', 'breath', 'stay', '待机', '默认'])) {
      return PetMood.idle;
    }
    return null;
  }

  static bool _containsAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  static String _baseName(String path) {
    final clean = path.replaceAll(RegExp(r'[/\\]+$'), '');
    final parts = clean.split(RegExp(r'[/\\]'));
    return parts.isNotEmpty ? parts.last : clean;
  }

  static String _stripExt(String name) {
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  static int importFiles(Iterable<String> sourcePaths) {
    if (!petsDir.existsSync()) petsDir.createSync(recursive: true);
    var imported = 0;
    String? lastId;

    for (final rawPath in sourcePaths) {
      if (!isSupportedImport(rawPath)) continue;
      final lower = rawPath.toLowerCase();

      if (lower.endsWith('.zip')) {
        final extractedId = _importZipPack(File(rawPath));
        if (extractedId != null) {
          lastId = extractedId;
          imported++;
        }
      } else if (FileSystemEntity.isDirectorySync(rawPath)) {
        final copiedId = _importFolderPack(Directory(rawPath));
        if (copiedId != null) {
          lastId = copiedId;
          imported++;
        }
      } else if (isSupportedImage(rawPath)) {
        final src = File(rawPath);
        if (!src.existsSync()) continue;
        final fileName = _baseName(rawPath);
        var target = File('${petsDir.path}${Platform.pathSeparator}$fileName');
        if (target.path != src.path) {
          if (target.existsSync()) {
            final stem = _stripExt(fileName);
            final ext = fileName.substring(stem.length);
            target = File('${petsDir.path}${Platform.pathSeparator}${stem}_${DateTime.now().millisecondsSinceEpoch}$ext');
          }
          src.copySync(target.path);
        }
        lastId = target.path;
        imported++;
      }
    }

    if (imported > 0) {
      activeCustomPetId = lastId;
      libraryVersion.value++;
    }
    return imported;
  }

  static String? _importZipPack(File zipFile) {
    if (!zipFile.existsSync()) return null;
    try {
      final bytes = zipFile.readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);
      final safeName = _stripExt(_baseName(zipFile.path)).replaceAll(RegExp(r'[^\w\-\u4e00-\u9fa5]+'), '_');
      if (!packsDir.existsSync()) packsDir.createSync(recursive: true);
      var targetDir = Directory('${packsDir.path}${Platform.pathSeparator}$safeName');
      if (targetDir.existsSync()) {
        targetDir = Directory('${packsDir.path}${Platform.pathSeparator}${safeName}_${DateTime.now().millisecondsSinceEpoch}');
      }
      targetDir.createSync(recursive: true);

      final rootCanonical = targetDir.resolveSymbolicLinksSync();
      var imageCount = 0;

      for (final file in archive) {
        if (!file.isFile) continue;
        final normalized = file.name.replaceAll('\\', '/');
        if (normalized.contains('..') || normalized.startsWith('/')) continue;
        final lower = normalized.toLowerCase();
        final isMeta = lower.endsWith('pet.json') || lower.endsWith('manifest.json') || lower.endsWith('pack.json');
        if (!isSupportedImage(lower) && !isMeta) continue;

        final outPath = '${targetDir.path}${Platform.pathSeparator}${normalized.replaceAll('/', Platform.pathSeparator)}';
        final outFile = File(outPath);
        outFile.parent.createSync(recursive: true);
        if (!outFile.parent.resolveSymbolicLinksSync().startsWith(rootCanonical)) continue;
        outFile.writeAsBytesSync(file.content as List<int>);
        if (isSupportedImage(lower)) imageCount++;
      }

      if (imageCount == 0) {
        targetDir.deleteSync(recursive: true);
        return null;
      }
      return targetDir.path;
    } catch (_) {
      return null;
    }
  }

  static String? _importFolderPack(Directory sourceDir) {
    if (!sourceDir.existsSync()) return null;
    try {
      final safeName = _baseName(sourceDir.path).replaceAll(RegExp(r'[^\w\-\u4e00-\u9fa5]+'), '_');
      if (!packsDir.existsSync()) packsDir.createSync(recursive: true);
      var targetDir = Directory('${packsDir.path}${Platform.pathSeparator}$safeName');
      if (targetDir.existsSync()) {
        targetDir = Directory('${packsDir.path}${Platform.pathSeparator}${safeName}_${DateTime.now().millisecondsSinceEpoch}');
      }
      targetDir.createSync(recursive: true);

      var imageCount = 0;
      for (final entity in sourceDir.listSync(recursive: true).whereType<File>()) {
        final lower = entity.path.toLowerCase();
        final isMeta = lower.endsWith('pet.json') || lower.endsWith('manifest.json') || lower.endsWith('pack.json');
        if (!isSupportedImage(lower) && !isMeta) continue;
        final rel = entity.path.substring(sourceDir.path.length).replaceFirst(RegExp(r'^[/\\]+'), '');
        final outFile = File('${targetDir.path}${Platform.pathSeparator}$rel');
        outFile.parent.createSync(recursive: true);
        entity.copySync(outFile.path);
        if (isSupportedImage(lower)) imageCount++;
      }

      if (imageCount == 0) {
        targetDir.deleteSync(recursive: true);
        return null;
      }
      return targetDir.path;
    } catch (_) {
      return null;
    }
  }

  static void selectCustomPet(String? id) {
    activeCustomPetId = id;
    libraryVersion.value++;
  }

  static void deleteEntry(LocalPetEntry entry) {
    try {
      if (entry.isPack) {
        final dir = Directory(entry.storagePath);
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      } else {
        final file = File(entry.storagePath);
        if (file.existsSync()) file.deleteSync();
      }
      if (activeCustomPetId == entry.id) {
        final remaining = listLocalEntries();
        activeCustomPetId = remaining.isNotEmpty ? remaining.first.id : null;
      }
      libraryVersion.value++;
    } catch (_) {}
  }

  static void clearAllCustomPets() {
    for (final e in listLocalEntries()) {
      deleteEntry(e);
    }
    activeCustomPetId = null;
    libraryVersion.value++;
  }

  static Future<void> openPetsFolder() async {
    if (!petsDir.existsSync()) petsDir.createSync(recursive: true);
    if (Platform.isWindows) {
      await Process.run('explorer.exe', [petsDir.path]);
    } else if (Platform.isMacOS) {
      await Process.run('open', [petsDir.path]);
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [petsDir.path]);
    }
  }
}

/// 桌宠组件：
/// - 优先播放用户导入的多状态 .zip 宠物包或单张 GIF/WebP/PNG
/// - 自动联动状态：待机 / 干活中（拖入或执行操作）/ 完成（提示气泡）/ 等待（悬停）/ 摸鱼休眠（闲置 25s）
/// - 支持直接把 .zip 宠物包或 .gif 拖到桌宠本体上即时换装
class PixelPetCompanion extends StatefulWidget {
  final PixelPetStyle style;
  final String? reactionText;

  const PixelPetCompanion({
    super.key,
    required this.style,
    this.reactionText,
  });

  @override
  State<PixelPetCompanion> createState() => _PixelPetCompanionState();
}

class _PixelPetCompanionState extends State<PixelPetCompanion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hopCtrl;
  List<LocalPetEntry> _entries = const [];
  int _entryIndex = 0;
  PetMood _mood = PetMood.idle;
  Timer? _idleTimer;
  Timer? _bubbleTimer;
  double _rightOffset = 26.0;
  bool _dropHover = false;
  String? _bubble;

  @override
  void initState() {
    super.initState();
    _hopCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
    LocalPetGifLoader.libraryVersion.addListener(_reloadPets);
    _reloadPets();
    _resetIdleTimer();
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(seconds: 25), () {
      if (mounted && !_dropHover) {
        setState(() => _mood = PetMood.sleep);
      }
    });
  }

  void _reloadPets() {
    final items = LocalPetGifLoader.listLocalEntries();
    final activeId = LocalPetGifLoader.activeCustomPetId;
    int nextIndex = _entryIndex;
    if (items.isEmpty) {
      nextIndex = 0;
    } else if (activeId != null && activeId.isNotEmpty) {
      final matched = items.indexWhere((e) => e.id == activeId);
      nextIndex = matched >= 0 ? matched : (nextIndex % items.length);
    } else {
      nextIndex = nextIndex % items.length;
    }
    if (mounted) {
      setState(() {
        _entries = items;
        _entryIndex = nextIndex;
      });
    } else {
      _entries = items;
      _entryIndex = nextIndex;
    }
  }

  @override
  void didUpdateWidget(covariant PixelPetCompanion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reactionText != null && widget.reactionText != oldWidget.reactionText) {
      _triggerMood(PetMood.done, bubble: '换好啦 ✨', revertMs: 2200);
    }
  }

  void _triggerMood(PetMood nextMood, {String? bubble, int revertMs = 1800}) {
    _resetIdleTimer();
    _bubbleTimer?.cancel();
    _hopCtrl.forward(from: 0.0);
    setState(() {
      _mood = nextMood;
      _bubble = bubble;
    });
    _bubbleTimer = Timer(Duration(milliseconds: revertMs), () {
      if (mounted) {
        setState(() {
          _bubble = null;
          if (_mood == nextMood && nextMood != PetMood.sleep) {
            _mood = PetMood.idle;
          }
        });
      }
    });
  }

  void _handleTap() {
    _reloadPets();
    _resetIdleTimer();
    final useCustom = _entries.isNotEmpty && LocalPetGifLoader.activeCustomPetId != '';
    if (useCustom) {
      final current = _entries[_entryIndex % _entries.length];
      if (current.isPack && current.states.length > 1) {
        // 多状态宠物包：点击依次预览该宠物包内的动作状态
        final available = current.states.keys.toList();
        final curPos = available.indexOf(_mood);
        final nextMood = available[(curPos + 1) % available.length];
        _triggerMood(nextMood, bubble: nextMood.label, revertMs: 2400);
        return;
      }
      if (_entries.length > 1) {
        _entryIndex = (_entryIndex + 1) % _entries.length;
        LocalPetGifLoader.activeCustomPetId = _entries[_entryIndex].id;
      }
    }
    _triggerMood(PetMood.done, bubble: null, revertMs: 1200);
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _bubbleTimer?.cancel();
    LocalPetGifLoader.libraryVersion.removeListener(_reloadPets);
    _hopCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final useCustom = _entries.isNotEmpty && LocalPetGifLoader.activeCustomPetId != '';
    final File? customFile = useCustom ? _entries[_entryIndex % _entries.length].assetFor(_mood) : null;

    final Widget petVisual = customFile != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(
              customFile,
              key: ValueKey(customFile.path),
              width: 74,
              height: 74,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          )
        : Image.asset(
            _mood == PetMood.sleep
                ? PixelPetStyle.sleepyChick.assetPath
                : (_mood == PetMood.done ? PixelPetStyle.happyChick.assetPath : widget.style.assetPath),
            width: 68,
            height: 68,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          );

    return Positioned(
      right: _rightOffset,
      bottom: 12,
      child: DropTarget(
        onDragEntered: (_) {
          _resetIdleTimer();
          setState(() {
            _dropHover = true;
            _mood = PetMood.working;
          });
        },
        onDragExited: (_) => setState(() {
          _dropHover = false;
          _mood = PetMood.idle;
        }),
        onDragDone: (detail) {
          setState(() => _dropHover = false);
          final count = LocalPetGifLoader.importFiles(detail.files.map((e) => e.path));
          if (count > 0) {
            _triggerMood(PetMood.done, bubble: '已导入新宠物 ✨', revertMs: 2200);
          } else {
            setState(() => _mood = PetMood.idle);
          }
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          onEnter: (_) {
            _resetIdleTimer();
            if (_mood == PetMood.idle || _mood == PetMood.sleep) {
              setState(() => _mood = PetMood.waiting);
            }
          },
          onExit: (_) {
            if (_mood == PetMood.waiting) {
              setState(() => _mood = PetMood.idle);
            }
          },
          child: GestureDetector(
            onTap: _handleTap,
            onHorizontalDragUpdate: (d) {
              _resetIdleTimer();
              setState(() => _rightOffset = (_rightOffset - d.delta.dx).clamp(16.0, 560.0));
            },
            child: AnimatedBuilder(
              animation: _hopCtrl,
              builder: (context, _) {
                final t = PrismSprings.detentCurve.transform(_hopCtrl.value);
                final jumpY = -12.0 * (4 * t * (1 - t)).clamp(0.0, 1.2);
                return Transform.translate(
                  offset: Offset(0, jumpY),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_dropHover || _bubble != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: ShapeDecoration(
                            color: theme.surface,
                            shape: theme.squircle(
                              9,
                              borderColor: _dropHover ? theme.accentColor : theme.lineStrong,
                            ),
                          ),
                          child: Text(
                            _dropHover ? '松手导入宠物包 / GIF' : _bubble!,
                            style: theme.text(
                              size: 10.5,
                              weight: FontWeight.w600,
                              color: _dropHover ? theme.accentColor : theme.ink,
                            ),
                          ),
                        ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.all(2),
                        decoration: _dropHover
                            ? ShapeDecoration(
                                color: theme.accentSoft,
                                shape: theme.squircle(16, borderColor: theme.accentColor),
                              )
                            : null,
                        child: petVisual,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
