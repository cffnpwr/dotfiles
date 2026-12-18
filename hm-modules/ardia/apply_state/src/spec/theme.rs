use anyhow::{Context as _, ensure};
use serde::Deserialize;
use serde_json::Number;

use crate::session::theme::{
    ProfileTheme,
    ThemeLook,
    ThemeMode,
    ThemeStop,
    ThemeTexture,
    UnitInterval,
};

const MAX_STOP_COUNT: usize = 3;
const FULL_TURN_DEGREES: u16 = 360;
const HEX_COLOR_PREFIX: char = '#';

#[derive(Clone, Copy, Deserialize)]
#[serde(try_from = "u16")]
struct Degrees(u16);

#[derive(Deserialize)]
#[serde(try_from = "String")]
struct HexColor {
    red: u8,
    green: u8,
    blue: u8,
}

#[derive(Deserialize)]
#[serde(try_from = "Vec<HexColor>")]
struct StopColors(Vec<HexColor>);

#[derive(Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
struct DeclaredLook {
    colors: StopColors,
    intensity: UnitInterval,
    grain: UnitInterval,
    texture: ThemeTexture,
    translucency: UnitInterval,
    angle: Option<Degrees>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct DeclaredTheme {
    mode: ThemeMode,
    light: DeclaredLook,
    dark: Option<DeclaredLook>,
}

impl TryFrom<u16> for Degrees {
    type Error = anyhow::Error;

    fn try_from(value: u16) -> anyhow::Result<Self> {
        ensure!(
            value < FULL_TURN_DEGREES,
            "`{value}` is not an angle from 0 to {} degrees",
            FULL_TURN_DEGREES - 1
        );
        Ok(Self(value))
    }
}

impl TryFrom<String> for HexColor {
    type Error = anyhow::Error;

    fn try_from(text: String) -> anyhow::Result<Self> {
        let digits = text
            .strip_prefix(HEX_COLOR_PREFIX)
            .with_context(|| format!("color `{text}` does not start with `{HEX_COLOR_PREFIX}`"))?;
        let mut channels = [0; 3];
        hex::decode_to_slice(digits, &mut channels)
            .with_context(|| format!("color `{text}` is not in the form `#rrggbb`"))?;
        let [red, green, blue] = channels;
        Ok(Self { red, green, blue })
    }
}

impl TryFrom<Vec<HexColor>> for StopColors {
    type Error = anyhow::Error;

    fn try_from(colors: Vec<HexColor>) -> anyhow::Result<Self> {
        ensure!(
            (1..=MAX_STOP_COUNT).contains(&colors.len()),
            "a theme has from 1 to {MAX_STOP_COUNT} colors, but {} are given",
            colors.len()
        );
        Ok(Self(colors))
    }
}

impl From<&DeclaredLook> for ThemeLook {
    fn from(declared: &DeclaredLook) -> Self {
        let stops = declared.colors.0.iter();
        Self {
            stops: stops
                .map(|color| ThemeStop::from_rgb(color.red, color.green, color.blue))
                .collect(),
            intensity: declared.intensity,
            grain: declared.grain,
            texture: declared.texture,
            translucency: declared.translucency,
            angle: declared.angle.map(|degrees| Number::from(degrees.0)),
        }
    }
}

impl From<&DeclaredTheme> for ProfileTheme {
    fn from(declared: &DeclaredTheme) -> Self {
        Self {
            light: ThemeLook::from(&declared.light),
            mode: declared.mode,
            dark: declared.dark.as_ref().map(ThemeLook::from),
        }
    }
}
