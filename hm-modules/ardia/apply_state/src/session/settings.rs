use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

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
}
