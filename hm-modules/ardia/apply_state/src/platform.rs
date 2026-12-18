#[cfg(target_os = "linux")]
mod linux;
#[cfg(target_os = "macos")]
mod macos;

use std::path::PathBuf;

#[cfg(target_os = "linux")]
pub use crate::platform::linux::{
    IS_EXTENSION_SUPPORTED,
    IS_QUIT_SUPPORTED,
    find_state_paths,
    is_running,
    quit,
    read_machine_id,
};
#[cfg(target_os = "macos")]
pub use crate::platform::macos::{
    IS_EXTENSION_SUPPORTED,
    IS_QUIT_SUPPORTED,
    find_state_paths,
    is_running,
    quit,
    read_machine_id,
};

pub struct StatePaths {
    pub session_file: PathBuf,
    pub chromium_dir: PathBuf,
}
