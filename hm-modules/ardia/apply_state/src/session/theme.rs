use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};

use crate::spec::theme::{DeclaredLook, DeclaredTheme, HexColor};

const STOP_POSITION: f64 = 0.5;

#[derive(Clone, PartialEq, Serialize, Deserialize)]
pub struct ProfileTheme {
    #[serde(flatten)]
    look: ThemeLook,
    mode: ThemeMode,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    dark: Option<DarkLook>,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct DarkLook {
    #[serde(flatten)]
    look: ThemeLook,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct ThemeLook {
    stops: Vec<ThemeStop>,
    intensity: f64,
    grain: f64,
    texture: ThemeTexture,
    translucency: f64,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct ThemeStop {
    color: ThemeColor,
    x: f64,
    y: f64,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct ThemeColor {
    #[serde(rename = "r")]
    red: f64,
    #[serde(rename = "g")]
    green: f64,
    #[serde(rename = "b")]
    blue: f64,
    #[serde(rename = "a")]
    alpha: f64,
    #[serde(flatten)]
    rest: Map<String, Value>,
}

#[derive(Clone, Copy, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
enum ThemeTexture {
    Grain,
    Sand,
    Denim,
    Tweed,
}

#[derive(Clone, Copy, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
enum ThemeMode {
    Auto,
    Light,
    Dark,
}

impl From<&DeclaredTheme> for ProfileTheme {
    fn from(declared: &DeclaredTheme) -> Self {
        Self {
            look: ThemeLook::from(&declared.light),
            mode: ThemeMode::Auto,
            dark: Some(DarkLook {
                look: ThemeLook::from(&declared.dark),
                rest: Map::new(),
            }),
            rest: Map::new(),
        }
    }
}

impl From<&DeclaredLook> for ThemeLook {
    fn from(declared: &DeclaredLook) -> Self {
        Self {
            stops: declared.colors.iter().map(ThemeStop::from).collect(),
            intensity: declared.intensity,
            grain: 0.0,
            texture: ThemeTexture::Grain,
            translucency: declared.translucency,
        }
    }
}

impl From<&HexColor> for ThemeStop {
    fn from(declared: &HexColor) -> Self {
        Self {
            color: ThemeColor::from(declared),
            x: STOP_POSITION,
            y: STOP_POSITION,
            rest: Map::new(),
        }
    }
}

impl From<&HexColor> for ThemeColor {
    fn from(declared: &HexColor) -> Self {
        let to_ratio = |channel| f64::from(channel) / f64::from(u8::MAX);
        Self {
            red: to_ratio(declared.red),
            green: to_ratio(declared.green),
            blue: to_ratio(declared.blue),
            alpha: 1.0,
            rest: Map::new(),
        }
    }
}
