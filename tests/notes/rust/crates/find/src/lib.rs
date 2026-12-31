use axum::extract::{Query, State};
use axum::http::StatusCode;
use axum::routing::get;
use axum::{Json, Router};
use notes_core::Store;
use serde::{Deserialize, Serialize};

#[derive(Debug, Deserialize)]
struct Search {
    #[serde(default)]
    q: String,
}

#[derive(Debug, PartialEq, Eq, Serialize)]
struct Note {
    id: i64,
    text: String,
    made: i64,
}

pub fn routes(store: Store) -> Router {
    Router::new().route("/notes", get(list)).with_state(store)
}

async fn list(
    State(store): State<Store>,
    Query(search): Query<Search>,
) -> Result<Json<Vec<Note>>, StatusCode> {
    find(&store, &search.q)
        .map(Json)
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)
}

fn find(store: &Store, word: &str) -> rusqlite::Result<Vec<Note>> {
    let word = word
        .replace('\\', "\\\\")
        .replace('%', "\\%")
        .replace('_', "\\_");
    let connection = store.lock();
    let mut query = connection.prepare_cached(
        "select id, text, made from notes where text like '%' || ?1 || '%' escape '\\' order by made desc, id desc",
    )?;
    query
        .query_map([word], |row| {
            Ok(Note {
                id: row.get(0)?,
                text: row.get(1)?,
                made: row.get(2)?,
            })
        })?
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_percent_sign_is_only_a_sign() {
        let folder = tempfile::tempdir().unwrap();
        let store = Store::open(folder.path()).unwrap();
        store
            .lock()
            .execute(
                "insert into notes(text, made) values ('50% off', 1), ('milk', 2)",
                [],
            )
            .unwrap();
        let found = find(&store, "%").unwrap();
        assert_eq!(
            found,
            vec![Note {
                id: 1,
                text: "50% off".to_owned(),
                made: 1
            }]
        );
    }
}
