use anyhow::Result;

pub struct ShortcutDto {
    pub name: String,
    pub folder: String,
    pub lnk_path: String,
    pub is_customized: bool,
    pub is_broken: bool,
    pub preview_png: Vec<u8>,
}

// FRB runs ordinary Rust functions on its worker pool. The scanner can use
// the thread's COM apartment without blocking the Flutter UI isolate.
pub fn scan_shortcuts(folders: Vec<String>) -> Result<Vec<ShortcutDto>> {
    #[cfg(not(windows))]
    {
        let _ = folders;
        anyhow::bail!("Shortcut scanning requires Windows")
    }
    #[cfg(windows)]
    {
        use crate::lnk;
        use std::collections::HashSet;
        use std::path::{Component, Path, PathBuf, Prefix};

        fn local_path(value: &str) -> bool {
            let path = Path::new(value);
            path.is_absolute()
                && matches!(
                    path.components().next(),
                    Some(Component::Prefix(prefix))
                        if matches!(prefix.kind(), Prefix::Disk(_) | Prefix::VerbatimDisk(_))
                )
        }

        let mut roots: Vec<_> = lnk::known_folders()
            .into_iter()
            .map(|(label, path)| {
                if label.starts_with("开始菜单") {
                    ("开始菜单", path, true)
                } else {
                    ("桌面", path, false)
                }
            })
            .collect();
        if let Some(app_data) = std::env::var_os("APPDATA") {
            roots.push((
                "任务栏",
                PathBuf::from(app_data)
                    .join(r"Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"),
                false,
            ));
        }
        roots.extend(
            folders
                .into_iter()
                .map(|folder| ("文件夹", PathBuf::from(folder), false)),
        );

        let mut seen = HashSet::new();
        let mut shortcuts = Vec::new();
        for (category, path, recursive) in roots {
            let links = if recursive {
                lnk::enumerate_recursive(&path)
            } else {
                lnk::enumerate(&path)
            };
            for link in links {
                if !seen.insert((category, lnk::path_key(&link.path))) {
                    continue;
                }
                // Leave remote or shell targets unprobed. Creating the preview
                // must not resolve or launch the target as Explorer would.
                let target_is_local = local_path(&link.target);
                let is_broken = link.kind == "broken"
                    || (target_is_local && matches!(Path::new(&link.target).try_exists(), Ok(false)));
                let preview_png = if !link.icon_path.is_empty() && local_path(&link.icon_path) {
                    lnk::extract_icon_png(&link.icon_path, link.icon_index, 48)
                } else {
                    None
                }
                .or_else(|| {
                    if target_is_local && !is_broken {
                        lnk::extract_icon_png(&link.target, 0, 48)
                    } else {
                        None
                    }
                })
                .unwrap_or_default();
                let is_customized = !link.icon_path.is_empty()
                    && (lnk::path_key(&link.icon_path) != lnk::path_key(&link.target)
                        || link.icon_index != 0);
                shortcuts.push(ShortcutDto {
                    name: link.name,
                    folder: category.to_owned(),
                    lnk_path: link.path,
                    is_customized,
                    is_broken,
                    preview_png,
                });
            }
        }

        shortcuts.sort_by_cached_key(|item| {
            (item.name.to_lowercase(), item.folder.clone(), lnk::path_key(&item.lnk_path))
        });
        Ok(shortcuts)
    }
}
