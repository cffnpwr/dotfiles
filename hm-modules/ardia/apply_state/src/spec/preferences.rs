use std::collections::BTreeMap;

use serde::Deserialize;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Preferences {
    pub autofill: AutofillPreferences,
    pub credentials_enable_service: Option<bool>,
    pub enable_do_not_track: Option<bool>,
    pub webkit: WebkitPreferences,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct AutofillPreferences {
    pub credit_card_enabled: Option<bool>,
    pub profile_enabled: Option<bool>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct WebkitPreferences {
    pub webprefs: WebPreferences,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct WebPreferences {
    pub fonts: FontPreferences,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct FontPreferences {
    #[serde(default)]
    pub fixed: BTreeMap<String, String>,
    #[serde(default)]
    pub sansserif: BTreeMap<String, String>,
}
