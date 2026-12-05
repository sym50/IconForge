#[cfg(windows)]
#[path = "../../../src/lnk.rs"]
#[allow(dead_code)]
mod lnk;

#[cfg(not(frb_expand))]
mod frb_generated;
pub mod shortcut_scan;
