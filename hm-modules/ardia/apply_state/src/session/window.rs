use serde::{Deserialize, Serialize};
use serde_json::{Map, Number, Value};

use crate::session::rows::Row;

#[derive(Clone, Copy, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum TabLayout {
    Sidebar,
    Top,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Window {
    pub id: String,
    pub profile_id: String,
    pub tab_ids: Vec<String>,
    pub active_tab_ids: Map<String, Value>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub tab_layout: Option<TabLayout>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub auto_hide_tabs: Option<bool>,
    #[serde(default)]
    pub frame: Option<[Number; 4]>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub restored_frame: Option<[Number; 4]>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub maximized: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub full_screen: Option<Number>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub display: Option<String>,
    #[serde(default)]
    pub created_at: u64,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

impl Row for Window {
    fn id(&self) -> &str {
        &self.id
    }
}
