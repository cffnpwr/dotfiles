use serde::de::{DeserializeOwned, Error as _};
use serde::{Deserialize, Deserializer, Serialize, Serializer};
use serde_json::{Map, Value};

pub trait Row {
    fn id(&self) -> &str;
}

#[derive(Clone, Copy, PartialEq)]
enum RowForm {
    List,
    Table,
}

#[derive(Clone, PartialEq)]
pub struct Rows<T> {
    form: RowForm,
    pub items: Vec<T>,
}

#[derive(Deserialize)]
#[serde(untagged)]
enum SavedRows {
    List(Vec<Value>),
    Table(Map<String, Value>),
}

impl<'de, T: Row + DeserializeOwned> Deserialize<'de> for Rows<T> {
    fn deserialize<D: Deserializer<'de>>(deserializer: D) -> Result<Self, D::Error> {
        let (form, values) = match SavedRows::deserialize(deserializer)? {
            SavedRows::List(values) => (RowForm::List, values),
            SavedRows::Table(table) => {
                let mut values = Vec::with_capacity(table.len());
                for (key, value) in table {
                    let id = value.get("id").and_then(Value::as_str);
                    if id != Some(&key) {
                        return Err(D::Error::custom(format!(
                            "row `{key}` is not stored under its id"
                        )));
                    }
                    values.push(value);
                }
                (RowForm::Table, values)
            }
        };
        let items = values
            .into_iter()
            .map(serde_json::from_value)
            .collect::<Result<_, _>>()
            .map_err(D::Error::custom)?;
        Ok(Self { form, items })
    }
}

impl<T> Default for Rows<T> {
    fn default() -> Self {
        // Ardiaが保存する形式に合わせ、Linuxではテーブル、macOSでは配列
        let form = if cfg!(target_os = "linux") {
            RowForm::Table
        } else {
            RowForm::List
        };
        Self {
            form,
            items: Vec::new(),
        }
    }
}

impl<T: Row + Serialize> Serialize for Rows<T> {
    fn serialize<S: Serializer>(&self, serializer: S) -> Result<S::Ok, S::Error> {
        match self.form {
            RowForm::List => serializer.collect_seq(&self.items),
            RowForm::Table => serializer.collect_map(self.items.iter().map(|row| (row.id(), row))),
        }
    }
}
