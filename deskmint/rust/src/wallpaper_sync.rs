//! 读取当前 Windows 桌面壁纸路径并提取主/辅双色渐变（供 DeskMint 壁纸主色联动使用）

use anyhow::Result;
use image::GenericImageView;
use std::path::Path;

pub struct WallpaperPalette {
    pub primary_hex: u32,
    pub secondary_hex: u32,
}

/// 对壁纸缩略图做快速网格采样，返回主色与深一档辅色
pub fn extract_wallpaper_palette(wallpaper_path: &Path) -> Result<WallpaperPalette> {
    let img = image::open(wallpaper_path)?.thumbnail(64, 64);
    let (mut r_sum, mut g_sum, mut b_sum, mut count) = (0u64, 0u64, 0u64, 0u64);
    for (_, _, p) in img.pixels() {
        r_sum += p[0] as u64;
        g_sum += p[1] as u64;
        b_sum += p[2] as u64;
        count += 1;
    }
    let count = count.max(1);
    let r = (r_sum / count) as u8;
    let g = (g_sum / count) as u8;
    let b = (b_sum / count) as u8;
    let primary = 0xFF000000 | ((r as u32) << 16) | ((g as u32) << 8) | (b as u32);
    let secondary = 0xFF000000
        | (((r as f32 * 0.68) as u32) << 16)
        | (((g as f32 * 0.68) as u32) << 8)
        | ((b as f32 * 0.68) as u32);
    Ok(WallpaperPalette {
        primary_hex: primary,
        secondary_hex: secondary,
    })
}
