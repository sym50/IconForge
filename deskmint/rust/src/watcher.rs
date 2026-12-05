//! App 升级图标防重置守护（检测 .lnk 图标被安装包覆盖回原样，支持提醒或自动换回）

use anyhow::Result;
use serde::{Deserialize, Serialize};
use std::path::PathBuf;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GuardRule {
    pub shortcut_id: String,
    pub app_name: String,
    pub lnk_path: PathBuf,
    /// 用户之前通过 DeskMint 生成并应用的自定义 .ico 路径
    pub expected_icon_path: PathBuf,
    pub expected_icon_index: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ResetDetectedEvent {
    pub shortcut_id: String,
    pub app_name: String,
    pub lnk_path: PathBuf,
    pub actual_icon_location: String,
    pub auto_restored: bool,
}

/// 扫描所有已受保护的 .lnk，对比当前 IconLocation 与 expected_icon_path
pub fn scan_and_guard(rules: &[GuardRule], auto_restore: bool) -> Result<Vec<ResetDetectedEvent>> {
    let mut events = Vec::new();
    for rule in rules {
        // 1. 调用你现有的 lnk.rs 读取 rule.lnk_path 当前的 (icon_path, icon_index)
        // 2. 若 icon_path 与 rule.expected_icon_path 不一致（例如软件更新器重写了 .lnk 指向新版本 .exe）：
        //    - 如果 auto_restore == true：直接调用 shell.rs 重写 .lnk 的 IconLocation 为 expected_icon_path 并刷新图标缓存
        //    - 无论是否自动恢复，都发送 Windows Toast 通知并向 Flutter 推送 ResetDetectedEvent
        let _ = (rule, auto_restore);
    }
    Ok(events)
}
