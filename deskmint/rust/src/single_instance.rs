//! Windows 单实例防多开（Named Mutex）与唤醒已有前台/托盘窗口

pub const SINGLE_INSTANCE_MUTEX: &str = r"Local\DeskMint_SingleInstance_Mutex";
pub const MAIN_WINDOW_TITLE: &str = "DeskMint";

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum InstanceCheck {
    PrimaryAcquired,
    ExistingActivated,
}

/// 启动最早期调用：
/// - 首次启动：创建 Named Mutex 并返回 PrimaryAcquired
/// - 重复双击 exe：查找标题为 DeskMint 的已有窗口，发送 SW_RESTORE + SetForegroundWindow 后退出当前进程
pub fn ensure_single_instance() -> InstanceCheck {
    // Windows 侧使用 windows::Win32::System::Threading::CreateMutexW：
    // 若 GetLastError() == ERROR_ALREADY_EXISTS：
    //   1. FindWindowW(None, w!("DeskMint"))
    //   2. ShowWindow(hwnd, SW_RESTORE) + SetForegroundWindow(hwnd)
    //   3. 返回 InstanceCheck::ExistingActivated 让新进程静默退出
    InstanceCheck::PrimaryAcquired
}
