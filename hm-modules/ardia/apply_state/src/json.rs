use std::ffi::OsString;
use std::fs::{self, Permissions};
use std::io::ErrorKind;
use std::os::unix::fs::PermissionsExt as _;
use std::path::{Path, PathBuf};

use anyhow::Context as _;
use log::info;
use serde::Serialize;
use serde::de::DeserializeOwned;

const TMP_FILE_SUFFIX: &str = ".hm-tmp";
const NEW_FILE_MODE: u32 = 0o600;

pub fn read_json<T: DeserializeOwned>(path: impl AsRef<Path>) -> anyhow::Result<T> {
    let path = path.as_ref();
    let text =
        fs::read_to_string(path).with_context(|| format!("failed to read `{}`", path.display()))?;
    serde_json::from_str(&text).with_context(|| format!("failed to parse `{}`", path.display()))
}

pub fn write_json(path: impl AsRef<Path>, document: &impl Serialize) -> anyhow::Result<()> {
    let path = path.as_ref();
    let perms = match fs::metadata(path) {
        Ok(metadata) => metadata.permissions(),
        Err(error) if error.kind() == ErrorKind::NotFound => {
            if let Some(parent) = path.parent() {
                fs::create_dir_all(parent)
                    .with_context(|| format!("failed to create `{}`", parent.display()))?;
            }
            Permissions::from_mode(NEW_FILE_MODE)
        }
        Err(error) => {
            return Err(error)
                .with_context(|| format!("failed to read metadata of `{}`", path.display()));
        }
    };

    let mut tmp_name = OsString::from(path);
    tmp_name.push(TMP_FILE_SUFFIX);
    let tmp_path = PathBuf::from(tmp_name);
    let text = serde_json::to_string(document)?;
    fs::write(&tmp_path, text)
        .with_context(|| format!("failed to write `{}`", tmp_path.display()))?;
    fs::set_permissions(&tmp_path, perms)
        .with_context(|| format!("failed to set permissions of `{}`", tmp_path.display()))?;
    fs::rename(&tmp_path, path)
        .with_context(|| format!("failed to replace `{}`", path.display()))?;
    info!("updated {}", path.display());
    Ok(())
}
