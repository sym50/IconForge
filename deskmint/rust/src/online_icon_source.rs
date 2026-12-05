//! 零服务器「在线社区图标源」拉取与缓存模块
//! 默认预填静态图标源（用户可在设置页自由修改为任意兼容仓库），按需拉取 PNG 并本地缓存，不在安装包内打包第三方图稿。

use anyhow::{anyhow, Result};
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::path::{Path, PathBuf};

pub const DEFAULT_ICON_SOURCE_BASE: &str =
    "https://raw.githubusercontent.com/RANH-F/Smartisan-original-launcher/main/icons";

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IconSourceConfig {
    /// 主静态源（默认预填 Smartisan icons raw 地址，支持用户在设置里自定义）
    pub base_url: String,
    /// 可选加速镜像（如自建反代或 Gitee raw）
    pub mirror_url: Option<String>,
}

impl Default for IconSourceConfig {
    fn default() -> Self {
        Self {
            base_url: DEFAULT_ICON_SOURCE_BASE.to_string(),
            mirror_url: None,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct VariantsManifest {
    pub variants: HashMap<String, Vec<String>>,
}

/// 常用 Windows 桌面快捷方式名 -> Android 包名映射（自动命中锤子图标库 drawable/<pkg>.png）
pub fn resolve_package_alias(shortcut_name: &str) -> Option<&'static str> {
    let n = shortcut_name.trim().to_ascii_lowercase();
    const ALIASES: &[(&[&str], &str)] = &[
        (&["wechat", "微信"], "com.tencent.mm"),
        (&["qq", "tim"], "com.tencent.mobileqq"),
        (&["wecom", "wxwork", "企业微信"], "com.tencent.wework"),
        (&["dingtalk", "钉钉"], "com.alibaba.android.rimet"),
        (&["feishu", "lark", "飞书"], "com.ss.android.lark"),
        (&["cloudmusic", "netease", "网易云"], "com.netease.cloudmusic"),
        (&["qqmusic", "qq音乐"], "com.tencent.qqmusic"),
        (&["kugou", "酷狗"], "com.kugou.android"),
        (&["bilibili", "哔哩哔哩"], "tv.danmaku.bili"),
        (&["chrome", "google chrome"], "com.android.chrome"),
        (&["edge", "microsoft edge"], "com.microsoft.emmx"),
        (&["firefox"], "org.mozilla.firefox"),
        (&["telegram"], "org.telegram.messenger"),
        (&["discord"], "com.discord"),
        (&["spotify"], "com.spotify.music"),
        (&["steam"], "com.valvesoftware.android.steam.community"),
        (&["notion"], "notion.id"),
        (&["obsidian"], "md.obsidian"),
        (&["wps"], "cn.wps.moffice_eng"),
        (&["jianying", "capcut", "剪映"], "com.lemon.lv"),
        (&["thunder", "xunlei", "迅雷"], "com.xunlei.downloadprovider"),
        (&["baidunetdisk", "百度网盘"], "com.baidu.netdisk"),
        (&["quark", "夸克"], "com.quark.browser"),
        (&["yesplaymusic"], "com.smartisanos.music"),
    ];
    for (keys, pkg) in ALIASES {
        if keys.iter().any(|k| n.contains(k)) {
            return Some(pkg);
        }
    }
    None
}

pub fn build_candidate_urls(cfg: &IconSourceConfig, relative_path: &str) -> Vec<String> {
    let rel = relative_path.trim_start_matches('/');
    let mut urls = Vec::new();
    if let Some(m) = &cfg.mirror_url {
        if !m.trim().is_empty() {
            urls.push(format!("{}/{}", m.trim_end_matches('/'), rel));
        }
    }
    urls.push(format!("{}/{}", cfg.base_url.trim_end_matches('/'), rel));
    urls
}

/// 按需拉取 PNG 并写入本地持久缓存（仅全镜像明确 404 时才视作不存在，网络超时不污染缓存）
pub fn fetch_drawable_cached(
    cfg: &IconSourceConfig,
    filename: &str,
    cache_root: &Path,
) -> Result<PathBuf> {
    let cache_dir = cache_root.join("online_icon_cache_v1");
    let local = cache_dir.join(filename);
    if local.exists() {
        return Ok(local);
    }
    std::fs::create_dir_all(&cache_dir)?;

    let mut all_404 = true;
    for url in build_candidate_urls(cfg, &format!("drawable/{filename}")) {
        match reqwest::blocking::get(&url) {
            Ok(resp) if resp.status().is_success() => {
                let bytes = resp.bytes()?;
                std::fs::write(&local, &bytes)?;
                return Ok(local);
            }
            Ok(resp) if resp.status().as_u16() == 404 => {}
            _ => {
                all_404 = false;
            }
        }
    }
    if all_404 {
        Err(anyhow!("图标不存在 (404): {filename}"))
    } else {
        Err(anyhow!("网络请求失败（未写入 miss 缓存，可重试）: {filename}"))
    }
}
