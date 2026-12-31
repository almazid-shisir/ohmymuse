#!/usr/bin/env bash
# Universal Full-Stack Project Scaffolder for Meta Muse (v3).
# Usage: new-fullstack-project.sh <PROJECT_NAME> [rust|python|web|fullstack]
set -euo pipefail

export HOME="${HOME:-/home/hatch}"
if [ -f "${HOME}/workspace/bin/rehydrate.sh" ]; then
  # shellcheck source=/dev/null
  source "${HOME}/workspace/bin/rehydrate.sh"
fi

PROJECT_NAME="${1:?Usage: new-fullstack-project.sh <PROJECT_NAME> [rust|python|web|fullstack]}"
STACK="${2:-fullstack}"

if [[ ! "${PROJECT_NAME}" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
  echo "ERROR: PROJECT_NAME must match ^[a-zA-Z0-9][a-zA-Z0-9_-]*$" >&2
  exit 2
fi

case "${STACK}" in
  rust)
    exec "${HOME}/workspace/bin/new-rust-project.sh" "${PROJECT_NAME}" workspace
    ;;
  python|web|fullstack)
    ;;
  *)
    echo "ERROR: STACK must be one of: rust, python, web, fullstack" >&2
    exit 2
    ;;
esac

PROJ_DIR="${HOME}/workspace/projects/${PROJECT_NAME}"
if [ -e "${PROJ_DIR}" ]; then
  echo "ERROR: ${PROJ_DIR} already exists." >&2
  exit 1
fi

mkdir -p "${PROJ_DIR}/tests" "${PROJ_DIR}/docs/solutions"
cd "${PROJ_DIR}"
git init -q

cp -a "${HOME}/workspace/project-template/justfile" "${PROJ_DIR}/justfile"
cp -a "${HOME}/workspace/project-template/SPEC.md.template" "${PROJ_DIR}/SPEC.md"
cp -a "${HOME}/workspace/project-template/SPEC-delta.md.template" "${PROJ_DIR}/SPEC-delta.md.template"
cp -a "${HOME}/workspace/project-template/docs/solutions/README.md" "${PROJ_DIR}/docs/solutions/README.md"
cp -a "${HOME}/workspace/project-template/docs/solutions/index.yml" "${PROJ_DIR}/docs/solutions/index.yml"

if [ "${STACK}" = "python" ] || [ "${STACK}" = "fullstack" ]; then
  mkdir -p "${PROJ_DIR}/backend"
  if command -v uv >/dev/null 2>&1; then
    (cd "${PROJ_DIR}/backend" && uv init --no-workspace -q || true)
  fi
fi

if [ "${STACK}" = "web" ] || [ "${STACK}" = "fullstack" ]; then
  mkdir -p "${PROJ_DIR}/frontend"
fi

if [ "${STACK}" = "fullstack" ]; then
  mkdir -p "${PROJ_DIR}/crates"
fi

"${HOME}/workspace/bin/bd-safe.sh" init >/dev/null 2>&1 || true

sha256sum SPEC.md > .verifier.sha256

echo "Created ${STACK} project at ${PROJ_DIR}"
echo "Next: populate SPEC.md, add acceptance tests under tests/, run 'just lock', and create Beads tasks via 'just bd create ...'"
