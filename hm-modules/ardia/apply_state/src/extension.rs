mod definition;
mod tracked_preference;

use std::path::Path;

use log::warn;
use serde_json::{Value, json};

pub use crate::extension::definition::sync_definitions;
use crate::extension::tracked_preference::compute_mac;
use crate::json::{read_json, write_json};

const EXTERNAL_EXTENSION_DISABLE_REASON: u64 = 8192;
const DISABLE_REASONS_KEY: &str = "disable_reasons";
const EXTENSION_SETTINGS_PATH: &str = "extensions.settings";
const MACS_POINTER: &str = "/protection/macs";
const SUPER_MAC_POINTER: &str = "/protection/super_mac";

enum Enabling {
    Done,
    NotApplicable,
    MacNotReproducible,
}

pub fn enable_extensions<'a>(
    path: impl AsRef<Path>,
    machine_id: &str,
    ext_ids: impl IntoIterator<Item = &'a str>,
) -> anyhow::Result<()> {
    let path = path.as_ref();
    if !path.exists() {
        return Ok(());
    }
    let original: Value = read_json(path)?;
    let mut prefs = original.clone();
    if !has_reproducible_super_mac(&prefs, machine_id)? {
        warn!(
            "super_mac of {} cannot be reproduced; extensions are left unchanged",
            path.display()
        );
        return Ok(());
    }

    for ext_id in ext_ids {
        match enable_extension(&mut prefs, machine_id, ext_id)? {
            Enabling::Done | Enabling::NotApplicable => {}
            Enabling::MacNotReproducible => warn!(
                "MAC of extension {ext_id} in {} cannot be reproduced",
                path.display()
            ),
        }
    }
    if prefs == original {
        return Ok(());
    }
    let super_mac = compute_super_mac(&prefs, machine_id)?;
    if let Some(stored_super_mac) = prefs.pointer_mut(SUPER_MAC_POINTER) {
        *stored_super_mac = Value::String(super_mac);
    }
    write_json(path, &prefs)
}

fn enable_extension(prefs: &mut Value, machine_id: &str, ext_id: &str) -> anyhow::Result<Enabling> {
    let entry_pointer = format!("/extensions/settings/{ext_id}");
    let mac_pointer = format!("{MACS_POINTER}/extensions/settings/{ext_id}");
    let mac_path = format!("{EXTENSION_SETTINGS_PATH}.{ext_id}");

    let Some(Value::Object(entry)) = prefs.pointer(&entry_pointer) else {
        return Ok(Enabling::NotApplicable);
    };
    // 配置直後で未導入の拡張機能と、利用者が無効にした拡張機能は対象外
    let is_installed = entry.contains_key("path");
    let is_disabled_as_external =
        entry.get(DISABLE_REASONS_KEY) == Some(&json!([EXTERNAL_EXTENSION_DISABLE_REASON]));
    if !is_installed || !is_disabled_as_external {
        return Ok(Enabling::NotApplicable);
    }
    let mut enabled_entry = entry.clone();
    let current_mac = compute_mac(machine_id, &mac_path, &Value::Object(entry.clone()))?;
    if prefs.pointer(&mac_pointer) != Some(&Value::String(current_mac)) {
        return Ok(Enabling::MacNotReproducible);
    }

    enabled_entry.shift_remove(DISABLE_REASONS_KEY);
    let enabled_entry = Value::Object(enabled_entry);
    let enabled_mac = compute_mac(machine_id, &mac_path, &enabled_entry)?;
    if let Some(stored_entry) = prefs.pointer_mut(&entry_pointer) {
        *stored_entry = enabled_entry;
    }
    if let Some(stored_mac) = prefs.pointer_mut(&mac_pointer) {
        *stored_mac = Value::String(enabled_mac);
    }
    Ok(Enabling::Done)
}

fn has_reproducible_super_mac(prefs: &Value, machine_id: &str) -> anyhow::Result<bool> {
    let super_mac = compute_super_mac(prefs, machine_id)?;
    Ok(prefs.pointer(SUPER_MAC_POINTER) == Some(&Value::String(super_mac)))
}

fn compute_super_mac(prefs: &Value, machine_id: &str) -> anyhow::Result<String> {
    let macs = prefs.pointer(MACS_POINTER).unwrap_or(&Value::Null);
    compute_mac(machine_id, "", macs)
}
