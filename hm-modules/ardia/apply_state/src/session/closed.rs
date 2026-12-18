use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TabSnapshot {
    pub url: String,
    pub profile_id: String,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
pub struct ClosedTab {
    pub id: String,
    pub tab: TabSnapshot,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
pub struct ClosedTabList {
    pub id: String,
    pub tabs: Vec<TabSnapshot>,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}
