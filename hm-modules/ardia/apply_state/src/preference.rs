use std::path::Path;

use serde_json::{Map, Value};

use crate::json::{read_json, write_json};

pub fn update_preferences(
    path: impl AsRef<Path>,
    declared_prefs: &Map<String, Value>,
) -> anyhow::Result<()> {
    let path = path.as_ref();
    if !path.exists() {
        return Ok(());
    }
    let original: Map<String, Value> = read_json(path)?;
    let mut prefs = original.clone();
    merge(&mut prefs, declared_prefs);
    if prefs == original {
        return Ok(());
    }
    write_json(path, &prefs)
}

fn merge(target: &mut Map<String, Value>, source: &Map<String, Value>) {
    for (key, value) in source {
        match (target.get_mut(key), value) {
            (Some(Value::Object(nested_target)), Value::Object(nested_source)) => {
                merge(nested_target, nested_source);
            }
            _ => {
                target.insert(key.clone(), value.clone());
            }
        }
    }
}
