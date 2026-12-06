# DeskMint (YesPlayMusic 3.0 UI Starter)

基于 [YesPlayMusic 3.0](https://github.com/qier222/yesplaymusic) 的视觉语言与零 Material 纯 `widgets.dart` 自绘思路，为 [DeskMint](https://github.com/sym50/DeskMint) 构建的 Flutter Windows 起步工程。

## 快速运行（Windows）

在仓库的 `deskmint/` 目录执行。需要 Flutter、Rust（MSVC 工具链）和 Visual Studio C++ 桌面开发工具。

1. 解压本目录后，在根目录补全 Windows 原生 Runner 文件：
   ```bash
   flutter create --platforms=windows .
   ```
2. 拉取依赖、生成桥接代码并编译 DLL：
   ```powershell
   flutter pub get
   cargo install --locked cargo-expand
   cargo install --locked flutter_rust_bridge_codegen --version 2.11.1
   flutter_rust_bridge_codegen generate
   cargo build --manifest-path rust/Cargo.toml --release
   flutter run -d windows
   ```

图标库启动时扫描个人与公共桌面、开始菜单和任务栏已固定的 `.lnk`。拖入文件夹后，也会列出该目录顶层的快捷方式，并保留目录供下次启动扫描。DeskMint 以当前用户权限启动。拟物页可预览提取到的图标及其投影样式。编辑器写回、快照还原和守护功能仍待接入原生实现。

图标工坊的「iTunes」页可以搜索中国大陆和美国区的 App Store，选择图标后会载入当前快捷方式的预览，可使用撤销恢复。需要连接 Apple 搜索服务与图标 CDN。

GitHub Actions 会在 Windows 上用真实 `.lnk` 测试桥接，检查目录配置能否保存和恢复，启动 EXE 检查窗口响应，再把 `deskmint_native.dll` 和 `deskmint.exe` 一同打包。

## 已包含内容

- **零 Material / Cupertino 依赖**：完全基于 `package:flutter/widgets.dart` 自绘全套控件与主题系统。
- **YesPlayMusic 3.0 视觉核心 (`lib/theme/ypm_theme.dart`)**：深邃黑 (`#0B0B0D`) / 纯净白双套 Token、6 种预设强调色 (`Lilac / Sky / Mint / Sun / Rose / Flame`)、全局连续曲率超椭圆 `squircle()` 与自适应玻璃态 `glassSurface()`。
- **动态图标主色氛围光 (`lib/shell.dart`)**：选中或编辑快捷方式时，窗口背景自动按图标主色平滑过渡。
- **无边框 Windows 11 标题栏 (`lib/widgets/titlebar.dart`)** + **左侧极简 Navigation Rail** + **底部悬浮胶囊 Dock (`lib/widgets/floating_dock.dart`)**。
- **完整页面骨架**：图标库 (`library_page.dart`)、图标工坊含撤销/重做与 16/32/48 预览 (`studio_page.dart`)、EXE/DLL 分页资源弹窗 (`resource_modal.dart`)、一键恢复 / WebDAV 云备份 / 外观设置 (`other_pages.dart`)。
- **Rust FFI**：`rust/src/shortcut_scan.rs` 通过 `flutter_rust_bridge` v2 调用原仓库的 `src/lnk.rs`，读取快捷方式并提取图标。其余接口原型保留在 `rust/src/api.rs`。
