use std::collections::{HashMap, HashSet};

use serde_json::Value;

use crate::session::Session;
use crate::session::declared_pin::{DeclaredPin, MANAGED_TAB_ID_PREFIX, Pinned};
use crate::session::tab::TabPin;

impl Session {
    pub fn pin(&mut self, profile_id: &str, pins: &[DeclaredPin], now_ms: u64) {
        self.remove_undeclared_top_apps(profile_id, pins);
        let tabs = self.tabs.items.iter_mut();
        for tab in tabs.filter(|tab| tab.profile_id == profile_id) {
            for pin in pins {
                pin.repin(tab);
            }
        }

        let parked_tabs = self
            .parked_pins
            .iter()
            .filter_map(|parked_pins| parked_pins.get(profile_id))
            .flat_map(|parked| &parked.tabs);
        let open_tabs = self.tabs.items.iter();
        let open_tabs = open_tabs.filter(|tab| tab.profile_id == profile_id);
        let missing_pins: Vec<&DeclaredPin> = pins
            .iter()
            .filter(|pin| {
                !open_tabs.clone().any(|tab| pin.is_pinned_in(tab))
                    && !parked_tabs.clone().any(|tab| pin.is_pinned_in(tab))
            })
            .collect();

        let windows = self.windows.items.iter_mut();
        let window = windows.into_iter().find(|w| w.profile_id == profile_id);
        match window {
            None if pins.is_empty() => {}
            // 表示中のウィンドウが無いプロファイルのピン留めはparkedPinsに保存
            None => {
                let parked_pins = self.parked_pins.get_or_insert_default();
                let parked = parked_pins.entry(profile_id.to_owned()).or_default();
                let new_tabs = missing_pins.iter().map(|p| p.to_parked_tab(profile_id));
                parked.tabs.extend(new_tabs);
                parked.tabs = to_declared_order(&parked.tabs, |tab| find_declared_index(tab, pins));
            }
            Some(window) => {
                let new_tabs = missing_pins
                    .iter()
                    .map(|pin| pin.to_tab(profile_id, &window.id, now_ms));
                self.tabs.items.extend(new_tabs);
                let tabs = self.tabs.items.iter();
                let declared_indexes: HashMap<&str, usize> = tabs
                    .filter(|tab| tab.profile_id == profile_id)
                    .filter_map(|tab| Some((tab.id.as_str(), find_declared_index(tab, pins)?)))
                    .collect();
                let new_ids = missing_pins.iter().map(|pin| pin.id.clone());
                window.tab_ids.extend(new_ids);
                window.tab_ids = to_declared_order(&window.tab_ids, |tab_id| {
                    declared_indexes.get(tab_id.as_str()).copied()
                });
            }
        }
    }

    fn remove_undeclared_top_apps(&mut self, profile_id: &str, pins: &[DeclaredPin]) {
        let tabs = self.tabs.items.iter();
        let removed_ids: HashSet<String> = tabs
            .filter(|tab| tab.profile_id == profile_id && is_undeclared_top_app(*tab, pins))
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
            parked.tabs.retain(|tab| !is_undeclared_top_app(tab, pins));
        }
    }
}

fn is_undeclared_top_app(tab: &impl Pinned, pins: &[DeclaredPin]) -> bool {
    let is_managed = tab.managed_key().starts_with(MANAGED_TAB_ID_PREFIX);
    let is_top_app = matches!(tab.pin(), Some(TabPin::Tile { .. }));
    (is_managed || is_top_app) && !pins.iter().any(|pin| pin.is_pinned_in(tab))
}

fn find_declared_index(tab: &impl Pinned, pins: &[DeclaredPin]) -> Option<usize> {
    pins.iter().position(|pin| pin.is_pinned_in(tab))
}

fn to_declared_order<T: Clone>(
    items: &[T],
    to_declared_index: impl Fn(&T) -> Option<usize>,
) -> Vec<T> {
    let mut declared_items: Vec<&T> = items
        .iter()
        .filter(|item| to_declared_index(item).is_some())
        .collect();
    declared_items.sort_by_key(|item| to_declared_index(item));
    let mut ordered_items = declared_items.into_iter();
    items
        .iter()
        .map(|item| match to_declared_index(item) {
            Some(_) => ordered_items
                .next()
                .unwrap_or_else(|| unreachable!("declared items are taken from the same list"))
                .clone(),
            None => item.clone(),
        })
        .collect()
}
