mod saved_preferences;

use std::path::PathBuf;

use crate::json::{read_json, write_json};
use crate::preference::saved_preferences::SavedPreferences;
use crate::setting::Setting;
use crate::spec::Spec;

pub struct PreferencesFile {
    path: PathBuf,
    prefs: SavedPreferences,
}

impl PreferencesFile {
    pub fn read(path: impl Into<PathBuf>) -> anyhow::Result<Option<Self>> {
        let path = path.into();
        if !path.exists() {
            return Ok(None);
        }
        let prefs = read_json(&path)?;
        Ok(Some(Self { path, prefs }))
    }
}

impl Setting for PreferencesFile {
    fn has_diff(&self, spec: &Spec) -> anyhow::Result<bool> {
        let mut declared = self.prefs.clone();
        declared.apply(spec);
        Ok(self.prefs != declared)
    }

    fn reload(&mut self) -> anyhow::Result<()> {
        self.prefs = read_json(&self.path)?;
        Ok(())
    }

    fn apply(&mut self, spec: &Spec) -> anyhow::Result<()> {
        self.prefs.apply(spec);
        Ok(())
    }

    fn write(&self) -> anyhow::Result<()> {
        write_json(&self.path, &self.prefs)
    }
}
