use serde::Deserialize;

#[derive(Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct SessionSettings {
    pub custom_site_searches: Option<Vec<SiteSearch>>,
    pub cli_control: Option<bool>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SiteSearch {
    pub id: String,
    pub name: String,
    pub keyword: String,
    pub url: String,
}
