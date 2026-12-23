use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

use anyhow::Context as _;

use crate::setting::Setting;
use crate::spec::Spec;

const EXTERNAL_EXTENSIONS_DIR_NAME: &str = "External Extensions";
const DEFINITION_EXTENSION: &str = "json";
const DEFINITION: &[u8] =
    br#"{"external_update_url":"https://clients2.google.com/service/update2/crx"}"#;

pub struct ExtensionDefinitions {
    dir: PathBuf,
    contents: BTreeMap<PathBuf, Vec<u8>>,
}

impl ExtensionDefinitions {
    pub fn read(chromium_dir: impl AsRef<Path>) -> anyhow::Result<Self> {
        let dir = chromium_dir.as_ref().join(EXTERNAL_EXTENSIONS_DIR_NAME);
        let contents = read_contents(&dir)?;
        Ok(Self { dir, contents })
    }

    fn to_declared_contents(&self, spec: &Spec) -> BTreeMap<PathBuf, Vec<u8>> {
        let ext_ids = spec.extensions.iter();
        ext_ids
            .map(|ext_id| self.dir.join(format!("{ext_id}.{DEFINITION_EXTENSION}")))
            .map(|path| (path, DEFINITION.to_vec()))
            .collect()
    }
}

impl Setting for ExtensionDefinitions {
    fn has_diff(&self, spec: &Spec) -> anyhow::Result<bool> {
        Ok(self.contents != self.to_declared_contents(spec))
    }

    fn reload(&mut self) -> anyhow::Result<()> {
        self.contents = read_contents(&self.dir)?;
        Ok(())
    }

    fn apply(&mut self, spec: &Spec) -> anyhow::Result<()> {
        self.contents = self.to_declared_contents(spec);
        Ok(())
    }

    fn write(&self) -> anyhow::Result<()> {
        for path in find_definition_paths(&self.dir)? {
            if !self.contents.contains_key(&path) {
                fs::remove_file(&path)
                    .with_context(|| format!("failed to remove `{}`", path.display()))?;
            }
        }
        if self.contents.is_empty() {
            return Ok(());
        }
        fs::create_dir_all(&self.dir)
            .with_context(|| format!("failed to create `{}`", self.dir.display()))?;
        for (path, content) in &self.contents {
            fs::write(path, content)
                .with_context(|| format!("failed to write `{}`", path.display()))?;
        }
        Ok(())
    }
}

fn read_contents(dir: &Path) -> anyhow::Result<BTreeMap<PathBuf, Vec<u8>>> {
    let mut contents = BTreeMap::new();
    for path in find_definition_paths(dir)? {
        let content =
            fs::read(&path).with_context(|| format!("failed to read `{}`", path.display()))?;
        contents.insert(path, content);
    }
    Ok(contents)
}

fn find_definition_paths(dir: &Path) -> anyhow::Result<Vec<PathBuf>> {
    if !dir.exists() {
        return Ok(Vec::new());
    }
    let mut paths = Vec::new();
    let entries =
        fs::read_dir(dir).with_context(|| format!("failed to list `{}`", dir.display()))?;
    for entry in entries {
        let path = entry
            .with_context(|| format!("failed to list `{}`", dir.display()))?
            .path();
        if path.extension().is_some_and(|e| e == DEFINITION_EXTENSION) {
            paths.push(path);
        }
    }
    Ok(paths)
}
