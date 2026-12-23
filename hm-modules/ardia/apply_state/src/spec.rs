pub mod preferences;
pub mod session_settings;
pub mod theme;

use std::collections::BTreeMap;
use std::path::Path;

use serde::{Deserialize, Serialize};

use crate::json::read_json;
use crate::session::settings::SavedSettings;
use crate::spec::preferences::Preferences;
use crate::spec::session_settings::SessionSettings;
use crate::spec::theme::DeclaredTheme;

pub struct SpecPaths<'a> {
    pub session_settings: &'a Path,
    pub undeclared_setting_defaults: &'a Path,
    pub profiles: &'a Path,
    pub preferences: &'a Path,
    pub extensions: &'a Path,
}

pub struct Spec {
    pub session_settings: SessionSettings,
    pub undeclared_setting_defaults: SavedSettings,
    pub profiles: BTreeMap<String, DeclaredProfile>,
    pub preferences: Preferences,
    pub extensions: Vec<String>,
}

impl Spec {
    pub fn read(paths: &SpecPaths) -> anyhow::Result<Self> {
        Ok(Self {
            session_settings: read_json(paths.session_settings)?,
            undeclared_setting_defaults: read_json(paths.undeclared_setting_defaults)?,
            profiles: read_json(paths.profiles)?,
            preferences: read_json(paths.preferences)?,
            extensions: read_json(paths.extensions)?,
        })
    }
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct DeclaredProfile {
    pub name: String,
    pub color: ProfileColor,
    pub theme: Option<DeclaredTheme>,
    pub icon: Option<String>,
    pub top_apps: Vec<String>,
}

#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Deserialize, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum ProfileColor {
    Plum,
    Blue,
    Purple,
    Pink,
    Red,
    Orange,
    Yellow,
    Green,
    Neutral,
}
