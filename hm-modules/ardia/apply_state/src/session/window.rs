use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::session::rows::Row;

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Window {
    pub id: String,
    pub profile_id: String,
    pub tab_ids: Vec<String>,
    pub active_tab_ids: Map<String, Value>,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

impl Row for Window {
    fn id(&self) -> &str {
        &self.id
    }
}
