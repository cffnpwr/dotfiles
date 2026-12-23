use log::warn;
use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::session::Session;
use crate::spec::session_settings::{SessionSettings, SiteSearch};

const CUSTOM_SITE_SEARCHES_KEY: &str = "customSiteSearches";
const CLI_CONTROL_KEY: &str = "cliControl";

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SavedSettings {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    custom_site_searches: Option<Vec<SavedSiteSearch>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    cli_control: Option<bool>,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct SavedSiteSearch {
    id: String,
    name: String,
    keyword: String,
    url: String,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct SettingsMeta {
    #[serde(default)]
    chosen: Vec<String>,
    #[serde(default)]
    inferred: Vec<String>,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

impl From<&SiteSearch> for SavedSiteSearch {
    fn from(declared: &SiteSearch) -> Self {
        Self {
            id: declared.id.clone(),
            name: declared.name.clone(),
            keyword: declared.keyword.clone(),
            url: declared.url.clone(),
            rest: Map::new(),
        }
    }
}

impl SettingsMeta {
    // chosenに無い設定をArdiaが既定値の移行で書き換えるため、宣言したキーをchosenに登録
    fn choose(&mut self, key: &str) {
        if !self.chosen.iter().any(|chosen| chosen == key) {
            self.chosen.push(key.to_owned());
        }
        self.inferred.retain(|inferred| inferred != key);
    }

    // Ardiaと同じ条件で、利用者が選択した設定かを判定
    fn is_chosen(&self, key: &str) -> bool {
        self.chosen.iter().any(|chosen| chosen == key)
            && !self.inferred.iter().any(|inferred| inferred == key)
    }
}

impl Session {
    pub fn apply_settings(&mut self, declared: &SessionSettings) {
        if let Some(site_searches) = &declared.custom_site_searches {
            let site_searches = site_searches.iter().map(SavedSiteSearch::from).collect();
            self.settings.custom_site_searches = Some(site_searches);
            self.settings_meta.choose(CUSTOM_SITE_SEARCHES_KEY);
        }
        if let Some(cli_control) = declared.cli_control {
            self.settings.cli_control = Some(cli_control);
            self.settings_meta.choose(CLI_CONTROL_KEY);
        }
    }

    pub fn warn_undeclared_settings(&self, defaults: &SavedSettings) -> anyhow::Result<()> {
        self.warn_undeclared(
            CUSTOM_SITE_SEARCHES_KEY,
            self.settings.custom_site_searches.as_ref(),
            defaults.custom_site_searches.as_ref(),
        )?;
        self.warn_undeclared(
            CLI_CONTROL_KEY,
            self.settings.cli_control.as_ref(),
            defaults.cli_control.as_ref(),
        )?;
        for (key, default) in &defaults.rest {
            let value = self.settings.rest.get(key);
            let changed_value = value.filter(|value| !is_same(value, default));
            self.warn_undeclared(key, changed_value, Some(default))?;
        }
        Ok(())
    }

    fn warn_undeclared<T: PartialEq + Serialize>(
        &self,
        key: &str,
        value: Option<&T>,
        default: Option<&T>,
    ) -> anyhow::Result<()> {
        let (Some(value), Some(default)) = (value, default) else {
            return Ok(());
        };
        if value != default && self.settings_meta.is_chosen(key) {
            warn!(
                "setting `{key}` is {} in Ardia, but it is not declared (default: {})",
                serde_json::to_string(value)?,
                serde_json::to_string(default)?
            );
        }
        Ok(())
    }
}

// serde_jsonは整数と浮動小数点数を等しくないと判定するため数値として比較
fn is_same(value: &Value, default: &Value) -> bool {
    match (value, default) {
        (Value::Number(value), Value::Number(default)) => value.as_f64() == default.as_f64(),
        _ => value == default,
    }
}
