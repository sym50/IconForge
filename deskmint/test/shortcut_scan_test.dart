import 'dart:io';

import 'package:deskmint/src/rust/frb_generated.dart';
import 'package:deskmint/src/rust/shortcut_scan.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated_io.dart'
    show ExternalLibrary;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Windows DLL reads working and corrupt shortcut files',
    () async {
      final fixture = await Directory.systemTemp.createTemp('deskmint-scan-');
      addTearDown(() => fixture.delete(recursive: true));

      final created = await Process.run(
        'powershell.exe',
        [
          '-NoProfile',
          '-NonInteractive',
          '-Command',
          r'''
          $ErrorActionPreference = 'Stop'
          $shell = New-Object -ComObject WScript.Shell
          $link = $shell.CreateShortcut((Join-Path $env:DESKMINT_FIXTURE 'Valid.lnk'))
          $link.TargetPath = $env:ComSpec
          $link.Description = 'DeskMint scan test'
          $link.Save()
        ''',
        ],
        environment: {'DESKMINT_FIXTURE': fixture.path},
      );
      expect(
        created.exitCode,
        0,
        reason: '${created.stdout}\n${created.stderr}',
      );
      await File.fromUri(fixture.uri.resolve('Corrupt.LNK'))
          .writeAsString('invalid');

      final dll = File(
        'rust/target/x86_64-pc-windows-msvc/release/deskmint_native.dll',
      );
      await RustLib.init(
        externalLibrary: ExternalLibrary.open(dll.absolute.path),
      );

      final results = await scanShortcuts(
        folders: [fixture.path, fixture.path],
      );
      final custom = results.where((entry) => entry.folder == '文件夹');
      expect(
        custom.map((entry) => entry.name),
        unorderedEquals(['Valid', 'Corrupt']),
      );
      final valid = custom.singleWhere((entry) => entry.name == 'Valid');
      expect(valid.isBroken, isFalse);
      expect(valid.lnkPath.toLowerCase(), endsWith(r'\valid.lnk'));
      expect(
        custom.singleWhere((entry) => entry.name == 'Corrupt').isBroken,
        isTrue,
      );
    },
    skip: !Platform.isWindows,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
