use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::session::presence::Presence;
use crate::session::theme::ProfileTheme;
use crate::spec::ProfileColor;

pub const DEFAULT_PROFILE_ID: &str = "default";

const DEFAULT_PROFILE_NAME: &str = "Personal";

#[derive(Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Profile {
    pub id: String,
    pub name: String,
    pub color: ProfileColor,
    pub icon: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub switcher_dot: Option<bool>,
    #[serde(default)]
    pub created_at: u64,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub data_id: Option<String>,
    #[serde(default, skip_serializing_if = "Presence::is_absent")]
    pub theme: Presence<ProfileTheme>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub preset_themes: Option<BTreeMap<ProfileColor, ProfileTheme>>,
    #[serde(default, skip_serializing_if = "Presence::is_absent")]
    pub seen_theme: Presence<ProfileTheme>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub seen_color: Option<ProfileColor>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pinned_collapsed: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub share_top_apps: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub sync_tabs: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub password_manager: Option<String>,
    #[serde(flatten)]
    pub rest: Map<String, Value>,
}

impl Default for Profile {
    fn default() -> Self {
        Self {
            id: DEFAULT_PROFILE_ID.to_owned(),
            name: DEFAULT_PROFILE_NAME.to_owned(),
            color: ProfileColor::Plum,
            icon: None,
            switcher_dot: None,
            created_at: 0,
            data_id: None,
            theme: Presence::Absent,
            preset_themes: Some(BTreeMap::new()),
            seen_theme: Presence::Null,
            seen_color: Some(ProfileColor::Plum),
            pinned_collapsed: None,
            share_top_apps: None,
            sync_tabs: None,
            password_manager: None,
            rest: Map::new(),
        }
    }
}

impl Profile {
    pub fn new(id: impl Into<String>, color: ProfileColor, created_at: u64) -> Self {
        Self {
            id: id.into(),
            name: String::new(),
            color,
            created_at,
            seen_color: Some(color),
            ..Self::default()
        }
    }

    pub fn rename(&mut self, name: impl Into<String>) {
        self.name = name.into();
    }

    // Ardiaと同じく、アイコンを変更した場合はプロファイル切り替えの点の表示を解除
    pub fn set_icon(&mut self, icon: Option<String>) {
        if self.icon != icon {
            self.switcher_dot = None;
        }
        self.icon = icon;
    }

    // Ardiaの配色の編集画面と同じく、色ごとの配色の保存と確認済みの記録を同時に更新
    pub fn set_theme(&mut self, color: ProfileColor, theme: ProfileTheme) {
        self.preset_themes
            .get_or_insert_default()
            .insert(color, theme.clone());
        self.show(color, Some(theme));
    }

    // Ardiaの画面で色を選んだ場合と同じく、その色に保存された配色を表示
    pub fn choose_color(&mut self, color: ProfileColor) {
        if self.color == color {
            return;
        }
        let theme = self
            .preset_themes
            .as_ref()
            .and_then(|preset_themes| preset_themes.get(&color).cloned());
        self.show(color, theme);
    }

    fn show(&mut self, color: ProfileColor, theme: Option<ProfileTheme>) {
        self.color = color;
        self.theme = Presence::from(theme.clone());
        self.seen_theme = Presence::from(theme);
        self.seen_color = Some(color);
    }
}
