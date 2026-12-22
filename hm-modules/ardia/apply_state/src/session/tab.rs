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
#[serde(tag = "as", rename_all = "lowercase")]
pub enum TabPin {
    Tile {
        #[serde(default, skip_serializing_if = "Option::is_none")]
        folder: Option<Value>,
    },
    Row,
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
    #[serde(default)]
    pub pinned_url: Option<String>,
    #[serde(default)]
    pub page: TabPage,
    #[serde(default)]
    pub opener_id: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pin_key: Option<String>,
    #[serde(default)]
    pub created_at: u64,
    #[serde(default)]
    pub last_active_at: u64,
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
