import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:window_manager/window_manager.dart';

/// 窗口几何记忆服务：自动保存位置与尺寸，外接显示器拔出导致坐标越界时自动居中回主屏
class WindowBoundsService with WindowListener {
  File get _boundsFile {
    final base = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    return File('$base${Platform.pathSeparator}DeskMint${Platform.pathSeparator}window_bounds.json');
  }

  Future<void> restoreOrCenter() async {
    try {
      final file = _boundsFile;
      if (await file.exists()) {
        final map = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        final x = (map['x'] as num?)?.toDouble();
        final y = (map['y'] as num?)?.toDouble();
        final w = (map['w'] as num?)?.toDouble();
        final h = (map['h'] as num?)?.toDouble();
        // 安全边界校验：防止拔掉外接副屏后窗口飞到屏幕外
        if (x != null && y != null && w != null && h != null &&
            w >= 540 && h >= 600 && x >= -40 && y >= -40 && x < 3400 && y < 1900) {
          await windowManager.setBounds(Rect.fromLTWH(x, y, w, h));
          return;
        }
      }
    } catch (_) {}
    await windowManager.center();
  }

  Future<void> _saveCurrent() async {
    try {
      if (await windowManager.isMinimized() || await windowManager.isMaximized()) return;
      final r = await windowManager.getBounds();
      final file = _boundsFile;
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode({
        'x': r.left,
        'y': r.top,
        'w': r.width,
        'h': r.height,
      }));
    } catch (_) {}
  }

  void attach() => windowManager.addListener(this);
  void detach() => windowManager.removeListener(this);

  @override
  void onWindowMoved() => _saveCurrent();

  @override
  void onWindowResized() => _saveCurrent();

  @override
  void onWindowClose() => _saveCurrent();
}
