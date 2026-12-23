mod saved_preferences;

use std::path::Path;

use crate::json::{read_json, write_json};
use crate::preference::saved_preferences::SavedPreferences;
use crate::spec::preferences::Preferences;

pub fn update_preferences(
    path: impl AsRef<Path>,
    declared_prefs: &Preferences,
) -> anyhow::Result<()> {
    let path = path.as_ref();
    if !path.exists() {
        return Ok(());
    }
    let original: SavedPreferences = read_json(path)?;
    let mut prefs = original.clone();
    prefs.apply(declared_prefs);
    if prefs == original {
        return Ok(());
    }
    write_json(path, &prefs)
}
