mod definition;
mod tracked_preference;

use std::path::Path;

use log::{info, warn};
use serde_json::{Value, json};

pub use crate::extension::definition::sync_definitions;
use crate::extension::tracked_preference::compute_mac;
use crate::json::{read_json, write_json};

const EXTERNAL_EXTENSION_DISABLE_REASON: u64 = 8192;
const DISABLE_REASONS_KEY: &str = "disable_reasons";
const LOCATION_KEY: &str = "location";
// Chromiumのmanifest.mojomが定義する導入元の番号
const INTERNAL_LOCATION: u64 = 1;
const EXTERNAL_PREF_DOWNLOAD_LOCATION: u64 = 6;
const EXTENSION_SETTINGS_PATH: &str = "extensions.settings";
const EXTENSION_SETTINGS_POINTER: &str = "/extensions/settings";
// Chromiumは値に対応しない認証情報が残っている設定を変更済みとして扱うため、値と同時に削除
const EXTENSION_AUTHENTICATOR_POINTERS: [&str; 3] = [
    "/protection/macs/extensions/settings",
    "/protection/macs/extensions/settings_encrypted_hash",
    "/ardia_awaiting_safe_storage/extensions.settings",
];
const MACS_POINTER: &str = "/protection/macs";
const EXTERNAL_UNINSTALLS_POINTER: &str = "/extensions/external_uninstalls";
const SUPER_MAC_POINTER: &str = "/protection/super_mac";

enum Enabling {
    Done,
    NotApplicable,
    MacNotReproducible,
}

pub fn sync_installed_extensions(
    path: impl AsRef<Path>,
    machine_id: &str,
    declared_ids: &[String],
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

    for ext_id in remove_undeclared_extensions(&mut prefs, declared_ids) {
        info!("removed extension {ext_id} from {}", path.display());
    }
    for ext_id in declared_ids {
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

// Chromiumは画面で削除された外部拡張機能を再導入しないため、宣言したIDの削除の記録を消去
pub fn clear_external_uninstalls(
    path: impl AsRef<Path>,
    declared_ids: &[String],
) -> anyhow::Result<()> {
    let path = path.as_ref();
    if !path.exists() {
        return Ok(());
    }
    let original: Value = read_json(path)?;
    let mut prefs = original.clone();
    if let Some(Value::Array(uninstalled_ids)) = prefs.pointer_mut(EXTERNAL_UNINSTALLS_POINTER) {
        uninstalled_ids.retain(|id| !matches!(id, Value::String(id) if declared_ids.contains(id)));
    }
    if prefs == original {
        return Ok(());
    }
    write_json(path, &prefs)
}

fn remove_undeclared_extensions(prefs: &mut Value, declared_ids: &[String]) -> Vec<String> {
    let Some(Value::Object(entries)) = prefs.pointer(EXTENSION_SETTINGS_POINTER) else {
        return Vec::new();
    };
    let removed_ids: Vec<String> = entries
        .iter()
        .filter(|(ext_id, entry)| {
            let location = entry.get(LOCATION_KEY).and_then(Value::as_u64);
            let is_from_web_store = matches!(
                location,
                Some(INTERNAL_LOCATION | EXTERNAL_PREF_DOWNLOAD_LOCATION)
            );
            is_from_web_store && !declared_ids.contains(ext_id)
        })
        .map(|(ext_id, _)| ext_id.clone())
        .collect();

    let pointers = [EXTENSION_SETTINGS_POINTER].into_iter();
    for pointer in pointers.chain(EXTENSION_AUTHENTICATOR_POINTERS) {
        if let Some(Value::Object(entries)) = prefs.pointer_mut(pointer) {
            for ext_id in &removed_ids {
                entries.shift_remove(ext_id);
            }
        }
    }
    removed_ids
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
