use anyhow::Context as _;
use hmac::{Hmac, KeyInit as _, Mac as _};
use serde_json::{Map, Value};
use sha2::Sha256;

pub fn compute_mac(
    machine_id: &str,
    preference_path: &str,
    value: &Value,
) -> anyhow::Result<String> {
    let message = format!("{machine_id}{preference_path}{}", to_chromium_json(value)?);
    let mut mac = Hmac::<Sha256>::new_from_slice(b"").context("failed to initialize HMAC")?;
    mac.update(message.as_bytes());
    let digest = mac.finalize().into_bytes();
    Ok(hex::encode_upper(digest))
}

fn to_chromium_json(value: &Value) -> anyhow::Result<String> {
    let serialized = serde_json::to_string(&to_canonical_value(value))?;
    Ok(serialized.replace('<', "\\u003C"))
}

// Chromiumの直列化に合わせ、キーを昇順にして空の配列とオブジェクトを除去
fn to_canonical_value(value: &Value) -> Value {
    match value {
        Value::Object(entries) => {
            let mut sorted_entries: Vec<(&String, Value)> = entries
                .iter()
                .map(|(key, item)| (key, to_canonical_value(item)))
                .filter(|(_, item)| !is_empty_collection(item))
                .collect();
            sorted_entries.sort_by(|left, right| left.0.cmp(right.0));
            Value::Object(
                sorted_entries
                    .into_iter()
                    .map(|(key, item)| (key.clone(), item))
                    .collect::<Map<String, Value>>(),
            )
        }
        Value::Array(items) => Value::Array(
            items
                .iter()
                .map(to_canonical_value)
                .filter(|item| !is_empty_collection(item))
                .collect(),
        ),
        Value::Null | Value::Bool(_) | Value::Number(_) | Value::String(_) => value.clone(),
    }
}

fn is_empty_collection(value: &Value) -> bool {
    match value {
        Value::Object(entries) => entries.is_empty(),
        Value::Array(items) => items.is_empty(),
        Value::Null | Value::Bool(_) | Value::Number(_) | Value::String(_) => false,
    }
}
