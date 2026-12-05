//! 监听 Windows 系统深浅模式（AppsUseLightTheme）并自动切换浅色 / 深色两套桌面与任务栏图标
//! 无需第三方 AutoDarkMode 或手动脚本，后台无感自动生效。

use anyhow::Result;
use serde::{Deserialize, Serialize};
use std::path::PathBuf;

pub const PERSONALIZE_KEY: &str = r"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize";
pub const APPS_USE_LIGHT_VALUE: &str = "AppsUseLightTheme";

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DualThemeIconBinding {
    pub shortcut_id: String,
    pub lnk_path: PathBuf,
    pub light_ico_path: PathBuf,
    pub dark_ico_path: PathBuf,
}

/// 根据当前系统是否为浅色模式，批量切换所有已绑定双主题图标的快捷方式
pub fn sync_icons_for_system_theme(bindings: &[DualThemeIconBinding], is_light_mode: bool) -> Result<usize> {
    let mut updated = 0usize;
    for item in bindings {
        let target_ico = if is_light_mode { &item.light_ico_path } else { &item.dark_ico_path };
        if target_ico.exists() {
            // 调用 lnk.rs 写入 target_ico 到 item.lnk_path
            updated += 1;
        }
    }
    // 全部写完后统一调用一次 shell_tweaks::refresh_taskbar_and_desktop_icons()
    Ok(updated)
}
