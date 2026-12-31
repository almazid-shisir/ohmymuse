#!/usr/bin/env bash
# Idempotent 1-command Meta Muse Rust Beast Mode bootstrapper.
# Installs everything persistently under $HOME (/home/hatch on Meta Muse).
# Flags:
#   --skip-native-files   Do not overwrite ~/IDENTITY.md .. ~/MEMORY.md
#   --skip-cargo-tools    Skip installing cargo-nextest / ohmyrust / deny / machete
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
TARGET_HOME="${HOME:-/home/hatch}"

SKIP_NATIVE=0
SKIP_CARGO_TOOLS=0
for arg in "$@"; do
  case "$arg" in
    --skip-native-files) SKIP_NATIVE=1 ;;
    --skip-cargo-tools)  SKIP_CARGO_TOOLS=1 ;;
    *) echo "Unknown flag: $arg" >&2; exit 2 ;;
  esac
done

echo "==> [1/7] Creating persistent directories under ${TARGET_HOME}"
mkdir -p \
  "${TARGET_HOME}/.pixi/bin" \
  "${TARGET_HOME}/.cache/pixi" \
  "${TARGET_HOME}/.cargo/bin" \
  "${TARGET_HOME}/.rustup" \
  "${TARGET_HOME}/.cache/sccache" \
  "${TARGET_HOME}/workspace/.tmp" \
  "${TARGET_HOME}/workspace/bin" \
  "${TARGET_HOME}/workspace/tools" \
  "${TARGET_HOME}/workspace/projects" \
  "${TARGET_HOME}/workspace/project-template" \
  "${TARGET_HOME}/workspace/custom-skills" \
  "${TARGET_HOME}/workspace/pixi-global" \
  "${TARGET_HOME}/memory/topics"

if [ "${SKIP_NATIVE}" -eq 0 ]; then
  echo "==> [2/7] Backing up existing native files and installing 6 lean Rust Beast files"
  BACKUP_DIR="${TARGET_HOME}/workspace/backups/pre-forge-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "${BACKUP_DIR}"
  for f in IDENTITY.md SOUL.md USER.md AGENTS.md TOOLS.md MEMORY.md; do
    if [ -f "${TARGET_HOME}/${f}" ]; then
      cp -a "${TARGET_HOME}/${f}" "${BACKUP_DIR}/${f}"
    fi
    cp -a "${REPO_ROOT}/native-files/${f}" "${TARGET_HOME}/${f}"
  done
  echo "    Backup saved to: ${BACKUP_DIR}"
else
  echo "==> [2/7] Skipping native files (--skip-native-files)"
fi

echo "==> [3/7] Installing helper scripts and project-template under ~/workspace/"
install -m 0755 "${REPO_ROOT}/scripts/rehydrate.sh" "${TARGET_HOME}/workspace/bin/rehydrate.sh"
install -m 0755 "${REPO_ROOT}/scripts/bd-safe.sh" "${TARGET_HOME}/workspace/bin/bd-safe.sh"
install -m 0755 "${REPO_ROOT}/scripts/verify.sh" "${TARGET_HOME}/workspace/bin/verify.sh"
install -m 0755 "${REPO_ROOT}/scripts/new-rust-project.sh" "${TARGET_HOME}/workspace/bin/new-rust-project.sh"

rm -rf "${TARGET_HOME}/workspace/project-template"
cp -a "${REPO_ROOT}/project-template" "${TARGET_HOME}/workspace/project-template"

# Idempotent ~/.bashrc hook
BASHRC_MARKER="# >>> muse-rust-beast-kit rehydrate >>>"
if [ ! -f "${TARGET_HOME}/.bashrc" ] || ! grep -Fq "${BASHRC_MARKER}" "${TARGET_HOME}/.bashrc"; then
  cat >> "${TARGET_HOME}/.bashrc" << 'EOF'

# >>> muse-rust-beast-kit rehydrate >>>
if [ -f "$HOME/workspace/bin/rehydrate.sh" ]; then
  source "$HOME/workspace/bin/rehydrate.sh"
fi
# <<< muse-rust-beast-kit rehydrate <<<
EOF
fi

# shellcheck source=/dev/null
source "${TARGET_HOME}/workspace/bin/rehydrate.sh"

echo "==> [4/7] Installing vendored ohmyrust custom skill (CLI-only, NO MCP) and Superpowers v7.1.0"
rm -rf "${TARGET_HOME}/workspace/custom-skills/ohmyrust"
cp -a "${REPO_ROOT}/custom-skills/ohmyrust" "${TARGET_HOME}/workspace/custom-skills/ohmyrust"

