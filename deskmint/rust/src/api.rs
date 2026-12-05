//! flutter_rust_bridge v2 接口骨架
//! 覆盖核心图标工坊 + 任务栏无感热刷新 + 文件夹图标与右键菜单 + 桌面布局快照 + 升级守护。

use anyhow::Result;
use std::path::Path;

pub struct ShortcutDto {
    pub id: String,
    pub name: String,
    pub folder: String,
    pub lnk_path: String,
    pub is_customized: bool,
    pub is_broken: bool,
    pub dominant_hex: u32,
    pub preview_png: Vec<u8>,
}

pub struct StudioParamsDto {
    pub bg_start_hex: u32,
    pub bg_end_hex: u32,
    pub gradient_angle: f32,
    pub squircle_radius: f32,
    pub scale: f32,
    pub source_image_path: Option<String>,
}

pub struct GuardStatusDto {
    pub remove_arrow: bool,
    pub remove_shield: bool,
    pub autostart: bool,
    pub start_minimized: bool,
    pub guard_enabled: bool,
    pub auto_restore: bool,
    pub auto_hot_refresh_taskbar: bool,
    pub explorer_context_menu: bool,
}

pub async fn scan_shortcuts(folders: Vec<String>) -> Result<Vec<ShortcutDto>> {
    let _ = folders;
    Ok(vec![])
}

pub async fn export_and_apply(lnk_path: String, params: StudioParamsDto, hot_refresh_taskbar: bool) -> Result<()> {
    let _ = params;
    if hot_refresh_taskbar {
        let _ = crate::taskbar_refresh::hot_refresh_taskbar_icon(Path::new(&lnk_path));
    }
    Ok(())
}

/// 去小箭头 / 去 UAC 盾牌
pub async fn set_desktop_overlay_tweaks(remove_arrow: bool, remove_shield: bool) -> Result<()> {
    let _ = (remove_arrow, remove_shield);
    Ok(())
}

/// 开机自启动 + 静默最小化到托盘
pub async fn set_autostart(enabled: bool, minimized: bool) -> Result<()> {
    let _ = (enabled, minimized);
    Ok(())
}

/// 手动触发一次 App 升级图标覆盖检测，返回被重置的条目并按策略提醒/换回
pub async fn run_upgrade_guard_scan(auto_restore: bool) -> Result<Vec<String>> {
    let _ = auto_restore;
    Ok(vec![])
}

/// 一键将指定快捷方式替换回之前保存的自定义图标（自动热刷新任务栏）
pub async fn reapply_custom_icon(shortcut_id: String, lnk_path: String) -> Result<()> {
    let _ = shortcut_id;
    let _ = crate::taskbar_refresh::hot_refresh_taskbar_icon(Path::new(&lnk_path));
    Ok(())
}

/// 文件夹图标美化（desktop.ini）与还原
pub async fn apply_folder_icon(folder_path: String, ico_path: String) -> Result<()> {
    crate::folder_icons::apply_folder_icon(Path::new(&folder_path), Path::new(&ico_path))
}

pub async fn restore_folder_icon(folder_path: String) -> Result<()> {
    crate::folder_icons::restore_folder_icon(Path::new(&folder_path))
}

/// 资源管理器右键菜单「用 DeskMint 换图标」开关
pub async fn set_explorer_context_menu(enabled: bool, exe_path: String) -> Result<()> {
    crate::folder_icons::set_explorer_context_menu(enabled, Path::new(&exe_path))
}

/// 桌面图标位置布局快照与一键还原
pub async fn save_desktop_layout(name: String, resolution: String, saved_at: String) -> Result<String> {
    let preset = crate::desktop_layout::capture_desktop_layout(&name, &resolution, &saved_at)?;
    Ok(preset.id)
}

pub async fn restore_desktop_layout(preset_id: String) -> Result<usize> {
    crate::desktop_layout::restore_desktop_layout(&preset_id)
}

pub async fn delete_desktop_layout(preset_id: String) -> Result<()> {
    crate::desktop_layout::delete_desktop_layout(&preset_id)
}
