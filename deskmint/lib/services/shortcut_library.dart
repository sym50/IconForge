import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated_io.dart'
    show ExternalLibrary;

import '../src/rust/frb_generated.dart';
import '../src/rust/shortcut_scan.dart';

class ShortcutLibrary {
  static Future<void>? _initialization;

  static Future<List<ShortcutDto>> scan(List<String> folders) async {
    if (!Platform.isWindows) {
      throw UnsupportedError('快捷方式扫描需要 Windows');
    }
    await (_initialization ??= _initialize());
    return scanShortcuts(folders: folders);
  }

  static Future<void> _initialize() async {
    try {
      final installedLibrary = File.fromUri(
        File(Platform.resolvedExecutable).uri.resolve('deskmint_native.dll'),
      );
      final library = await installedLibrary.exists() || !kDebugMode
          ? installedLibrary
          : File('rust/target/release/deskmint_native.dll').absolute;
      await RustLib.init(externalLibrary: ExternalLibrary.open(library.path));
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }
}
