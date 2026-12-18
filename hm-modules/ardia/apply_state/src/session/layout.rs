use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::session::rows::Row;

#[derive(Clone, Copy, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum SplitOrientation {
    Horizontal,
    Vertical,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TabGroup {
    pub id: String,
    pub window_id: String,
    pub profile_id: String,
    pub tab_ids: Vec<String>,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SplitView {
    pub id: String,
    pub window_id: String,
    pub orientation: SplitOrientation,
    pub slots: Vec<Value>,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

impl Row for TabGroup {
    fn id(&self) -> &str {
        &self.id
    }
}

impl Row for SplitView {
    fn id(&self) -> &str {
        &self.id
    }
}
