import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';
import 'models/shortcut_item.dart';
import 'services/config_service.dart';
import 'services/tray_service.dart';
import 'services/window_bounds_service.dart';
import 'shell.dart';
import 'theme/ypm_theme.dart';
import 'widgets/pixel_pet.dart';

String? _parseFolderIconArg(List<String> args) {
  for (int i = 0; i < args.length; i++) {
    final a = args[i];
    if (a == '--folder-icon' && i + 1 < args.length) {
      return args[i + 1];
    }
    if (a.startsWith('--folder-icon=')) {
      return a.substring('--folder-icon='.length);
    }
  }
  return null;
}

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  final folderIconPath = _parseFolderIconArg(args);
  final startMinimized = args.contains('--minimized') && folderIconPath == null;

  final controller = AppController();
  DeskMintConfigService.loadInto(controller);
  if (folderIconPath != null && folderIconPath.trim().isNotEmpty) {
    controller.addDroppedFolder(folderIconPath.trim());
  }

  const windowOptions = WindowOptions(
    size: Size(980, 660),
    minimumSize: Size(540, 600),
    center: true,
    backgroundColor: Color(0xFF0E0E11),
    titleBarStyle: TitleBarStyle.hidden,
    windowButtonVisibility: false,
  );

  final boundsService = WindowBoundsService();
  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await boundsService.restoreOrCenter();
    boundsService.attach();
    if (!startMinimized) {
      await windowManager.show();
      await windowManager.focus();
    }
  });

  runApp(DeskMintApp(controller: controller));
}

class DeskMintApp extends StatefulWidget {
  final AppController controller;
  const DeskMintApp({super.key, required this.controller});

  @override
  State<DeskMintApp> createState() => _DeskMintAppState();
}

class _DeskMintAppState extends State<DeskMintApp> {
  final DeskMintConfigService _configService = DeskMintConfigService();
  late final DeskMintTrayService _tray;

  AppController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onStateChanged);
    LocalPetGifLoader.libraryVersion.addListener(_onStateChanged);
    _tray = DeskMintTrayService(_controller);
    _tray.init();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.refreshShortcuts();
    });
  }

  void _onStateChanged() {
    _configService.scheduleSave(_controller);
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    LocalPetGifLoader.libraryVersion.removeListener(_onStateChanged);
    DeskMintConfigService.saveNow(_controller);
    _configService.dispose();
    _tray.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final theme = _controller.theme;
        return YpmThemeScope(
          theme: theme,
          child: WidgetsApp(
            title: 'DeskMint',
            color: theme.accentColor,
            debugShowCheckedModeBanner: false,
            pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
                PageRouteBuilder<T>(
                  settings: settings,
                  pageBuilder: (context, _, __) => builder(context),
                ),
            home: DeskMintShell(controller: _controller),
          ),
        );
      },
    );
  }
}
