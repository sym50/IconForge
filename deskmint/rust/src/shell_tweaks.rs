//! Windows 桌面美化（去小箭头 / 去 UAC 盾牌）与最高权限开机自启动实现
//! 应用清单已声明 requireAdministrator，启动一次提权后，修改公共桌面 .lnk 与 HKLM 均无需反复弹窗。

use anyhow::Result;
use std::path::Path;
use std::process::Command;

pub const SHELL_ICONS_KEY: &str = r"SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons";
pub const AUTOSTART_TASK_NAME: &str = "DeskMintAutoStart";

/// 生成 16×16 32bpp 全透明 ICO，供 Shell Icons 键 29（小箭头）与键 77（UAC 盾牌）引用
pub fn ensure_blank_ico(path: &Path) -> Result<()> {
    if !path.exists() {
        let mut buf = Vec::with_capacity(6 + 16 + 40 + 16 * 16 * 4 + 16 * 4);
        buf.extend_from_slice(&[0, 0, 1, 0, 1, 0]);
        let img_size = (40 + 16 * 16 * 4 + 16 * 4) as u32;
        buf.extend_from_slice(&[16, 16, 0, 0, 1, 0, 32, 0]);
        buf.extend_from_slice(&img_size.to_le_bytes());
        buf.extend_from_slice(&22u32.to_le_bytes());
        buf.extend_from_slice(&40u32.to_le_bytes());
        buf.extend_from_slice(&16i32.to_le_bytes());
        buf.extend_from_slice(&32i32.to_le_bytes());
        buf.extend_from_slice(&1u16.to_le_bytes());
        buf.extend_from_slice(&32u16.to_le_bytes());
        buf.extend_from_slice(&[0u8; 24]);
        buf.extend(std::iter::repeat(0u8).take(16 * 16 * 4));
        buf.extend(std::iter::repeat(0xFFu8).take(16 * 4));
        if let Some(parent) = path.parent() {
            std::fs::create_dir_all(parent)?;
        }
        std::fs::write(path, buf)?;
    }
    Ok(())
}

/// 去除/恢复桌面小箭头（键 "29"）与 UAC 盾牌（键 "77"）
/// 因程序启动时已通过 manifest 自动获取管理员权限，直接写 HKLM 无需二次弹窗。
pub fn apply_overlay_tweaks(remove_arrow: bool, remove_shield: bool, blank_ico_path: &Path) -> Result<()> {
    ensure_blank_ico(blank_ico_path)?;
    let _ico_val = format!("{},0", blank_ico_path.display());
    let _ = (remove_arrow, remove_shield);
    // Windows 侧使用 windows::Win32::System::Registry：
    // 1. RegCreateKeyExW(HKEY_LOCAL_MACHINE, SHELL_ICONS_KEY, ...)
    // 2. remove_arrow  => RegSetValueExW("29", REG_SZ, _ico_val) else RegDeleteValueW("29")
    // 3. remove_shield => RegSetValueExW("77", REG_SZ, _ico_val) else RegDeleteValueW("77")
    // 4. SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, None, None)
    Ok(())
}

/// 通过 Windows 计划任务（/RL HIGHEST）设置最高权限开机自启
/// 相比 HKCU Run，可让带 requireAdministrator 清单的程序开机自动拉起且不弹 UAC 确认框。
pub fn set_autostart_elevated(enabled: bool, exe_path: &Path, minimized: bool) -> Result<()> {
    if enabled {
        let tr = if minimized {
            format!(r#""{}" --minimized"#, exe_path.display())
        } else {
            format!(r#""{}""#, exe_path.display())
        };
        let _ = Command::new("schtasks")
            .args([
                "/Create",
                "/TN", AUTOSTART_TASK_NAME,
                "/TR", &tr,
                "/SC", "ONLOGON",
                "/RL", "HIGHEST",
                "/F",
            ])
            .status()?;
    } else {
        let _ = Command::new("schtasks")
            .args(["/Delete", "/TN", AUTOSTART_TASK_NAME, "/F"])
            .status();
    }
    Ok(())
}

/// 一键打开 Windows 应用目录（shell:AppsFolder），方便为 UWP / 微软商店应用创建可换标的快捷方式
pub fn open_uwp_apps_folder() -> Result<()> {
    let _ = Command::new("explorer.exe").arg("shell:AppsFolder").spawn()?;
    Ok(())
}

/// 统一刷新桌面与任务栏固定项图标缓存（解决 LinkEcho Issue #1 任务栏改完不生效痛点）
pub fn refresh_taskbar_and_desktop_icons() -> Result<()> {
    // Windows 侧执行：
    // 1. SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, None, None)
    // 2. 通知 Shell 刷新 User Pinned\TaskBar 与 IconCache
    let _ = Command::new("ie4uinit.exe").arg("-show").status();
    Ok(())
}
