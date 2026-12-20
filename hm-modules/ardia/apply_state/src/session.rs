mod closed;
mod declared_pin;
mod layout;
mod parked_pins;
mod pins;
mod presence;
mod profile;
mod rows;
mod settings;
mod tab;
pub mod theme;
mod window;

use std::collections::BTreeMap;
use std::fs;
use std::io::ErrorKind;
use std::path::Path;

use anyhow::Context as _;
use log::warn;
use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::json::write_json;
use crate::session::closed::{ClosedTab, ClosedTabList};
use crate::session::declared_pin::DeclaredPin;
use crate::session::layout::{SplitView, TabGroup};
use crate::session::parked_pins::ParkedPins;
use crate::session::presence::Presence;
use crate::session::profile::{DEFAULT_PROFILE_ID, Profile};
use crate::session::rows::Rows;
use crate::session::settings::SettingsMeta;
use crate::session::tab::Tab;
use crate::session::theme::ProfileTheme;
use crate::session::window::Window;
use crate::spec::{DeclaredProfile, Spec};

const SUPPORTED_VERSION: u64 = 11;

#[derive(Deserialize)]
struct VersionedDocument {
    version: u64,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Session {
    version: u64,
    #[serde(default)]
    profiles: BTreeMap<String, Profile>,
    #[serde(default)]
    profile_order: Vec<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    orphaned_profile_data: Option<Vec<String>>,
    #[serde(default)]
    settings: Map<String, Value>,
    #[serde(default)]
    settings_meta: SettingsMeta,
    #[serde(default)]
    windows: Rows<Window>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    window_order: Option<Vec<String>>,
    #[serde(default, skip_serializing_if = "Presence::is_absent")]
    focused_window_id: Presence<String>,
    #[serde(default, skip_serializing_if = "Presence::is_absent")]
    last_profile_id: Presence<String>,
    #[serde(default)]
    tabs: Rows<Tab>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    groups: Option<Rows<TabGroup>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    splits: Option<Rows<SplitView>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    closed_tabs: Option<Vec<ClosedTab>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    closed_windows: Option<Vec<ClosedTabList>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    parked_pins: Option<BTreeMap<String, ParkedPins>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pin_choices: Option<Map<String, Value>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pin_sync: Option<Map<String, Value>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    top_apps_merged: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    closed_groups: Option<Vec<ClosedTabList>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    deleted_groups: Option<Vec<ClosedTabList>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    cleaned_tabs: Option<Vec<ClosedTab>>,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

impl Default for Session {
    fn default() -> Self {
        Self {
            version: SUPPORTED_VERSION,
            profiles: BTreeMap::from([(DEFAULT_PROFILE_ID.to_owned(), Profile::default())]),
            profile_order: vec![DEFAULT_PROFILE_ID.to_owned()],
            orphaned_profile_data: None,
            settings: Map::new(),
            settings_meta: SettingsMeta::default(),
            windows: Rows::default(),
            window_order: None,
            focused_window_id: Presence::Absent,
            last_profile_id: Presence::Absent,
            tabs: Rows::default(),
            groups: None,
            splits: None,
            closed_tabs: None,
            closed_windows: None,
            parked_pins: None,
            pin_choices: None,
            pin_sync: None,
            top_apps_merged: None,
            closed_groups: None,
            deleted_groups: None,
            cleaned_tabs: None,
            rest: Map::new(),
        }
    }
}

impl Session {
    fn read(path: &Path) -> anyhow::Result<Option<Self>> {
        let text = match fs::read_to_string(path) {
            Ok(text) => text,
            // Ardiaはファイルが無い場合と同じ内容で初期化するため、既定の内容から作成
            Err(error) if error.kind() == ErrorKind::NotFound => return Ok(Some(Self::default())),
            Err(error) => {
                return Err(error).with_context(|| format!("failed to read `{}`", path.display()));
            }
        };
        let is_supported = serde_json::from_str::<VersionedDocument>(&text)
            .is_ok_and(|document| document.version == SUPPORTED_VERSION);
        if !is_supported {
            warn!(
                "{} is not version {SUPPORTED_VERSION}, the only supported version; the file is left unchanged",
                path.display()
            );
            return Ok(None);
        }
        match serde_json::from_str(&text) {
            Ok(session) => Ok(Some(session)),
            Err(error) => {
                warn!(
                    "{} has an unexpected structure ({error}); the file is left unchanged",
                    path.display()
                );
                Ok(None)
            }
        }
    }

    fn apply(&mut self, spec: &Spec, now_ms: u64) {
        self.settings.extend(spec.session_settings.clone());
        self.settings_meta.choose(spec.session_settings.keys());
        for (profile_id, declared) in &spec.profiles {
            self.apply_profile(profile_id, declared, now_ms);
            let top_apps = declared.top_apps.iter();
            let pinned_tabs = declared.pinned_tabs.iter();
            let pins: Vec<DeclaredPin> = top_apps
                .map(|url| DeclaredPin::top_app(profile_id, url))
                .chain(pinned_tabs.map(|url| DeclaredPin::pinned_tab(profile_id, url)))
                .collect();
            self.pin(profile_id, &pins, now_ms);
        }
    }

    fn apply_profile(&mut self, profile_id: &str, declared: &DeclaredProfile, now_ms: u64) {
        if !self.profiles.contains_key(profile_id) {
            self.profile_order.push(profile_id.to_owned());
        }
        let profiles = self.profiles.entry(profile_id.to_owned());
        let profile = profiles.or_insert_with(|| Profile::new(profile_id, declared.color, now_ms));
        profile.rename(&declared.name);
        profile.set_icon(declared.icon.clone());
        match &declared.theme {
            Some(theme) => profile.set_theme(declared.color, ProfileTheme::from(theme)),
            None => profile.choose_color(declared.color),
        }
    }
}

pub fn update_session(path: impl AsRef<Path>, spec: &Spec, now_ms: u64) -> anyhow::Result<()> {
    let path = path.as_ref();
    let Some(original) = Session::read(path)? else {
        return Ok(());
    };
    let mut session = original.clone();
    session.apply(spec, now_ms);
    if session == original {
        return Ok(());
    }
    write_json(path, &session)
}
