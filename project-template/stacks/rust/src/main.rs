fn status() -> &'static str {
    "ok"
}

fn main() {
    println!("{}", status());
}

#[cfg(test)]
mod tests {
    use super::status;

    #[test]
    fn reports_ok() {
        assert_eq!(status(), "ok");
    }
}
