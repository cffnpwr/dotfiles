mod file;
mod presence;
mod profile;
mod rows;
pub mod settings;
mod tab;
mod theme;
mod top_apps;
mod window;

use std::collections::BTreeMap;
use std::time::{SystemTime, UNIX_EPOCH};

use anyhow::Context as _;
use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

pub use crate::session::file::SessionFile;
use crate::session::profile::{DEFAULT_PROFILE_ID, Profile};
use crate::session::rows::Rows;
use crate::session::settings::{SavedSettings, SettingsMeta};
use crate::session::tab::Tab;
use crate::session::theme::ProfileTheme;
use crate::session::top_apps::ParkedPins;
use crate::session::window::Window;
use crate::spec::{DeclaredProfile, Spec};

const SUPPORTED_VERSION: u64 = 11;

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Session {
    version: u64,
    #[serde(default)]
    profiles: BTreeMap<String, Profile>,
    #[serde(default)]
    profile_order: Vec<String>,
    #[serde(default)]
    settings: SavedSettings,
    #[serde(default)]
    settings_meta: SettingsMeta,
    #[serde(default)]
    windows: Rows<Window>,
    #[serde(default)]
    tabs: Rows<Tab>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    parked_pins: Option<BTreeMap<String, ParkedPins>>,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

impl Default for Session {
    fn default() -> Self {
        Self {
            version: SUPPORTED_VERSION,
            profiles: BTreeMap::from([(DEFAULT_PROFILE_ID.to_owned(), Profile::default())]),
            profile_order: vec![DEFAULT_PROFILE_ID.to_owned()],
            settings: SavedSettings::default(),
            settings_meta: SettingsMeta::default(),
            windows: Rows::default(),
            tabs: Rows::default(),
            parked_pins: None,
            rest: Map::new(),
        }
    }
}

impl Session {
    fn apply(&mut self, spec: &Spec) -> anyhow::Result<()> {
        let now_ms = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .context("system clock is set before the UNIX epoch")?
            .as_millis();
        let now_ms = u64::try_from(now_ms).context("current time does not fit in 64 bits")?;
        self.apply_settings(&spec.session_settings);
        for (profile_id, declared) in &spec.profiles {
            self.apply_profile(profile_id, declared, now_ms);
            self.apply_top_apps(profile_id, &declared.top_apps);
        }
        Ok(())
    }

    fn apply_profile(&mut self, profile_id: &str, declared: &DeclaredProfile, now_ms: u64) {
        if !self.profiles.contains_key(profile_id) {
            self.profile_order.push(profile_id.to_owned());
        }
        let profiles = self.profiles.entry(profile_id.to_owned());
        let profile = profiles.or_insert_with(|| Profile::new(profile_id, declared.color, now_ms));
        profile.rename(&declared.name);
        profile.set_icon(declared.icon.clone());
        profile.choose_color(declared.color);
        if let Some(theme) = &declared.theme {
            profile.choose_theme(&ProfileTheme::from(theme));
        }
    }
}
