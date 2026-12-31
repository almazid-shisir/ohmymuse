use axum::Router;
use axum::response::Html;
use axum::routing::get;
use notes_core::Store;

const PAGE: &str = include_str!("page.html");

pub fn routes(_store: Store) -> Router {
    Router::new().route("/", get(|| async { Html(PAGE) }))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_page_has_the_agreed_labels() {
        for label in ["Note", "Save", "Search"] {
            assert!(PAGE.contains(label), "{label} is missing");
        }
    }
}
