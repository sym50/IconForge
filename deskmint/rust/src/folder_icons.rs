//! 文件夹图标美化（desktop.ini）与 Windows 资源管理器右键菜单集成

use anyhow::Result;
use std::fs;
use std::path::Path;

/// 为任意 Windows 文件夹应用自定义 .ico 图标：
/// 1. 将 .ico 复制到目标文件夹内的隐藏文件 .deskmint_folder.ico
/// 2. 写入标准 desktop.ini（IconResource=.deskmint_folder.ico,0）
/// 3. 设置 desktop.ini 为隐藏+系统属性，设置目标文件夹为只读属性（Explorer 识别必需）
/// 4. 通知 Shell 立即刷新该文件夹视图
pub fn apply_folder_icon(folder_dir: &Path, ico_source: &Path) -> Result<()> {
    let icon_dest = folder_dir.join(".deskmint_folder.ico");
    let ini_path = folder_dir.join("desktop.ini");

    fs::copy(ico_source, &icon_dest)?;
    let ini_content = "[.ShellClassInfo]\r\nIconResource=.deskmint_folder.ico,0\r\nConfirmFileOp=0\r\n";
    fs::write(&ini_path, ini_content)?;

    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        use std::process::Command;
        const CREATE_NO_WINDOW: u32 = 0x0800_0000;

        let _ = Command::new("attrib")
            .args(["+h", "+s", icon_dest.to_string_lossy().as_ref()])
            .creation_flags(CREATE_NO_WINDOW)
            .status();
        let _ = Command::new("attrib")
            .args(["+h", "+s", ini_path.to_string_lossy().as_ref()])
            .creation_flags(CREATE_NO_WINDOW)
            .status();
        let _ = Command::new("attrib")
            .args(["+r", folder_dir.to_string_lossy().as_ref()])
            .creation_flags(CREATE_NO_WINDOW)
            .status();
    }

    crate::taskbar_refresh::hot_refresh_taskbar_icon(folder_dir)?;
    Ok(())
}

/// 还原文件夹默认系统图标
pub fn restore_folder_icon(folder_dir: &Path) -> Result<()> {
    let icon_dest = folder_dir.join(".deskmint_folder.ico");
    let ini_path = folder_dir.join("desktop.ini");

    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        use std::process::Command;
        const CREATE_NO_WINDOW: u32 = 0x0800_0000;

        let _ = Command::new("attrib")
            .args(["-r", folder_dir.to_string_lossy().as_ref()])
            .creation_flags(CREATE_NO_WINDOW)
            .status();
        for p in [&ini_path, &icon_dest] {
            if p.exists() {
                let _ = Command::new("attrib")
                    .args(["-h", "-s", p.to_string_lossy().as_ref()])
                    .creation_flags(CREATE_NO_WINDOW)
                    .status();
            }
        }
    }

    if ini_path.exists() {
        let _ = fs::remove_file(&ini_path);
    }
    if icon_dest.exists() {
        let _ = fs::remove_file(&icon_dest);
    }
    crate::taskbar_refresh::hot_refresh_taskbar_icon(folder_dir)?;
    Ok(())
}

/// 注册或移除资源管理器右键菜单「用 DeskMint 换图标」（写入 HKCU，免提权且干净可卸载）
pub fn set_explorer_context_menu(enabled: bool, exe_path: &Path) -> Result<()> {
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        use std::process::Command;
        const CREATE_NO_WINDOW: u32 = 0x0800_0000;

        let exe_str = exe_path.to_string_lossy();
        let keys = [
            r"HKCU\Software\Classes\Directory\shell\DeskMintFolderIcon",
            r"HKCU\Software\Classes\Directory\Background\shell\DeskMintFolderIcon",
        ];

        for key in keys {
            if enabled {
                let _ = Command::new("reg")
                    .args(["add", key, "/ve", "/d", "用 DeskMint 换图标", "/f"])
                    .creation_flags(CREATE_NO_WINDOW)
                    .status();
                let _ = Command::new("reg")
                    .args(["add", key, "/v", "Icon", "/d", &format!("{exe_str},0"), "/f"])
                    .creation_flags(CREATE_NO_WINDOW)
                    .status();
                let arg = if key.contains("Background") { "%V" } else { "%1" };
                let cmd_key = format!(r"{key}\command");
                let cmd_val = format!("\"{exe_str}\" --folder-icon \"{arg}\"");
                let _ = Command::new("reg")
                    .args(["add", &cmd_key, "/ve", "/d", &cmd_val, "/f"])
                    .creation_flags(CREATE_NO_WINDOW)
                    .status();
            } else {
                let _ = Command::new("reg")
                    .args(["delete", key, "/f"])
                    .creation_flags(CREATE_NO_WINDOW)
                    .status();
            }
        }
    }

    #[cfg(not(windows))]
    {
        let _ = (enabled, exe_path);
    }

    Ok(())
}
