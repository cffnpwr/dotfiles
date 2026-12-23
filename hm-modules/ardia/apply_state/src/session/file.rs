use std::fs;
use std::io::ErrorKind;
use std::path::{Path, PathBuf};

use anyhow::{Context as _, bail};
use log::warn;
use serde::Deserialize;

use crate::json::write_json;
use crate::session::{SUPPORTED_VERSION, Session};
use crate::setting::Setting;
use crate::spec::Spec;

pub struct SessionFile {
    path: PathBuf,
    session: Session,
}

#[derive(Deserialize)]
struct VersionedDocument {
    version: u64,
}

enum SavedSession {
    Supported(Box<Session>),
    UnsupportedVersion,
    UnexpectedStructure(serde_json::Error),
}

impl SessionFile {
    pub fn read(path: impl Into<PathBuf>) -> anyhow::Result<Option<Self>> {
        let path = path.into();
        match SavedSession::read(&path)? {
            SavedSession::Supported(session) => Ok(Some(Self {
                path,
                session: *session,
            })),
            SavedSession::UnsupportedVersion => {
                warn!(
                    "{} is not version {SUPPORTED_VERSION}, the only supported version; the file is left unchanged",
                    path.display()
                );
                Ok(None)
            }
            SavedSession::UnexpectedStructure(error) => {
                warn!(
                    "{} has an unexpected structure ({error}); the file is left unchanged",
                    path.display()
                );
                Ok(None)
            }
        }
    }
}

impl Setting for SessionFile {
    fn warn_unapplicable(&self, spec: &Spec) -> anyhow::Result<()> {
        self.session
            .warn_undeclared_settings(&spec.undeclared_setting_defaults)
    }

    fn has_diff(&self, spec: &Spec) -> anyhow::Result<bool> {
        let mut declared = self.session.clone();
        declared.apply(spec)?;
        Ok(self.session != declared)
    }

    fn reload(&mut self) -> anyhow::Result<()> {
        let SavedSession::Supported(session) = SavedSession::read(&self.path)? else {
            bail!("{} was saved in an unsupported form", self.path.display());
        };
        self.session = *session;
        Ok(())
    }

    fn apply(&mut self, spec: &Spec) -> anyhow::Result<()> {
        self.session.apply(spec)
    }

    fn write(&self) -> anyhow::Result<()> {
        write_json(&self.path, &self.session)
    }
}

impl SavedSession {
    fn read(path: &Path) -> anyhow::Result<Self> {
        let text = match fs::read_to_string(path) {
            Ok(text) => text,
            // Ardiaはファイルが無い場合と同じ内容で初期化するため、既定の内容から作成
            Err(error) if error.kind() == ErrorKind::NotFound => {
                return Ok(Self::Supported(Box::default()));
            }
            Err(error) => {
                return Err(error).with_context(|| format!("failed to read `{}`", path.display()));
            }
        };
        let is_supported = serde_json::from_str::<VersionedDocument>(&text)
            .is_ok_and(|document| document.version == SUPPORTED_VERSION);
        if !is_supported {
            return Ok(Self::UnsupportedVersion);
        }
        Ok(match serde_json::from_str(&text) {
            Ok(session) => Self::Supported(session),
            Err(error) => Self::UnexpectedStructure(error),
        })
    }
}
