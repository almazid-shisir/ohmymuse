use std::path::Path;
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};

use rusqlite::Connection;

#[derive(Debug, thiserror::Error)]
#[error("the database cannot be opened: {0}")]
pub struct OpenError(#[from] rusqlite::Error);

/// The notes of one person, in one file.
#[derive(Debug, Clone)]
pub struct Store(Arc<Mutex<Connection>>);

impl Store {
    pub fn open(folder: &Path) -> Result<Self, OpenError> {
        let connection = Connection::open(folder.join("notes.db"))?;
        connection.execute_batch(
            "create table if not exists notes(id INTEGER PRIMARY KEY, text TEXT NOT NULL, made INTEGER NOT NULL)",
        )?;
        Ok(Self(Arc::new(Mutex::new(connection))))
    }

    pub fn lock(&self) -> MutexGuard<'_, Connection> {
        self.0.lock().unwrap_or_else(PoisonError::into_inner)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_old_database_opens_again() {
        let folder = tempfile::tempdir().unwrap();
        let store = Store::open(folder.path()).unwrap();
        store
            .lock()
            .execute("insert into notes(text, made) values ('a', 1)", [])
            .unwrap();
        drop(store);
        let again = Store::open(folder.path()).unwrap();
        let count: i64 = again
            .lock()
            .query_row("select count(*) from notes", [], |r| r.get(0))
            .unwrap();
        assert_eq!(count, 1);
    }
}
