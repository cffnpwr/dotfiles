use anyhow::Context as _;
use serde::Deserialize;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DeclaredTheme {
    pub light: DeclaredLook,
    pub dark: DeclaredLook,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DeclaredLook {
    pub colors: Vec<HexColor>,
    pub intensity: f64,
    pub translucency: f64,
}

#[derive(Deserialize)]
#[serde(try_from = "String")]
pub struct HexColor {
    pub red: u8,
    pub green: u8,
    pub blue: u8,
}

impl TryFrom<String> for HexColor {
    type Error = anyhow::Error;

    fn try_from(text: String) -> anyhow::Result<Self> {
        let mut channels = [0; 3];
        text.strip_prefix('#')
            .and_then(|digits| hex::decode_to_slice(digits, &mut channels).ok())
            .with_context(|| format!("color `{text}` is not in the form `#rrggbb`"))?;
        let [red, green, blue] = channels;
        Ok(Self { red, green, blue })
    }
}
