//! 智能去白边 + Alpha 透明轮廓防双底板检测 + 拟物柔和物理投影
//! 参考 Smartisan v1.6.0：若原图本身为不规则透明图或成品圆角图，自动跳过底板并加柔和投影。

use image::{DynamicImage, GenericImageView, Rgba, RgbaImage};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum IconShapeKind {
    /// 原图四角透明（如锤子拟物 PNG / macOS 成品圆角图）：免底板，直接保留轮廓 + 软投影
    TransparentFreeform,
    /// 原图为实心直角方块或带白底：自动去白边并套超椭圆底板
    SolidSquare,
}

/// 检测图片四角 12% 区域的透明像素占比，无感判断是否需要底板（杜绝框中框双底板）
pub fn analyze_alpha_shape(src: &DynamicImage) -> IconShapeKind {
    let rgba = src.to_rgba8();
    let (w, h) = rgba.dimensions();
    if w < 16 || h < 16 {
        return IconShapeKind::SolidSquare;
    }
    let corner = ((w.min(h) as f32) * 0.12).max(2.0) as u32;
    let boxes = [
        (0, 0),
        (w - corner, 0),
        (0, h - corner),
        (w - corner, h - corner),
    ];
    let mut transparent = 0u64;
    let mut total = 0u64;
    for (bx, by) in boxes {
        for y in by..(by + corner) {
            for x in bx..(bx + corner) {
                total += 1;
                if rgba.get_pixel(x, y)[3] < 24 {
                    transparent += 1;
                }
            }
        }
    }
    if total > 0 && (transparent as f32 / total as f32) >= 0.45 {
        IconShapeKind::TransparentFreeform
    } else {
        IconShapeKind::SolidSquare
    }
}

/// 自动裁切透明或近白纯色外框，并按目标视觉占比居中填充到正方形画布
pub fn auto_trim_and_center(src: &DynamicImage, canvas_size: u32, visual_fill_ratio: f32) -> RgbaImage {
    let rgba = src.to_rgba8();
    let (w, h) = rgba.dimensions();
    let (mut min_x, mut min_y, mut max_x, mut max_y) = (w, h, 0u32, 0u32);

    for y in 0..h {
        for x in 0..w {
            let Rgba([r, g, b, a]) = *rgba.get_pixel(x, y);
            let is_empty = a < 18 || (r > 246 && g > 246 && b > 246 && a > 240);
            if !is_empty {
                if x < min_x { min_x = x; }
                if y < min_y { min_y = y; }
                if x > max_x { max_x = x; }
                if y > max_y { max_y = y; }
            }
        }
    }

    let cropped = if min_x <= max_x && min_y <= max_y {
        src.crop_imm(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
    } else {
        src.clone()
    };

    let target_inner = ((canvas_size as f32) * visual_fill_ratio.clamp(0.5, 0.92)).round() as u32;
    let resized = cropped.resize(target_inner, target_inner, image::imageops::FilterType::Lanczos3).to_rgba8();

    let mut out = RgbaImage::from_pixel(canvas_size, canvas_size, Rgba([0, 0, 0, 0]));
    let off_x = (canvas_size - resized.width()) / 2;
    let off_y = (canvas_size - resized.height()) / 2;
    image::imageops::overlay(&mut out, &resized, off_x as i64, off_y as i64);
    out
}

/// 为透明不规则轮廓叠一层柔和物理投影（增强浅色/杂色壁纸上的立体悬浮感）
pub fn apply_soft_drop_shadow(fg: &RgbaImage, offset_y: i32, shadow_alpha: f32) -> RgbaImage {
    let (w, h) = fg.dimensions();
    let mut shadow_mask = RgbaImage::from_pixel(w, h, Rgba([0, 0, 0, 0]));
    for y in 0..h {
        for x in 0..w {
            let a = fg.get_pixel(x, y)[3];
            if a > 0 {
                let ny = (y as i32 + offset_y).clamp(0, (h - 1) as i32) as u32;
                let sa = ((a as f32) * shadow_alpha.clamp(0.05, 0.45)).round() as u8;
                shadow_mask.put_pixel(x, ny, Rgba([0, 0, 0, sa]));
            }
        }
    }
    let mut blurred = image::imageops::blur(&shadow_mask, (w as f32 * 0.025).max(2.0));
    image::imageops::overlay(&mut blurred, fg, 0, 0);
    blurred
}
