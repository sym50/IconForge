//! DeskMint 轻量命令行参数解析（方便进阶用户联动 PowerToys / AutoDarkMode / 脚本）

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum CliAction {
    LaunchGui { minimized: bool },
    ApplyTheme { dark: bool },
    SyncGuardOnce,
    RestoreAll,
}

pub fn parse_cli(args: &[String]) -> CliAction {
    let mut iter = args.iter().skip(1);
    while let Some(arg) = iter.next() {
        match arg.as_str() {
            "--minimized" => return CliAction::LaunchGui { minimized: true },
            "--sync-guard" => return CliAction::SyncGuardOnce,
            "--restore-all" => return CliAction::RestoreAll,
            "--apply-theme" => {
                let mode = iter.next().map(|s| s.as_str()).unwrap_or("dark");
                return CliAction::ApplyTheme { dark: !mode.eq_ignore_ascii_case("light") };
            }
            _ => {}
        }
    }
    CliAction::LaunchGui { minimized: false }
}
