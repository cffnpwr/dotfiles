use std::fs;
use std::path::Path;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use anyhow::{Context as _, ensure};
use log::warn;

use crate::extension::{enable_extensions, sync_definitions};
use crate::platform;
use crate::preference::update_preferences;
use crate::session::update_session;
use crate::spec::Spec;

const QUIT_TIMEOUT: Duration = Duration::from_secs(30);
const DEFAULT_PROFILE_DIR_NAME: &str = "Default";
const PROFILE_DIR_NAME_PREFIX: &str = "Profile ";
const PREFERENCES_FILE_NAME: &str = "Preferences";
const SECURE_PREFERENCES_FILE_NAME: &str = "Secure Preferences";

pub fn apply(spec: &Spec, quits_running: bool) -> anyhow::Result<()> {
    ensure!(
        platform::IS_EXTENSION_SUPPORTED || spec.extensions.is_empty(),
        "extensions are not supported on this operating system"
    );
    ensure!(
        platform::IS_QUIT_SUPPORTED || !quits_running,
        "quitting Ardia is not supported on this operating system"
    );
    let paths = platform::find_state_paths()?;

    sync_definitions(&paths.chromium_dir, &spec.extensions)?;
    if platform::is_running()? {
        if !quits_running {
            warn!("Ardia is running; saved state is left unchanged until the next activation");
            return Ok(());
        }
        if !platform::quit(QUIT_TIMEOUT)? {
            warn!(
                "Ardia did not quit within {} seconds; saved state is left unchanged",
                QUIT_TIMEOUT.as_secs()
            );
            return Ok(());
        }
    }

    let now_ms = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .context("system clock is set before the UNIX epoch")?
        .as_millis();
    let now_ms = u64::try_from(now_ms).context("current time does not fit in 64 bits")?;
    update_session(&paths.session_file, spec, now_ms)?;
    update_chromium(&paths.chromium_dir, spec)
}

fn update_chromium(chromium_dir: &Path, spec: &Spec) -> anyhow::Result<()> {
    if !chromium_dir.exists() {
        return Ok(());
    }
    let extensions = spec.extensions.iter();
    let enabled_ext_ids: Vec<&str> = extensions
        .filter(|ext| ext.is_enabled)
        .map(|ext| ext.id.as_str())
        .collect();
    let machine_id = if enabled_ext_ids.is_empty() {
        None
    } else {
        Some(platform::read_machine_id()?)
    };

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

    for profile_dir in profile_dirs {
        update_preferences(profile_dir.join(PREFERENCES_FILE_NAME), &spec.preferences)?;
        if let Some(machine_id) = &machine_id {
            enable_extensions(
                profile_dir.join(SECURE_PREFERENCES_FILE_NAME),
                machine_id,
                enabled_ext_ids.iter().copied(),
            )?;
        }
    }
    Ok(())
}
