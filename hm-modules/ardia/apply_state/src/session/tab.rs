use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::session::rows::Row;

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
    pub profile_id: String,
    pub url: String,
    #[serde(default)]
    pub pin: Option<TabPin>,
    #[serde(default)]
    pub pinned_url: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pin_key: Option<String>,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

impl Row for Tab {
    fn id(&self) -> &str {
        &self.id
    }
}
