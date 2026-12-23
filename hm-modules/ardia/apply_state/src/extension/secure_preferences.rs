use std::path::PathBuf;

use anyhow::ensure;
use log::{info, warn};
use serde_json::{Value, json};

use crate::extension::tracked_preference::compute_mac;
use crate::json::{read_json, write_json};
use crate::platform;
use crate::setting::Setting;
use crate::spec::Spec;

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
const SUPER_MAC_POINTER: &str = "/protection/super_mac";

pub struct SecurePreferencesFile {
    path: PathBuf,
    machine_id: String,
    prefs: Value,
}

impl SecurePreferencesFile {
    pub fn read(path: impl Into<PathBuf>) -> anyhow::Result<Option<Self>> {
        let path = path.into();
        if !path.exists() {
            return Ok(None);
        }
        let file = Self {
            machine_id: platform::read_machine_id()?,
            prefs: read_json(&path)?,
            path,
        };
        if !file.has_reproducible_super_mac()? {
            warn!(
                "super_mac of {} cannot be reproduced; extensions are left unchanged",
                file.path.display()
            );
            return Ok(None);
        }
        Ok(Some(file))
    }

    fn find_undeclared_ids(&self, declared_ids: &[String]) -> Vec<String> {
        let Some(Value::Object(entries)) = self.prefs.pointer(EXTENSION_SETTINGS_POINTER) else {
            return Vec::new();
        };
        entries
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
            .collect()
    }

    // 配置直後で未導入の拡張機能と、利用者が無効にした拡張機能は対象外
    fn is_disabled_as_external(&self, ext_id: &str) -> bool {
        let Some(entry) = self.prefs.pointer(&to_entry_pointer(ext_id)) else {
            return false;
        };
        let is_installed = entry.get("path").is_some();
        let disable_reasons = entry.get(DISABLE_REASONS_KEY);
        is_installed && disable_reasons == Some(&json!([EXTERNAL_EXTENSION_DISABLE_REASON]))
    }

    fn remove_extension(&mut self, ext_id: &str) {
        let pointers = [EXTENSION_SETTINGS_POINTER].into_iter();
        for pointer in pointers.chain(EXTENSION_AUTHENTICATOR_POINTERS) {
            if let Some(Value::Object(entries)) = self.prefs.pointer_mut(pointer) {
                entries.shift_remove(ext_id);
            }
        }
    }

    fn enable_extension(&mut self, ext_id: &str) -> anyhow::Result<()> {
        if let Some(Value::Object(entry)) = self.prefs.pointer_mut(&to_entry_pointer(ext_id)) {
            entry.shift_remove(DISABLE_REASONS_KEY);
        }
        let mac = self.compute_entry_mac(ext_id)?;
        if let Some(stored_mac) = self.prefs.pointer_mut(&to_mac_pointer(ext_id)) {
            *stored_mac = Value::String(mac);
        }
        Ok(())
    }

    fn has_reproducible_mac(&self, ext_id: &str) -> anyhow::Result<bool> {
        let mac = self.compute_entry_mac(ext_id)?;
        Ok(self.prefs.pointer(&to_mac_pointer(ext_id)) == Some(&Value::String(mac)))
    }

    fn compute_entry_mac(&self, ext_id: &str) -> anyhow::Result<String> {
        let path = format!("{EXTENSION_SETTINGS_PATH}.{ext_id}");
        let entry = self.prefs.pointer(&to_entry_pointer(ext_id));
        compute_mac(&self.machine_id, &path, entry.unwrap_or(&Value::Null))
    }

    fn has_reproducible_super_mac(&self) -> anyhow::Result<bool> {
        let super_mac = self.compute_super_mac()?;
        Ok(self.prefs.pointer(SUPER_MAC_POINTER) == Some(&Value::String(super_mac)))
    }

    fn compute_super_mac(&self) -> anyhow::Result<String> {
        let macs = self.prefs.pointer(MACS_POINTER).unwrap_or(&Value::Null);
        compute_mac(&self.machine_id, "", macs)
    }
}

impl Setting for SecurePreferencesFile {
    fn warn_unapplicable(&self, spec: &Spec) -> anyhow::Result<()> {
        for ext_id in &spec.extensions {
            if self.is_disabled_as_external(ext_id) && !self.has_reproducible_mac(ext_id)? {
                warn!(
                    "MAC of extension {ext_id} in {} cannot be reproduced",
                    self.path.display()
                );
            }
        }
        Ok(())
    }

    fn has_diff(&self, spec: &Spec) -> anyhow::Result<bool> {
        for ext_id in &spec.extensions {
            if self.is_disabled_as_external(ext_id) && self.has_reproducible_mac(ext_id)? {
                return Ok(true);
            }
        }
        Ok(!self.find_undeclared_ids(&spec.extensions).is_empty())
    }

    fn reload(&mut self) -> anyhow::Result<()> {
        self.prefs = read_json(&self.path)?;
        ensure!(
            self.has_reproducible_super_mac()?,
            "super_mac of {} cannot be reproduced",
            self.path.display()
        );
        Ok(())
    }

    fn apply(&mut self, spec: &Spec) -> anyhow::Result<()> {
        for ext_id in self.find_undeclared_ids(&spec.extensions) {
            self.remove_extension(&ext_id);
            info!("removed extension {ext_id} from {}", self.path.display());
        }
        for ext_id in &spec.extensions {
            if self.is_disabled_as_external(ext_id) && self.has_reproducible_mac(ext_id)? {
                self.enable_extension(ext_id)?;
            }
        }
        let super_mac = self.compute_super_mac()?;
        if let Some(stored_super_mac) = self.prefs.pointer_mut(SUPER_MAC_POINTER) {
            *stored_super_mac = Value::String(super_mac);
        }
        Ok(())
    }

    fn write(&self) -> anyhow::Result<()> {
        write_json(&self.path, &self.prefs)
    }
}

fn to_entry_pointer(ext_id: &str) -> String {
    format!("{EXTENSION_SETTINGS_POINTER}/{ext_id}")
}

fn to_mac_pointer(ext_id: &str) -> String {
    format!("{MACS_POINTER}{EXTENSION_SETTINGS_POINTER}/{ext_id}")
}
