mod chromium_profile;
mod extension;
mod json;
mod platform;
mod preference;
mod session;
mod setting;
mod spec;

use std::path::PathBuf;
use std::time::Duration;

use anyhow::ensure;
use clap::Parser;
use env_logger::Env;
use log::warn;

use crate::setting::read_settings;
use crate::spec::{Spec, SpecPaths};

const LOG_LEVEL_VARIABLE: &str = "RUST_LOG";
const DEFAULT_LOG_LEVEL: &str = "info";
const QUIT_TIMEOUT: Duration = Duration::from_secs(30);

#[derive(Parser)]
struct Arguments {
    #[arg(long)]
    session_settings: PathBuf,
    #[arg(long)]
    undeclared_setting_defaults: PathBuf,
    #[arg(long)]
    profiles: PathBuf,
    #[arg(long)]
    preferences: PathBuf,
    #[arg(long)]
    extensions: PathBuf,
    #[arg(long)]
    quit_running: bool,
}

fn main() -> anyhow::Result<()> {
    let env = Env::default().filter_or(LOG_LEVEL_VARIABLE, DEFAULT_LOG_LEVEL);
    env_logger::init_from_env(env);

    let args = Arguments::parse();
    let spec = Spec::read(&SpecPaths {
        session_settings: &args.session_settings,
        undeclared_setting_defaults: &args.undeclared_setting_defaults,
        profiles: &args.profiles,
        preferences: &args.preferences,
        extensions: &args.extensions,
    })?;
    ensure!(
        platform::IS_EXTENSION_SUPPORTED || spec.extensions.is_empty(),
        "extensions are not supported on this operating system"
    );
    ensure!(
        platform::IS_QUIT_SUPPORTED || !args.quit_running,
        "quitting Ardia is not supported on this operating system"
    );

    let paths = platform::find_state_paths()?;
    let mut settings = read_settings(&paths)?;
    for setting in &settings {
        setting.warn_unapplicable(&spec)?;
    }
    let mut has_diff = false;
    for setting in &settings {
        has_diff |= setting.has_diff(&spec)?;
    }
    if !has_diff {
        return Ok(());
    }
    if platform::is_running()? {
        if !args.quit_running {
            warn!("Ardia is running; saved state is left unchanged until the next activation");
            return Ok(());
        }
        if !platform::quit(QUIT_TIMEOUT)? {
            warn!(
                "Ardia did not quit within {} seconds; saved state is left unchanged",
                QUIT_TIMEOUT.as_secs()
            );
            return Ok(());
        }
        // Ardiaが終了時に保存した状態を読み込み
        for setting in &mut settings {
            setting.reload()?;
        }
    }

    for setting in &mut settings {
        setting.apply(&spec)?;
        setting.write()?;
    }
    Ok(())
}