rm -rf "${TARGET_HOME}/workspace/tools/superpowers"
cp -a "${REPO_ROOT}/plugins/superpowers" "${TARGET_HOME}/workspace/tools/superpowers"

if command -v muse >/dev/null 2>&1; then
  echo "    Registering native Superpowers plugin with Meta Muse..."
  muse plugins install "${TARGET_HOME}/workspace/tools/superpowers" || true
  echo "    NOTE: Approve the plugin in Muse if prompted (muse plugins approve superpowers)."
else
  echo "    NOTE: 'muse' CLI not detected in this container (vendored files copied to ~/workspace/tools/superpowers)."
fi

echo "==> [5/7] Installing Pixi persistently into ${PIXI_HOME}/bin/pixi"
if [ ! -x "${PIXI_HOME}/bin/pixi" ]; then
  ARCH="$(uname -m)"
  case "${ARCH}" in
    x86_64)  PIXI_ASSET="pixi-x86_64-unknown-linux-musl.tar.gz" ;;
    aarch64) PIXI_ASSET="pixi-aarch64-unknown-linux-musl.tar.gz" ;;
    *) echo "Unsupported arch: ${ARCH}" >&2; exit 1 ;;
  esac
  TMP_TGZ="$(mktemp "${TMPDIR}/pixi.XXXXXX.tar.gz")"
  curl -fsSL "https://github.com/prefix-dev/pixi/releases/latest/download/${PIXI_ASSET}" -o "${TMP_TGZ}"
  tar -xzf "${TMP_TGZ}" -C "${PIXI_HOME}/bin"
  chmod +x "${PIXI_HOME}/bin/pixi"
  rm -f "${TMP_TGZ}"
fi

echo "==> [6/7] Installing locked Pixi global environment (Rust, sccache, Beads, ripgrep, sqlite, just)"
cp -a "${REPO_ROOT}/pixi-global/pixi.toml" "${TARGET_HOME}/workspace/pixi-global/pixi.toml"
cp -a "${REPO_ROOT}/pixi-global/pixi.lock" "${TARGET_HOME}/workspace/pixi-global/pixi.lock"
(cd "${TARGET_HOME}/workspace/pixi-global" && pixi install --locked)

# Re-source so pixi-global/.pixi/envs/default/bin and sccache are active
# shellcheck source=/dev/null
source "${TARGET_HOME}/workspace/bin/rehydrate.sh"

if [ "${SKIP_CARGO_TOOLS}" -eq 0 ]; then
  echo "==> [7/7] Installing Rust CLI tools into persistent ${CARGO_HOME}/bin (nextest, binstall, ohmyrust, deny, machete)"
  if ! command -v cargo-nextest >/dev/null 2>&1; then
    TMP_NT="$(mktemp "${TMPDIR}/nextest.XXXXXX.tar.gz")"
    curl -fsSL "https://get.nexte.st/latest/linux" -o "${TMP_NT}"
    tar -xzf "${TMP_NT}" -C "${CARGO_HOME}/bin"
    rm -f "${TMP_NT}"
  fi

  if ! command -v cargo-binstall >/dev/null 2>&1; then
    TMP_BI="$(mktemp "${TMPDIR}/binstall.XXXXXX.tgz")"
    curl -fsSL "https://github.com/cargo-bins/cargo-binstall/releases/latest/download/cargo-binstall-x86_64-unknown-linux-musl.tgz" -o "${TMP_BI}"
    tar -xzf "${TMP_BI}" -C "${CARGO_HOME}/bin"
    rm -f "${TMP_BI}"
  fi

  if ! command -v ohmyrust >/dev/null 2>&1; then
    cargo binstall --no-confirm ohmyrust || env RUSTC_WRAPPER="" cargo install --locked -j 2 --git https://github.com/agnogad/ohmyrust
  fi
  if ! command -v cargo-deny >/dev/null 2>&1; then
    cargo binstall --no-confirm cargo-deny || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-deny
  fi
  if ! command -v cargo-machete >/dev/null 2>&1; then
    cargo binstall --no-confirm cargo-machete || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-machete
  fi
else
  echo "==> [7/7] Skipping cargo tools (--skip-cargo-tools)"
fi

echo "==> Running final verification..."
"${TARGET_HOME}/workspace/bin/verify.sh"
