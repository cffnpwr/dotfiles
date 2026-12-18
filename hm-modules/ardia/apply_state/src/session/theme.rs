use std::f64::consts::TAU;

use anyhow::ensure;
use serde::{Deserialize, Serialize, Serializer};
use serde_json::Number;

const OPAQUE_ALPHA: UnitInterval = UnitInterval(1.0);
const PAD_CENTER: f64 = 0.5;
const PAD_RADIUS: f64 = 0.5;
const MIDDLE_LIGHTNESS: f64 = 0.5;
const HUE_SECTOR_COUNT: f64 = 6.0;
const GREEN_HUE_SECTOR: f64 = 2.0;
const BLUE_HUE_SECTOR: f64 = 4.0;

#[derive(Clone, Copy, PartialEq, Deserialize, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum ThemeTexture {
    Grain,
    Sand,
    Denim,
    Tweed,
}

#[derive(Clone, Copy, PartialEq, Deserialize, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum ThemeMode {
    Auto,
    Light,
    Dark,
}

#[derive(Clone, Copy, PartialEq, Deserialize)]
#[serde(try_from = "f64")]
pub struct UnitInterval(f64);

#[derive(Clone, PartialEq, Serialize, Deserialize)]
pub struct ThemeColor {
    r: UnitInterval,
    g: UnitInterval,
    b: UnitInterval,
    a: UnitInterval,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
pub struct ThemeStop {
    color: ThemeColor,
    x: UnitInterval,
    y: UnitInterval,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
pub struct ThemeLook {
    pub stops: Vec<ThemeStop>,
    pub intensity: UnitInterval,
    pub grain: UnitInterval,
    pub texture: ThemeTexture,
    pub translucency: UnitInterval,
    // Ardiaは角度を0以上360未満の小数で保存
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub angle: Option<Number>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
pub struct ProfileTheme {
    #[serde(flatten)]
    pub light: ThemeLook,
    pub mode: ThemeMode,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub dark: Option<ThemeLook>,
}

impl Serialize for UnitInterval {
    // Ardiaが保存する値と一致させるため、JavaScriptと同じく整数値を小数点なしで出力
    fn serialize<S: Serializer>(&self, serializer: S) -> Result<S::Ok, S::Error> {
        if self.0 <= 0.0 {
            serializer.serialize_u8(0)
        } else if self.0 >= 1.0 {
            serializer.serialize_u8(1)
        } else {
            serializer.serialize_f64(self.0)
        }
    }
}

impl TryFrom<f64> for UnitInterval {
    type Error = anyhow::Error;

    fn try_from(value: f64) -> anyhow::Result<Self> {
        ensure!(
            (0.0..=1.0).contains(&value),
            "`{value}` is outside the range from 0 to 1"
        );
        Ok(Self(value))
    }
}

impl ThemeStop {
    // Ardiaの配色の編集画面が色相と彩度から決める位置を再現
    pub fn from_rgb(red: u8, green: u8, blue: u8) -> Self {
        let [r, g, b] = [red, green, blue].map(|channel| f64::from(channel) / f64::from(u8::MAX));
        let strongest = red.max(green).max(blue);
        let max = r.max(g).max(b);
        let min = r.min(g).min(b);
        let chroma = max - min;
        let color = ThemeColor {
            r: UnitInterval(r),
            g: UnitInterval(g),
            b: UnitInterval(b),
            a: OPAQUE_ALPHA,
        };
        if strongest == red.min(green).min(blue) {
            return Self {
                color,
                x: UnitInterval(PAD_CENTER),
                y: UnitInterval(PAD_CENTER),
            };
        }

        let lightness = f64::midpoint(max, min);
        let saturation = if lightness > MIDDLE_LIGHTNESS {
            chroma / (2.0 - max - min)
        } else {
            chroma / (max + min)
        };
        let hue_sector = if strongest == red {
            ((g - b) / chroma).rem_euclid(HUE_SECTOR_COUNT)
        } else if strongest == green {
            (b - r) / chroma + GREEN_HUE_SECTOR
        } else {
            (r - g) / chroma + BLUE_HUE_SECTOR
        };
        let hue_angle = hue_sector / HUE_SECTOR_COUNT * TAU;
        Self {
            color,
            x: UnitInterval(PAD_CENTER + PAD_RADIUS * saturation * hue_angle.cos()),
            y: UnitInterval(PAD_CENTER + PAD_RADIUS * saturation * hue_angle.sin()),
        }
    }
}
