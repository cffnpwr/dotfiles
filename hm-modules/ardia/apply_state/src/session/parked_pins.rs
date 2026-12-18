use serde::{Deserialize, Serialize};
use serde_json::{Map, Number, Value};

use crate::session::tab::{TabPin, default_zoom};

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ParkedTab {
    pub id: String,
    pub group_id: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub restore_from: Option<String>,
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
    pub profile_id: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pinned_url: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub engine: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub last_active_at: Option<u64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub tile_letters: Option<String>,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct ParkedPins {
    pub tabs: Vec<ParkedTab>,
    pub groups: Vec<Value>,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}
