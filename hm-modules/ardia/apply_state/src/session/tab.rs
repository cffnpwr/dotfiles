use serde::{Deserialize, Serialize};
use serde_json::{Map, Number, Value};

use crate::session::rows::Row;

#[derive(Clone, Copy, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum PageKind {
    #[default]
    Idle,
    Asleep,
}

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct TabPage {
    pub kind: PageKind,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub wake: Option<String>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TileFolder {
    pub id: String,
    pub name: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub renamed_at: Option<u64>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "as", rename_all = "lowercase")]
pub enum TabPin {
    Tile {
        #[serde(default, skip_serializing_if = "Option::is_none")]
        folder: Option<TileFolder>,
    },
    Row,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct LiveItem {
    pub folder_id: String,
    pub item_id: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub completed: Option<bool>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Tab {
    pub id: String,
    pub window_id: String,
    pub profile_id: String,
    pub url: String,
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub favicon: Option<String>,
    #[serde(default)]
    pub pin: Option<TabPin>,
    #[serde(default)]
    pub muted: bool,
    #[serde(default = "default_zoom")]
    pub zoom: Number,
    #[serde(default)]
    pub custom_title: Option<String>,
    #[serde(default)]
    pub custom_icon: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub tile_letters: Option<String>,
    #[serde(default)]
    pub pinned_url: Option<String>,
    #[serde(default)]
    pub page: TabPage,
    #[serde(default)]
    pub opener_id: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub link_opener_id: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub live_item: Option<LiveItem>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pin_key: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub engine: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub chrome_opened: Option<bool>,
    #[serde(default)]
    pub created_at: u64,
    #[serde(default)]
    pub last_active_at: u64,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub restored_at: Option<u64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub unseen: Option<bool>,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

impl Row for Tab {
    fn id(&self) -> &str {
        &self.id
    }
}

pub fn default_zoom() -> Number {
    Number::from(1)
}
