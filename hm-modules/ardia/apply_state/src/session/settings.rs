use log::warn;
use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::session::Session;

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct SettingsMeta {
    #[serde(default)]
    chosen: Vec<String>,
    #[serde(default)]
    inferred: Vec<String>,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

impl SettingsMeta {
    // chosenに無い設定をArdiaが既定値の移行で書き換えるため、宣言したキーをchosenに登録
    pub fn choose<'a>(&mut self, keys: impl IntoIterator<Item = &'a String>) {
        for key in keys {
            if !self.chosen.contains(key) {
                self.chosen.push(key.clone());
            }
            self.inferred.retain(|inferred| inferred != key);
        }
    }

    // Ardiaと同じ条件で、利用者が選択した設定かを判定
    fn is_chosen(&self, key: &str) -> bool {
        self.chosen.iter().any(|chosen| chosen == key)
            && !self.inferred.iter().any(|inferred| inferred == key)
    }
}

impl Session {
    pub fn warn_undeclared_settings(&self, defaults: &Map<String, Value>) {
        for (key, default) in defaults {
            let Some(value) = self.settings.get(key) else {
                continue;
            };
            if self.settings_meta.is_chosen(key) && !is_same(value, default) {
                warn!(
                    "setting `{key}` is {value} in Ardia, but it is not declared (default: {default})"
                );
            }
        }
    }
}

// serde_jsonは整数と浮動小数点数を等しくないと判定するため数値として比較
fn is_same(value: &Value, default: &Value) -> bool {
    match (value, default) {
        (Value::Number(value), Value::Number(default)) => value.as_f64() == default.as_f64(),
        _ => value == default,
    }
}
