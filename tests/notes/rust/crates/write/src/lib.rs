use std::time::{SystemTime, UNIX_EPOCH};

use axum::extract::State;
use axum::http::StatusCode;
use axum::routing::post;
use axum::{Json, Router};
use notes_core::Store;
use serde::Deserialize;

#[derive(Debug, Deserialize)]
struct NewNote {
    text: String,
}

pub fn routes(store: Store) -> Router {
    Router::new().route("/notes", post(write)).with_state(store)
}

async fn write(State(store): State<Store>, Json(note): Json<NewNote>) -> StatusCode {
    if note.text.trim().is_empty() {
        return StatusCode::BAD_REQUEST;
    }
    match save(&store, &note.text, now()) {
        Ok(()) => StatusCode::CREATED,
        Err(_) => StatusCode::INTERNAL_SERVER_ERROR,
    }
}

fn now() -> i64 {
    let since = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default();
    i64::try_from(since.as_millis()).unwrap_or(i64::MAX)
}

fn save(store: &Store, text: &str, made: i64) -> rusqlite::Result<()> {
    store
        .lock()
        .execute(
            "insert into notes(text, made) values (?1, ?2)",
            (text, made),
        )
        .map(|_| ())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_note_is_saved_as_it_was_written() {
        let folder = tempfile::tempdir().unwrap();
        let store = Store::open(folder.path()).unwrap();
        save(&store, "it's 5 o'clock", 7).unwrap();
        let text: String = store
            .lock()
            .query_row("select text from notes", [], |r| r.get(0))
            .unwrap();
        assert_eq!(text, "it's 5 o'clock");
    }
}
