#!/usr/bin/env bash
# Runs the browser tests of one part. Its acceptance test calls this after it started the app.
# Usage: tools/browser.sh tests/acceptance/<part> <address>        (runs every *.spec.ts in that folder)
# On Muse Bloodwright runs them first, because it is quick. What it does not pass, Playwright decides.
# On GitHub Playwright runs them in Chrome. Pictures and traces of a failure go to .evidence/.
# Exit 77: this computer has no browser. GitHub has one.
set -euo pipefail
[ "$#" = 2 ] || { echo "usage: tools/browser.sh tests/acceptance/<part> <address>" >&2; exit 2; }
top="$(git rev-parse --show-toplevel)"; specs="$(cd "$1" && pwd)"; part="$(basename "$specs")"
browser="${BROWSER_PATH:-$(command -v google-chrome || command -v chromium || true)}"
[ -n "$browser" ] || { echo "No browser on this computer. GitHub runs $part."; exit 77; }

work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
cp -R "$specs" "$work/specs"; [ ! -d "$specs/../lib" ] || cp -R "$specs/../lib" "$work/lib"
cd "$work"; echo '{"private":true,"type":"module"}' > package.json
version="$(sed -n 's/^playwright=//p' "$top/tools/versions" 2>/dev/null || true)"
here="$HOME/workspace/node-tools/node_modules"
if [ -n "$version" ] && [ "$(jq -r .version "$here/@playwright/test/package.json" 2>/dev/null)" = "$version" ]; then ln -s "$here" node_modules
else PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install --silent --no-audit --no-fund "@playwright/test@${version:-latest}"; fi

if [ -z "${GITHUB_ACTIONS:-}" ] && command -v bloodwright >/dev/null; then
  printf 'export default { testDir: "specs", timeout: 30000, workers: 1, use: { baseURL: "%s" } };\n' "$2" > bloodwright.config.ts
  if out="$(bloodwright test --config bloodwright.config.ts --executable-path "$browser" --no-sandbox 2>&1)"; then
    echo "$out"; echo "Bloodwright passed $part. GitHub runs it in Chrome with Playwright."; exit 0
  fi
  echo "Bloodwright did not pass $part, so Playwright decides."
fi
cat > playwright.config.ts <<CONFIG
import { defineConfig } from "@playwright/test";
export default defineConfig({
  testDir: "specs", outputDir: "$top/.evidence/$part", workers: 1, retries: 0, reporter: "list", timeout: 30_000,
  use: { baseURL: "$2", screenshot: "only-on-failure", trace: "retain-on-failure",
         launchOptions: { executablePath: "$browser", args: ["--no-sandbox"] } },
});
CONFIG
npx --no-install playwright test
