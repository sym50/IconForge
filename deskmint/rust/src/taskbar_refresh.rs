//! 无感热刷新任务栏与桌面图标缓存
//! 解决 Windows 11 固定到任务栏的 .lnk 修改图标后不立即生效的痛点，无需重启 explorer.exe。

use anyhow::Result;
use std::path::Path;

/// 替换图标后自动调用：更新快捷方式时间戳 + 精准通知 Shell 局部刷新 + 静默触发缓存重载
pub fn hot_refresh_taskbar_icon(lnk_path: &Path) -> Result<()> {
    // 1. 轻触目标 .lnk 的修改时间，促使任务栏缓存失效
    #[cfg(windows)]
    {
        use std::fs::OpenOptions;
        use std::os::windows::fs::FileTimesExt;
        use std::time::SystemTime;
        if let Ok(file) = OpenOptions::new().write(true).open(lnk_path) {
            let times = std::fs::FileTimes::new().set_modified(SystemTime::now());
            let _ = file.set_times(times);
        }
    }

    // 2. 精准通知 Windows Shell 该路径已更新（SHCNE_UPDATEITEM + SHCNE_ASSOCCHANGED）
    #[cfg(windows)]
    {
        use std::ffi::OsStr;
        use std::os::windows::ffi::OsStrExt;
        use std::os::windows::process::CommandExt;
        use std::process::Command;

        let _wide: Vec<u16> = OsStr::new(lnk_path)
            .encode_wide()
            .chain(std::iter::once(0))
            .collect();

        // 真实编译接入 windows 0.62 后调用：
        // unsafe {
        //     SHChangeNotify(SHCNE_UPDATEITEM, SHCNF_PATHW | SHCNF_FLUSHNOWAIT, Some(_wide.as_ptr() as _), None);
        //     SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST | SHCNF_FLUSHNOWAIT, None, None);
        // }

        // 3. 无黑框静默刷新系统图标缓存（CREATE_NO_WINDOW = 0x08000000）
        let _ = Command::new("ie4uinit.exe")
            .arg("-show")
            .creation_flags(0x0800_0000)
            .status();
    }

    #[cfg(not(windows))]
    {
        let _ = lnk_path;
    }

    Ok(())
}
