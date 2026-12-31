#!/usr/bin/env bash
# Phase 3: 1-command Rust project bootstrapper with ohmyrust, Pixi lock, Real Beads, and .verifier.sha256 (v4).
# Usage: new-rust-project.sh <project_name> [workspace|service|cli|lib]
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <project_name> [workspace|service|cli|lib]" >&2
  exit 2
fi

PROJECT_NAME="$1"
KIND="${2:-workspace}"

if ! [[ "${PROJECT_NAME}" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
  echo "ERROR: Invalid project name '${PROJECT_NAME}'. Use letters, digits, hyphens, or underscores only." >&2
  exit 2
fi

TARGET_HOME="${HOME:-/home/hatch}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -f "${TARGET_HOME}/workspace/bin/rehydrate.sh" ]; then
  # shellcheck source=/dev/null
  source "${TARGET_HOME}/workspace/bin/rehydrate.sh"
fi

PROJECTS_DIR="${TARGET_HOME}/workspace/projects"
PROJECT_DIR="${PROJECTS_DIR}/${PROJECT_NAME}"
mkdir -p "${PROJECTS_DIR}"

if [ -d "${PROJECT_DIR}" ]; then
  echo "ERROR: ${PROJECT_DIR} already exists." >&2
  exit 1
fi

if [ -d "${TARGET_HOME}/workspace/project-template" ]; then
  TEMPLATE_DIR="${TARGET_HOME}/workspace/project-template"
elif [ -d "$(cd "${SCRIPT_DIR}/.." && pwd)/project-template" ]; then
  TEMPLATE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)/project-template"
else
  echo "ERROR: project-template directory not found. Run scripts/bootstrap.sh first." >&2
  exit 1
fi

echo "==> Scaffolding ${PROJECT_NAME} (${KIND}) via ohmyrust"
ohmyrust new "${KIND}" "${PROJECT_NAME}" --cwd "${PROJECTS_DIR}" --ci github

cd "${PROJECT_DIR}"

cp -a "${TEMPLATE_DIR}/pixi.toml" ./pixi.toml
cp -a "${TEMPLATE_DIR}/pixi.lock" ./pixi.lock
sed -i "s/rust-project-template/${PROJECT_NAME}/g" ./pixi.toml
cp -a "${TEMPLATE_DIR}/SPEC.md.template" ./SPEC.md
cp -a "${TEMPLATE_DIR}/SPEC-delta.md.template" ./SPEC-delta.md.template
cp -a "${TEMPLATE_DIR}/justfile" ./justfile
mkdir -p ./docs/solutions ./tests
cp -a "${TEMPLATE_DIR}/docs/solutions/README.md" ./docs/solutions/README.md
cp -a "${TEMPLATE_DIR}/docs/solutions/index.yml" ./docs/solutions/index.yml
if [ ! -f ./tests/acceptance_smoke.rs ]; then
  cp -a "${TEMPLATE_DIR}/tests/acceptance_smoke.rs" ./tests/acceptance_smoke.rs
fi

for ign in "decisions.tsv" ".audit/" ".worktrees/" ".evidence/"; do
  if [ ! -f .gitignore ] || ! grep -Fqx "${ign}" .gitignore; then
    printf '%s\n' "${ign}" >> .gitignore
  fi
done

echo "==> Locking SPEC.md and tests/ with .verifier.sha256"
{
  printf '%s\0' SPEC.md
  if [ -d tests ]; then
    find tests -maxdepth 3 -type f -name '*.rs' -print0
  fi
} | LC_ALL=C sort -z | xargs -0 -r sha256sum > .verifier.sha256

if [ ! -d .git ]; then
  git init -q -b main
fi
if ! git config user.name >/dev/null 2>&1; then
  git config user.name "Meta Muse Agent"
fi
if ! git config user.email >/dev/null 2>&1; then
  git config user.email "muse@local.invalid"
fi
git add -A
git commit -q -m "chore: bootstrap ${PROJECT_NAME} with ohmyrust, pixi, beads, and verifier lock"

echo "==> Initializing Real Beads (Embedded Dolt)"
if [ -x "${TARGET_HOME}/workspace/bin/bd-safe.sh" ]; then
  "${TARGET_HOME}/workspace/bin/bd-safe.sh" init >/dev/null 2>&1 || echo "WARN: bd init skipped (check bd version)" >&2
else
  bd init >/dev/null 2>&1 || true
fi

echo "==> Project ready at: ${PROJECT_DIR}"
echo "    Verify lock: sha256sum -c .verifier.sha256"
echo "    Next step:   Paste your frozen SPEC.md, add acceptance tests, run 'just lock', and create Beads tasks via 'just bd create ...'"
