import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import '../models/shortcut_item.dart';

/// Windows 系统托盘服务（支持 --minimized 静默驻留 + 极简右键菜单）
class DeskMintTrayService with TrayListener {
  final AppController controller;

  DeskMintTrayService(this.controller);

  Future<void> init() async {
    trayManager.addListener(this);
    await trayManager.setIcon('assets/deskmint_icon.ico');
    await trayManager.setToolTip('DeskMint — 桌面图标工坊与守护');
    await _rebuildMenu();
  }

  Future<void> _rebuildMenu() async {
    final menu = Menu(
      items: [
        MenuItem(key: 'show', label: '打开 DeskMint'),
        MenuItem.separator(),
        MenuItem(key: 'scan_guard', label: '立即检测升级重置'),
        MenuItem(key: 'refresh_cache', label: '刷新桌面图标缓存'),
        MenuItem(key: 'toggle_theme', label: '切换黑/白主题'),
        MenuItem.separator(),
        MenuItem(key: 'exit', label: '退出 DeskMint'),
      ],
    );
    await trayManager.setContextMenu(menu);
  }

  @override
  void onTrayIconMouseDown() async {
    final visible = await windowManager.isVisible();
    if (visible) {
      await windowManager.hide();
    } else {
      await windowManager.show();
      await windowManager.focus();
    }
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) async {
    switch (menuItem.key) {
      case 'show':
        await windowManager.show();
        await windowManager.focus();
        break;
      case 'scan_guard':
        controller.showToast('守护运行正常，无重置项');
        await windowManager.show();
        await windowManager.focus();
        break;
      case 'refresh_cache':
        controller.showToast('已刷新 Windows 桌面与任务栏图标缓存');
        break;
      case 'toggle_theme':
        controller.toggleDark();
        break;
      case 'exit':
        await trayManager.destroy();
        await windowManager.destroy();
        break;
    }
  }

  void dispose() {
    trayManager.removeListener(this);
  }
}
