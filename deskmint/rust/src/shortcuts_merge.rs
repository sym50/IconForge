//! 合并扫描「个人 + 公共」桌面与开始菜单快捷方式
//! UI 侧统一归类为「桌面」「开始菜单」「其他文件夹」，内部保留 scope 便于快照与写回。

use anyhow::Result;
use serde::{Deserialize, Serialize};
use std::collections::HashSet;
use std::path::PathBuf;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum ShortcutCategory {
    Desktop,
    Taskbar,
    StartMenu,
    CustomFolder,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum ShortcutScope {
    User,
    Public,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MergedShortcutEntry {
    pub name: String,
    pub lnk_path: PathBuf,
    pub category: ShortcutCategory,
    pub scope: ShortcutScope,
}

/// 返回待扫描目录列表：个人与公共自动合并到同一逻辑分类
pub fn merged_scan_roots(extra_folders: &[PathBuf]) -> Vec<(PathBuf, ShortcutCategory, ShortcutScope)> {
    let mut roots = Vec::new();
    if let Ok(user_profile) = std::env::var("USERPROFILE") {
        roots.push((PathBuf::from(&user_profile).join("Desktop"), ShortcutCategory::Desktop, ShortcutScope::User));
    }
    if let Ok(public_dir) = std::env::var("PUBLIC") {
        roots.push((PathBuf::from(&public_dir).join("Desktop"), ShortcutCategory::Desktop, ShortcutScope::Public));
    }
    if let Ok(appdata) = std::env::var("APPDATA") {
        roots.push((
            PathBuf::from(&appdata).join(r"Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"),
            ShortcutCategory::Taskbar,
            ShortcutScope::User,
        ));
        roots.push((
            PathBuf::from(&appdata).join(r"Microsoft\Windows\Start Menu\Programs"),
            ShortcutCategory::StartMenu,
            ShortcutScope::User,
        ));
    }
    if let Ok(program_data) = std::env::var("PROGRAMDATA") {
        roots.push((
            PathBuf::from(&program_data).join(r"Microsoft\Windows\Start Menu\Programs"),
            ShortcutCategory::StartMenu,
            ShortcutScope::Public,
        ));
    }
    for dir in extra_folders {
        roots.push((dir.clone(), ShortcutCategory::CustomFolder, ShortcutScope::User));
    }
    roots
}

/// 合并并按 (category, lowercase_name) 去重，优先保留用户目录条目
pub fn scan_merged_shortcuts(extra_folders: &[PathBuf]) -> Result<Vec<MergedShortcutEntry>> {
    let mut seen = HashSet::new();
    let mut out = Vec::new();
    for (dir, category, scope) in merged_scan_roots(extra_folders) {
        if !dir.exists() {
            continue;
        }
        collect_lnk_recursive(&dir, category, scope, &mut seen, &mut out);
    }
    out.sort_by(|a, b| a.name.to_lowercase().cmp(&b.name.to_lowercase()));
    Ok(out)
}

fn collect_lnk_recursive(
    dir: &PathBuf,
    category: ShortcutCategory,
    scope: ShortcutScope,
    seen: &mut HashSet<(u8, String)>,
    out: &mut Vec<MergedShortcutEntry>,
) {
    let Ok(rd) = std::fs::read_dir(dir) else { return };
    for entry in rd.flatten() {
        let p = entry.path();
        if p.is_dir() {
            // 开始菜单支持递归子目录；桌面只扫顶层
            if category == ShortcutCategory::StartMenu {
                collect_lnk_recursive(&p, category, scope, seen, out);
            }
            continue;
        }
        if p.extension().and_then(|e| e.to_str()).map(|s| s.eq_ignore_ascii_case("lnk")).unwrap_or(false) {
            let name = p.file_stem().and_then(|s| s.to_str()).unwrap_or_default().to_string();
            let key = (category as u8, name.to_lowercase());
            if seen.insert(key) {
                out.push(MergedShortcutEntry { name, lnk_path: p, category, scope });
            }
        }
    }
}
