use std::ffi::CStr;
use std::path::PathBuf;
use std::time::{Duration, Instant};
use std::{env, thread};

use anyhow::{Context as _, ensure};
use nix::errno::Errno;
use nix::sys::signal::kill;
use nix::unistd::Pid;
use objc2_app_kit::NSRunningApplication;
use objc2_core_foundation::{CFDictionary, CFString, Type as _};
use objc2_foundation::NSString;
use objc2_io_kit::{
    IOObjectRelease,
    IORegistryEntryCreateCFProperty,
    IOServiceGetMatchingService,
    IOServiceMatching,
    kIOMainPortDefault,
};

use crate::platform::StatePaths;

pub const IS_EXTENSION_SUPPORTED: bool = true;
pub const IS_QUIT_SUPPORTED: bool = true;

const BUNDLE_ID: &str = "com.ardia.browser";
const HOME_VARIABLE: &str = "HOME";
const QUIT_POLL_INTERVAL: Duration = Duration::from_millis(500);
const PLATFORM_EXPERT_CLASS: &CStr = c"IOPlatformExpertDevice";
const MACHINE_ID_PROPERTY: &str = "IOPlatformUUID";
const NO_SERVICE: u32 = 0;

pub fn find_state_paths() -> anyhow::Result<StatePaths> {
    let home = env::var_os(HOME_VARIABLE)
        .with_context(|| format!("environment variable `{HOME_VARIABLE}` is not set"))?;
    let data_dir = PathBuf::from(home)
        .join("Library/Application Support")
        .join(BUNDLE_ID);
    Ok(StatePaths {
        session_file: data_dir.join("session.json"),
        chromium_dir: data_dir.join("Chromium"),
    })
}

#[expect(
    clippy::unnecessary_wraps,
    reason = "the Linux implementation of the same interface can fail"
)]
pub fn is_running() -> anyhow::Result<bool> {
    Ok(!find_process_ids(false).is_empty())
}

pub fn quit(timeout: Duration) -> anyhow::Result<bool> {
    let pids = find_process_ids(true);
    let deadline = Instant::now() + timeout;
    while Instant::now() < deadline {
        let mut has_running_process = false;
        for pid in &pids {
            has_running_process |= has_process(*pid)?;
        }
        if !has_running_process {
            return Ok(true);
        }
        thread::sleep(QUIT_POLL_INTERVAL);
    }
    Ok(false)
}

pub fn read_machine_id() -> anyhow::Result<String> {
    // SAFETY: クラス名はNUL終端の静的な文字列
    let matching = unsafe { IOServiceMatching(PLATFORM_EXPERT_CLASS.as_ptr()) }
        .context("failed to create a matching dictionary for IOPlatformExpertDevice")?;
    let matching: &CFDictionary = (*matching).as_ref();
    let matching = matching.retain();
    // SAFETY: メインポートはIOKitが提供する定数で、辞書の所有権は関数へ移動
    let service = unsafe { IOServiceGetMatchingService(kIOMainPortDefault, Some(matching)) };
    ensure!(service != NO_SERVICE, "IOPlatformExpertDevice is not found");

    let key = CFString::from_static_str(MACHINE_ID_PROPERTY);
    // SAFETY: serviceは直前に取得した有効なレジストリエントリ
    let property = unsafe { IORegistryEntryCreateCFProperty(service, Some(&key), None, 0) };
    IOObjectRelease(service);
    let property = property.context("IOPlatformExpertDevice does not have IOPlatformUUID")?;
    let machine_id = property
        .downcast_ref::<CFString>()
        .context("IOPlatformUUID is not a string")?;
    Ok(machine_id.to_string())
}

fn find_process_ids(terminates: bool) -> Vec<i32> {
    let bundle_id = NSString::from_str(BUNDLE_ID);
    let apps = NSRunningApplication::runningApplicationsWithBundleIdentifier(&bundle_id);
    let mut pids = Vec::new();
    for app in apps.to_vec() {
        if terminates {
            app.terminate();
        }
        pids.push(app.processIdentifier());
    }
    pids
}

// NSRunningApplicationの状態はランループを実行しないと更新されないため、プロセスの有無を直接確認
fn has_process(pid: i32) -> anyhow::Result<bool> {
    // シグナルにNoneを渡すと、送信せずにプロセスの有無だけを確認
    match kill(Pid::from_raw(pid), None) {
        Ok(()) => Ok(true),
        Err(Errno::ESRCH) => Ok(false),
        Err(error) => Err(error).with_context(|| format!("failed to check process {pid}")),
    }
}
