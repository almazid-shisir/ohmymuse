use std::env;
use std::error::Error;
use std::net::Ipv4Addr;
use std::path::PathBuf;

use axum::Router;
use axum::routing::get;
use notes_core::Store;
use tokio::net::TcpListener;

fn app(store: &Store) -> Router {
    Router::new()
        .route("/health", get(|| async { "ok" }))
        .merge(notes_write::routes(store.clone()))
        .merge(notes_find::routes(store.clone()))
        .merge(notes_page::routes(store.clone()))
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    let folder = PathBuf::from(env::var("NOTES_DATA").unwrap_or_else(|_| ".".to_owned()));
    let port: u16 = env::var("NOTES_PORT")
        .unwrap_or_else(|_| "8080".to_owned())
        .parse()?;
    let store = Store::open(&folder)?;
    let listener = TcpListener::bind((Ipv4Addr::LOCALHOST, port)).await?;
    axum::serve(listener, app(&store)).await?;
    Ok(())
}
