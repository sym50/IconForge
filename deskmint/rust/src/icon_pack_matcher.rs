//! 本地图标包目录双层智能匹配（精确匹配优先 -> 包含匹配兜底）
//! 原生兼容 .ico / .png / .svg / .webp / .bmp / .tiff / .exe

use std::path::{Path, PathBuf};

const SUPPORTED_EXTS: &[&str] = &["ico", "png", "svg", "webp", "bmp", "tiff", "exe"];

#[derive(Debug, Clone)]
pub struct PackMatchResult {
    pub shortcut_name: String,
    pub matched_icon_path: PathBuf,
    pub exact_match: bool,
}

pub fn match_icon_pack(shortcut_names: &[String], pack_dir: &Path) -> Vec<PackMatchResult> {
    let Ok(rd) = std::fs::read_dir(pack_dir) else { return vec![] };
    let mut candidates: Vec<(String, PathBuf)> = Vec::new();
    for entry in rd.flatten() {
        let p = entry.path();
        if !p.is_file() { continue; }
        let ext_ok = p.extension()
            .and_then(|e| e.to_str())
            .map(|s| SUPPORTED_EXTS.contains(&s.to_ascii_lowercase().as_str()))
            .unwrap_or(false);
        if ext_ok {
            if let Some(stem) = p.file_stem().and_then(|s| s.to_str()) {
                candidates.push((stem.to_ascii_lowercase(), p));
            }
        }
    }

    let mut out = Vec::new();
    for name in shortcut_names {
        let key = name.to_ascii_lowercase();
        // 第一层：精确匹配
        if let Some((_, path)) = candidates.iter().find(|(stem, _)| stem == &key) {
            out.push(PackMatchResult { shortcut_name: name.clone(), matched_icon_path: path.clone(), exact_match: true });
            continue;
        }
        // 第二层：双向包含匹配
        if let Some((_, path)) = candidates.iter().find(|(stem, _)| stem.contains(&key) || key.contains(stem.as_str())) {
            out.push(PackMatchResult { shortcut_name: name.clone(), matched_icon_path: path.clone(), exact_match: false });
        }
    }
    out
}
