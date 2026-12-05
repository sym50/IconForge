# DeskMint (YesPlayMusic 3.0 UI Starter)

基于 [YesPlayMusic 3.0](https://github.com/qier222/yesplaymusic) 的视觉语言与零 Material 纯 `widgets.dart` 自绘思路，为 [DeskMint](https://github.com/sym50/DeskMint) 构建的 Flutter Windows 起步工程。

## 快速运行（Windows）

1. 解压本目录后，在根目录补全 Windows 原生 Runner 文件：
   ```bash
   flutter create --platforms=windows .
   ```
2. 拉取依赖并运行：
   ```bash
   flutter pub get
   flutter run -d windows
   ```

## 已包含内容

- **零 Material / Cupertino 依赖**：完全基于 `package:flutter/widgets.dart` 自绘全套控件与主题系统。
- **YesPlayMusic 3.0 视觉核心 (`lib/theme/ypm_theme.dart`)**：深邃黑 (`#0B0B0D`) / 纯净白双套 Token、6 种预设强调色 (`Lilac / Sky / Mint / Sun / Rose / Flame`)、全局连续曲率超椭圆 `squircle()` 与自适应玻璃态 `glassSurface()`。
- **动态图标主色氛围光 (`lib/shell.dart`)**：选中或编辑快捷方式时，窗口背景自动按图标主色平滑过渡。
- **无边框 Windows 11 标题栏 (`lib/widgets/titlebar.dart`)** + **左侧极简 Navigation Rail** + **底部悬浮胶囊 Dock (`lib/widgets/floating_dock.dart`)**。
- **完整页面骨架**：图标库 (`library_page.dart`)、图标工坊含撤销/重做与 16/32/48 预览 (`studio_page.dart`)、EXE/DLL 分页资源弹窗 (`resource_modal.dart`)、一键恢复 / WebDAV 云备份 / 外观设置 (`other_pages.dart`)。
- **Rust FFI 桥接骨架 (`rust/src/api.rs`)**：预留了接入你现有 `lnk.rs` / `resources.rs` / `pipeline.rs` / `mask.rs` / `ico.rs` / `webdav.rs` 的接口签名，可直接配合 `flutter_rust_bridge` v2 生成绑定。
