use crate::chromium_profile::find_chromium_profiles;
use crate::extension::{ExtensionDefinitions, SecurePreferencesFile};
use crate::platform::{self, StatePaths};
use crate::preference::PreferencesFile;
use crate::session::SessionFile;
use crate::spec::Spec;

pub trait Setting {
    fn warn_unapplicable(&self, _spec: &Spec) -> anyhow::Result<()> {
        Ok(())
    }

    fn has_diff(&self, spec: &Spec) -> anyhow::Result<bool>;

    fn reload(&mut self) -> anyhow::Result<()>;

    fn apply(&mut self, spec: &Spec) -> anyhow::Result<()>;

    fn write(&self) -> anyhow::Result<()>;
}

pub fn read_settings(paths: &StatePaths) -> anyhow::Result<Vec<Box<dyn Setting>>> {
    let mut settings: Vec<Box<dyn Setting>> = Vec::new();
    if let Some(session) = SessionFile::read(&paths.session_file)? {
        settings.push(Box::new(session));
    }
    settings.push(Box::new(ExtensionDefinitions::read(&paths.chromium_dir)?));
    for profile in find_chromium_profiles(&paths.chromium_dir)? {
        if let Some(prefs) = PreferencesFile::read(profile.preferences_file)? {
            settings.push(Box::new(prefs));
        }
        if platform::IS_EXTENSION_SUPPORTED
            && let Some(prefs) = SecurePreferencesFile::read(profile.secure_preferences_file)?
        {
            settings.push(Box::new(prefs));
        }
    }
    Ok(settings)
}
