mod apply;
mod extension;
mod json;
mod platform;
mod preference;
mod session;
mod spec;

use std::path::PathBuf;

use clap::Parser;
use env_logger::Env;

use crate::apply::apply;
use crate::spec::{Spec, SpecPaths};

const LOG_LEVEL_VARIABLE: &str = "RUST_LOG";
const DEFAULT_LOG_LEVEL: &str = "info";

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
    apply(&spec, args.quit_running)
}
