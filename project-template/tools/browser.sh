#!/usr/bin/env bash
# Runs the Playwright tests of one part in a real browser. An acceptance test calls it after it started the app.
# Usage: tools/browser.sh tests/acceptance/<part> <address>        (runs every *.spec.ts in that folder)
# Pictures and traces of a failure go to .evidence/, and GitHub keeps them with the run.
# Exit 77: this computer has no browser. GitHub has one.
set -euo pipefail
[ "$#" = 2 ] || { echo "usage: tools/browser.sh tests/acceptance/<part> <address>" >&2; exit 2; }
top="$(git rev-parse --show-toplevel)"; specs="$(cd "$1" && pwd)"; part="$(basename "$specs")"
browser="${BROWSER_PATH:-$(command -v google-chrome || command -v chromium || true)}"
[ -n "$browser" ] || { echo "No browser on this computer. GitHub runs $part."; exit 77; }

version="$(sed -n 's/^playwright=//p' "$top/tools/versions" 2>/dev/null || true)"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
cp -R "$specs" "$work/specs"; cd "$work"
cat > playwright.config.ts <<CONFIG
import { defineConfig } from "@playwright/test";
export default defineConfig({
  testDir: "specs", outputDir: "$top/.evidence/$part", workers: 1, retries: 0, reporter: "list", timeout: 30_000,
  use: { baseURL: "$2", screenshot: "only-on-failure", trace: "retain-on-failure",
         launchOptions: { executablePath: "$browser", args: ["--no-sandbox"] } },
});
CONFIG
echo '{"private":true}' > package.json
PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install --silent --no-audit --no-fund "@playwright/test@${version:-latest}"
npx --no-install playwright test
