use serde_json::Map;
use sha2::{Digest as _, Sha256};

use crate::session::parked_pins::ParkedTab;
use crate::session::tab::{Tab, TabPage, TabPin, default_zoom};

pub const MANAGED_TAB_ID_PREFIX: &str = "tab-hm-";
const MANAGED_TAB_ID_DIGEST_BYTES: usize = 8;
const TILE_PIN_NAME: &str = "tile";

pub struct DeclaredPin {
    pub id: String,
    url: String,
    pin: TabPin,
}

pub trait Pinned {
    fn id(&self) -> &str;
    fn pin_key(&self) -> Option<&str>;
    fn pin(&self) -> Option<&TabPin>;
    fn url(&self) -> &str;
    fn pinned_url(&self) -> Option<&str>;

    fn managed_key(&self) -> &str {
        self.pin_key()
            .filter(|key| !key.is_empty())
            .unwrap_or_else(|| self.id())
    }
}

impl Pinned for Tab {
    fn id(&self) -> &str {
        &self.id
    }

    fn pin_key(&self) -> Option<&str> {
        self.pin_key.as_deref()
    }

    fn pin(&self) -> Option<&TabPin> {
        self.pin.as_ref()
    }

    fn url(&self) -> &str {
        &self.url
    }

    fn pinned_url(&self) -> Option<&str> {
        self.pinned_url.as_deref()
    }
}

impl Pinned for ParkedTab {
    fn id(&self) -> &str {
        &self.id
    }

    fn pin_key(&self) -> Option<&str> {
        None
    }

    fn pin(&self) -> Option<&TabPin> {
        self.pin.as_ref()
    }

    fn url(&self) -> &str {
        &self.url
    }

    fn pinned_url(&self) -> Option<&str> {
        self.pinned_url.as_deref()
    }
}

impl DeclaredPin {
    pub fn top_app(profile_id: &str, url: &str) -> Self {
        Self::new(
            profile_id,
            url,
            TILE_PIN_NAME,
            TabPin::Tile { folder: None },
        )
    }

    fn new(profile_id: &str, url: &str, pin_name: &str, pin: TabPin) -> Self {
        let digest = Sha256::digest(format!("{profile_id}\n{pin_name}\n{url}"));
        let suffix = hex::encode(&digest[..MANAGED_TAB_ID_DIGEST_BYTES]);
        Self {
            id: format!("{MANAGED_TAB_ID_PREFIX}{suffix}"),
            url: url.to_owned(),
            pin,
        }
    }

    pub fn is_pinned_in(&self, tab: &impl Pinned) -> bool {
        let pinned_url = tab
            .pinned_url()
            .filter(|url| !url.is_empty())
            .unwrap_or_else(|| tab.url());
        tab.managed_key() == self.id || (tab.pin() == Some(&self.pin) && pinned_url == self.url)
    }

    // Ardiaは画面でピン留めを解除したタブを閉じず、pinKeyを保持した通常のタブとして保存
    pub fn repin(&self, tab: &mut Tab) {
        let is_top_app = matches!(tab.pin, Some(TabPin::Tile { .. }));
        if tab.managed_key() == self.id && !is_top_app {
            tab.pin = Some(self.pin.clone());
            tab.pinned_url = Some(self.url.clone());
        }
    }

    pub fn to_tab(&self, profile_id: &str, window_id: &str, now_ms: u64) -> Tab {
        Tab {
            id: self.id.clone(),
            window_id: window_id.to_owned(),
            profile_id: profile_id.to_owned(),
            url: self.url.clone(),
            title: self.url.clone(),
            favicon: None,
            pin: Some(self.pin.clone()),
            muted: false,
            zoom: default_zoom(),
            custom_title: None,
            custom_icon: None,
            pinned_url: Some(self.url.clone()),
            page: TabPage::default(),
            opener_id: None,
            pin_key: None,
            created_at: now_ms,
            last_active_at: now_ms,
            rest: Map::new(),
        }
    }

    pub fn to_parked_tab(&self, profile_id: &str) -> ParkedTab {
        ParkedTab {
            id: self.id.clone(),
            group_id: None,
            url: self.url.clone(),
            title: self.url.clone(),
            favicon: None,
            pin: Some(self.pin.clone()),
            muted: false,
            zoom: default_zoom(),
            custom_title: None,
            custom_icon: None,
            profile_id: profile_id.to_owned(),
            pinned_url: Some(self.url.clone()),
            rest: Map::new(),
        }
    }
}
