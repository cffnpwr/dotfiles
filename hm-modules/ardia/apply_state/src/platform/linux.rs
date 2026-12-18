use std::path::PathBuf;
use std::time::Duration;
use std::{env, fs};

use anyhow::{Context as _, bail};

use crate::platform::StatePaths;

pub const IS_EXTENSION_SUPPORTED: bool = false;
pub const IS_QUIT_SUPPORTED: bool = false;

const PROC_DIR: &str = "/proc";
const EXECUTABLE_LINK_NAME: &str = "exe";
const EXECUTABLE_PATH_SUFFIX: &str = "ardia/chrome";
const CONFIG_HOME_VARIABLE: &str = "XDG_CONFIG_HOME";
const HOME_VARIABLE: &str = "HOME";

pub fn find_state_paths() -> anyhow::Result<StatePaths> {
    let config_home = match env::var_os(CONFIG_HOME_VARIABLE) {
        Some(config_home) if !config_home.is_empty() => PathBuf::from(config_home),
        _ => {
            let home = env::var_os(HOME_VARIABLE)
                .with_context(|| format!("environment variable `{HOME_VARIABLE}` is not set"))?;
            PathBuf::from(home).join(".config")
        }
    };
    let data_dir = config_home.join("ardia");
    Ok(StatePaths {
        session_file: data_dir.join("Default/Ardia/linux-session.json"),
        chromium_dir: data_dir,
    })
}

pub fn is_running() -> anyhow::Result<bool> {
    let entries = fs::read_dir(PROC_DIR).with_context(|| format!("failed to read `{PROC_DIR}`"))?;
    for entry in entries {
        let proc_dir = entry
            .with_context(|| format!("failed to read `{PROC_DIR}`"))?
            .path();
        // 他のユーザーのプロセスなど、実行ファイルを読み取れない項目は対象外
        let is_ardia = fs::read_link(proc_dir.join(EXECUTABLE_LINK_NAME))
            .is_ok_and(|exe| exe.ends_with(EXECUTABLE_PATH_SUFFIX));
        if is_ardia {
            return Ok(true);
        }
    }
    Ok(false)
}

pub fn quit(_timeout: Duration) -> anyhow::Result<bool> {
    bail!("quitting Ardia is not supported on Linux")
}

pub fn read_machine_id() -> anyhow::Result<String> {
    bail!("enabling extensions is not supported on Linux")
}
