use std::collections::BTreeMap;
use std::path::Path;

use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::json::read_json;

pub struct SpecPaths<'a> {
    pub session_settings: &'a Path,
    pub undeclared_setting_defaults: &'a Path,
    pub profiles: &'a Path,
    pub preferences: &'a Path,
    pub extensions: &'a Path,
}

pub struct Spec {
    pub session_settings: Map<String, Value>,
    pub undeclared_setting_defaults: Map<String, Value>,
    pub profiles: BTreeMap<String, DeclaredProfile>,
    pub preferences: Map<String, Value>,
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
