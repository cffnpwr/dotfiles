use std::collections::{HashMap, HashSet};

use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};
use sha2::{Digest as _, Sha256};

use crate::session::Session;
use crate::session::tab::{Tab, TabPin};

const TOP_APP_ID_PREFIX: &str = "tab-hm-";
const TOP_APP_ID_DIGEST_BYTES: usize = 8;

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct ParkedPins {
    tabs: Vec<Tab>,
    groups: Vec<Value>,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

impl Tab {
    fn top_app(profile_id: &str, url: &str) -> Self {
        let digest = Sha256::digest(format!("{profile_id}\ntile\n{url}"));
        let suffix = hex::encode(&digest[..TOP_APP_ID_DIGEST_BYTES]);
        Self {
            id: format!("{TOP_APP_ID_PREFIX}{suffix}"),
            profile_id: profile_id.to_owned(),
            url: url.to_owned(),
            pin: Some(TabPin::Tile { folder: None }),
            pinned_url: Some(url.to_owned()),
            pin_key: None,
            rest: Map::new(),
        }
    }

    fn is_top_app_in(&self, profile_id: &str) -> bool {
        self.profile_id == profile_id && matches!(self.pin, Some(TabPin::Tile { .. }))
    }

    // Ardiaは画面でTop Appsから外したタブに、元のTop Appと同じpinKeyを保存
    fn is_or_was_top_app_in(&self, profile_id: &str) -> bool {
        let pin_key = self.pin_key.as_ref().unwrap_or(&self.id);
        self.is_top_app_in(profile_id)
            || (self.profile_id == profile_id && pin_key.starts_with(TOP_APP_ID_PREFIX))
    }
}

impl Session {
    pub fn apply_top_apps(&mut self, profile_id: &str, urls: &[String]) {
        if self.has_top_apps(profile_id, urls) {
            return;
        }
        self.remove_top_apps(profile_id);

        // Ardiaは起動時にparkedPinsのタブを、プロファイルを表示するウィンドウへ移動
        let parked_pins = self.parked_pins.get_or_insert_default();
        let parked = parked_pins.entry(profile_id.to_owned()).or_default();
        let top_apps = urls.iter().map(|url| Tab::top_app(profile_id, url));
        parked.tabs.splice(..0, top_apps);
    }

    // Ardiaは同じプロファイルを表示するウィンドウごとに、Top Appsのタブを保存
    fn has_top_apps(&self, profile_id: &str, urls: &[String]) -> bool {
        let tabs = self.tabs.items.iter();
        let tabs_by_id: HashMap<&str, &Tab> = tabs.map(|tab| (tab.id.as_str(), tab)).collect();
        let window_tabs = self.windows.items.iter().map(|window| {
            let tab_ids = window.tab_ids.iter();
            tab_ids
                .filter_map(|id| tabs_by_id.get(id.as_str()).copied())
                .collect()
        });
        let parked_pins = self.parked_pins.iter();
        let parked_tabs = parked_pins
            .filter_map(|parked_pins| parked_pins.get(profile_id))
            .map(|parked| parked.tabs.iter().collect());

        let saved_urls: Vec<Vec<&String>> = window_tabs
            .chain(parked_tabs)
            .map(|tabs: Vec<&Tab>| {
                let top_apps = tabs.into_iter().filter(|tab| tab.is_top_app_in(profile_id));
                top_apps
                    .map(|tab| tab.pinned_url.as_ref().unwrap_or(&tab.url))
                    .collect()
            })
            .filter(|top_app_urls: &Vec<&String>| !top_app_urls.is_empty())
            .collect();
        if saved_urls.is_empty() {
            return urls.is_empty();
        }
        saved_urls
            .iter()
            .all(|top_app_urls| top_app_urls.iter().copied().eq(urls))
    }

    fn remove_top_apps(&mut self, profile_id: &str) {
        let tabs = self.tabs.items.iter();
        let removed_ids: HashSet<String> = tabs
            .filter(|tab| tab.is_or_was_top_app_in(profile_id))
            .map(|tab| tab.id.clone())
            .collect();
        self.tabs.items.retain(|tab| !removed_ids.contains(&tab.id));
        for window in &mut self.windows.items {
            window.tab_ids.retain(|id| !removed_ids.contains(id));
            window
                .active_tab_ids
                .retain(|_, id| !matches!(id, Value::String(id) if removed_ids.contains(id)));
        }
        let parked_pins = self.parked_pins.as_mut();
        if let Some(parked) = parked_pins.and_then(|parked_pins| parked_pins.get_mut(profile_id)) {
            parked
                .tabs
                .retain(|tab| !tab.is_or_was_top_app_in(profile_id));
        }
    }
}
