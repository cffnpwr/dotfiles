use std::collections::BTreeSet;
use std::fs;
use std::path::{Path, PathBuf};

use anyhow::Context as _;
use serde_json::json;

use crate::spec::DeclaredExtension;

const WEB_STORE_UPDATE_URL: &str = "https://clients2.google.com/service/update2/crx";
const EXTERNAL_EXTENSIONS_DIR_NAME: &str = "External Extensions";
const DEFINITION_EXTENSION: &str = "json";

pub fn sync_definitions<'a>(
    chromium_dir: impl AsRef<Path>,
    extensions: impl IntoIterator<Item = &'a DeclaredExtension>,
) -> anyhow::Result<()> {
    let ext_dir = chromium_dir.as_ref().join(EXTERNAL_EXTENSIONS_DIR_NAME);
    let declared_paths: BTreeSet<PathBuf> = extensions
        .into_iter()
        .map(|ext| ext_dir.join(format!("{}.{DEFINITION_EXTENSION}", ext.id)))
        .collect();
    if declared_paths.is_empty() && !ext_dir.exists() {
        return Ok(());
    }
    fs::create_dir_all(&ext_dir)
        .with_context(|| format!("failed to create `{}`", ext_dir.display()))?;

    let entries = fs::read_dir(&ext_dir)
        .with_context(|| format!("failed to list `{}`", ext_dir.display()))?;
    for entry in entries {
        let path = entry
            .with_context(|| format!("failed to list `{}`", ext_dir.display()))?
            .path();
        let is_definition = path.extension().is_some_and(|e| e == DEFINITION_EXTENSION);
        if is_definition && !declared_paths.contains(&path) {
            fs::remove_file(&path)
                .with_context(|| format!("failed to remove `{}`", path.display()))?;
        }
    }
    let definition = json!({ "external_update_url": WEB_STORE_UPDATE_URL }).to_string();
    for path in declared_paths {
        if fs::read_to_string(&path).ok().as_ref() != Some(&definition) {
            fs::write(&path, &definition)
                .with_context(|| format!("failed to write `{}`", path.display()))?;
        }
    }
    Ok(())
}
