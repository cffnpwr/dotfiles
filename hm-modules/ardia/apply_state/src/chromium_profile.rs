use std::fs;
use std::path::{Path, PathBuf};

use anyhow::Context as _;

const DEFAULT_PROFILE_DIR_NAME: &str = "Default";
const PROFILE_DIR_NAME_PREFIX: &str = "Profile ";
const PREFERENCES_FILE_NAME: &str = "Preferences";
const SECURE_PREFERENCES_FILE_NAME: &str = "Secure Preferences";

pub struct ChromiumProfile {
    pub preferences_file: PathBuf,
    pub secure_preferences_file: PathBuf,
}

pub fn find_chromium_profiles(
    chromium_dir: impl AsRef<Path>,
) -> anyhow::Result<Vec<ChromiumProfile>> {
    let chromium_dir = chromium_dir.as_ref();
    if !chromium_dir.exists() {
        return Ok(Vec::new());
    }
    let mut profile_dirs = Vec::new();
    let entries = fs::read_dir(chromium_dir)
        .with_context(|| format!("failed to list `{}`", chromium_dir.display()))?;
    for entry in entries {
        let entry =
            entry.with_context(|| format!("failed to list `{}`", chromium_dir.display()))?;
        let name = entry.file_name();
        let is_profile_dir = name.to_str().is_some_and(|name| {
            name == DEFAULT_PROFILE_DIR_NAME || name.starts_with(PROFILE_DIR_NAME_PREFIX)
        });
        if is_profile_dir {
            profile_dirs.push(entry.path());
        }
    }
    profile_dirs.sort();
    let profiles = profile_dirs.iter().map(|profile_dir| ChromiumProfile {
        preferences_file: profile_dir.join(PREFERENCES_FILE_NAME),
        secure_preferences_file: profile_dir.join(SECURE_PREFERENCES_FILE_NAME),
    });
    Ok(profiles.collect())
}
