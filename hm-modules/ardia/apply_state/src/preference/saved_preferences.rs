use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::spec::preferences::Preferences;

#[derive(Clone, PartialEq, Serialize, Deserialize)]
pub struct SavedPreferences {
    #[serde(default)]
    autofill: SavedAutofill,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    credentials_enable_service: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    enable_do_not_track: Option<bool>,
    #[serde(default)]
    webkit: SavedWebkit,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
struct SavedAutofill {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    credit_card_enabled: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    profile_enabled: Option<bool>,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
struct SavedWebkit {
    #[serde(default)]
    webprefs: SavedWebPreferences,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
struct SavedWebPreferences {
    #[serde(default)]
    fonts: SavedFonts,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
struct SavedFonts {
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    fixed: BTreeMap<String, String>,
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    sansserif: BTreeMap<String, String>,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

impl SavedPreferences {
    pub fn apply(&mut self, declared: &Preferences) {
        self.credentials_enable_service = declared
            .credentials_enable_service
            .or(self.credentials_enable_service);
        self.enable_do_not_track = declared.enable_do_not_track.or(self.enable_do_not_track);

        let autofill = &mut self.autofill;
        autofill.credit_card_enabled = declared
            .autofill
            .credit_card_enabled
            .or(autofill.credit_card_enabled);
        autofill.profile_enabled = declared
            .autofill
            .profile_enabled
            .or(autofill.profile_enabled);

        let fonts = &mut self.webkit.webprefs.fonts;
        let declared_fonts = &declared.webkit.webprefs.fonts;
        fonts.fixed.extend(declared_fonts.fixed.clone());
        fonts.sansserif.extend(declared_fonts.sansserif.clone());
    }
}
