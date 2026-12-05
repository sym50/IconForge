import 'dart:io';
import 'dart:typed_data';

import 'package:deskmint/models/shortcut_item.dart';
import 'package:deskmint/services/config_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('custom folders survive an actual config save and reload', () {
    final temporary = Directory.systemTemp.createTempSync('deskmint-folders-');
    addTearDown(() => temporary.deleteSync(recursive: true));
    final folder = Directory.fromUri(temporary.uri.resolve('测试文件夹/'))
      ..createSync();
    final config = File.fromUri(temporary.uri.resolve('config.json'));

    final controller = AppController();
    addTearDown(controller.dispose);
    controller.restoreShortcutFolders([
      folder.path,
      '${folder.path}${Platform.pathSeparator}',
      'relative',
    ]);
    expect(controller.shortcutFolders, hasLength(1));
    DeskMintConfigService.saveNow(controller, destination: config);

    final restored = AppController();
    addTearDown(restored.dispose);
    DeskMintConfigService.loadInto(restored, source: config);
    expect(restored.shortcutFolders, controller.shortcutFolders);
    expect(restored.shortcuts.single.name, '测试文件夹');
    expect(restored.editingId, isNull);
  });

  test('native shortcut previews use their path ID for shadow variants', () {
    final controller = AppController();
    addTearDown(controller.dispose);
    final item = ShortcutItem(
      id: r'桌面:c:\users\tester\desktop\note.lnk',
      name: '记事本',
      folder: '桌面',
      previewPng: Uint8List.fromList([1, 2, 3]),
      status: ShortcutStatus.systemDefault,
      glyph: IconGlyph.doc,
      bgStart: const Color(0xFF34343E),
      bgEnd: const Color(0xFF23232C),
    );
    controller.cycleSkeuoVariant(item);
    expect(controller.skeuoVariant(item), 0);
    controller.toggleSkeuoMode();
    controller.cycleSkeuoVariant(item);
    expect(controller.skeuoVariant(item), 1);
  });
}
