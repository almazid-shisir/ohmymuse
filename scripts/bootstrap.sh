#!/usr/bin/env bash
# Sets up a Muse computer in one command (v5). Safe to run again.
# Installs everything persistently under $HOME (/home/hatch on Meta Muse).
# Flags:
#   --skip-native-files   Leave ~/IDENTITY.md .. ~/MEMORY.md alone
#   --skip-cargo-tools    Skip installing cargo-nextest / ohmyrust / deny / machete / mutants
#   --skip-egress-check   Skip initial HTTPS egress preflight check
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

export HOME="${HOME:-/home/hatch}"
export USER="${USER:-$(id -un 2>/dev/null || echo root)}"

SKIP_NATIVE=0
SKIP_CARGO_TOOLS=0
SKIP_EGRESS=0
for arg in "$@"; do
  case "$arg" in
    --skip-native-files) SKIP_NATIVE=1 ;;
    --skip-cargo-tools)  SKIP_CARGO_TOOLS=1 ;;
    --skip-egress-check) SKIP_EGRESS=1 ;;
    *) echo "Unknown flag: $arg" >&2; exit 2 ;;
  esac
done

echo "==> [0/7] Pre-flight checks (disk, linker, lock, HTTPS egress)"
mkdir -p "${HOME}/.cache/locks" "${HOME}/workspace/.tmp"
exec 9>"${HOME}/.cache/locks/bootstrap.lock"
flock -x -w 120 9

AVAIL_MB="$(df -Pm "${HOME}" | awk 'NR==2 {print $4}')"
if [ "${AVAIL_MB}" -lt 2048 ]; then
  echo "ERROR: Less than 2 GB free under ${HOME} (${AVAIL_MB} MB available)." >&2
  exit 1
fi
if [ ! -x "/usr/bin/cc" ]; then
  echo "ERROR: /usr/bin/cc not found (required for native glibc + rust-lld linking)." >&2
  exit 1
fi

if [ "${SKIP_EGRESS}" -eq 0 ]; then
  for url in "https://github.com" "https://conda.anaconda.org"; do
    if ! curl --proto '=https' --tlsv1.2 -sSI --max-time 10 "${url}" >/dev/null 2>&1; then
      echo "ERROR: HTTPS egress blocked or unreachable for ${url}. Approve web egress or check proxy settings." >&2
      exit 2
    fi
  done
fi

echo "==> [1/7] Creating persistent directories under ${HOME}"
mkdir -p \
  "${HOME}/.pixi/bin" \
  "${HOME}/.cache/pixi" \
  "${HOME}/.cache/uv" \
  "${HOME}/.cache/ruff" \
  "${HOME}/.cargo/bin" \
  "${HOME}/.rustup" \
  "${HOME}/.cache/sccache" \
  "${HOME}/workspace/.tmp" \
  "${HOME}/workspace/bin" \
  "${HOME}/workspace/projects" \
  "${HOME}/workspace/project-template" \
  "${HOME}/workspace/custom-skills" \
  "${HOME}/workspace/pixi-global" \
  "${HOME}/memory/topics"

BACKUP_DIR="${HOME}/workspace/backups/ohmymuse-$(date +%Y%m%d-%H%M%S)"
# Moves something the user or Muse may have changed out of the way, never deletes it.
retire() {
  [ -e "$1" ] || return 0
  mkdir -p "${BACKUP_DIR}/$(dirname "${1#"${HOME}"/}")"
  mv "$1" "${BACKUP_DIR}/${1#"${HOME}"/}"
}

if [ "${SKIP_NATIVE}" -eq 0 ]; then
  echo "==> [2/7] Installing the native files"
  for f in IDENTITY.md SOUL.md AGENTS.md TOOLS.md; do
    cmp -s "${REPO_ROOT}/native-files/${f}" "${HOME}/${f}" && continue
    retire "${HOME}/${f}"
    cp "${REPO_ROOT}/native-files/${f}" "${HOME}/${f}"
  done
  # These two hold what Muse has learned. Add our lines once and keep everything that is there.
  for f in USER.md MEMORY.md; do
    if [ ! -e "${HOME}/${f}" ]; then
      cp "${REPO_ROOT}/native-files/${f}" "${HOME}/${f}"
    elif ! grep -q "ohmymuse" "${HOME}/${f}"; then
      mkdir -p "${BACKUP_DIR}"; cp -a "${HOME}/${f}" "${BACKUP_DIR}/${f}"
      { echo; sed '1,/^$/d' "${REPO_ROOT}/native-files/${f}"; } >> "${HOME}/${f}"
      echo "    ${f}: kept yours, added the kit's lines at the end"
    fi
  done
else
  echo "==> [2/7] Skipping native files (--skip-native-files)"
fi

echo "==> [3/7] Installing helper scripts and the project template under ~/workspace/"
for f in rehydrate.sh heavy.sh verify.sh new-project.sh worktree-audit.sh; do
  install -m 0755 "${REPO_ROOT}/scripts/${f}" "${HOME}/workspace/bin/${f}"
done
rm -rf "${HOME}/workspace/project-template"
cp -a "${REPO_ROOT}/project-template" "${HOME}/workspace/project-template"
# Left over from v4
for f in bin/bd-safe.sh bin/new-rust-project.sh bin/new-fullstack-project.sh prompts; do
  retire "${HOME}/workspace/${f}"
done

# Interactive shell convenience only (non-interactive shells must explicitly source rehydrate.sh)
BASHRC_MARKER="# >>> muse-rust-beast-kit rehydrate >>>"
if [ ! -f "${HOME}/.bashrc" ] || ! grep -Fq "${BASHRC_MARKER}" "${HOME}/.bashrc"; then
  cat >> "${HOME}/.bashrc" << 'EOF'

# >>> muse-rust-beast-kit rehydrate >>>
if [ -f "$HOME/workspace/bin/rehydrate.sh" ]; then
  source "$HOME/workspace/bin/rehydrate.sh"
fi
# <<< muse-rust-beast-kit rehydrate <<<
EOF
fi

# shellcheck source=/dev/null
source "${HOME}/workspace/bin/rehydrate.sh"

echo "==> [4/7] Installing custom skills into ~/workspace/custom-skills/"
for name in subagent-driven-development requesting-code-review using-git-worktrees \
  verification-before-completion show-me-your-work unslop; do
  retire "${HOME}/workspace/custom-skills/${name}"   # replaced by beast-build in v5
done
for skill_dir in "${REPO_ROOT}/custom-skills"/*/; do
  name="$(basename "${skill_dir}")"
  dst="${HOME}/workspace/custom-skills/${name}"
  diff -rq "${skill_dir}" "${dst}" >/dev/null 2>&1 && continue
  retire "${dst}"
  cp -a "${skill_dir}" "${dst}"
  echo "    ${name}"
done

echo "==> [5/7] Installing Pixi persistently into ${PIXI_HOME}/bin/pixi"
if [ ! -x "${PIXI_HOME}/bin/pixi" ]; then
  ARCH="$(uname -m)"
  case "${ARCH}" in
    x86_64)  PIXI_ASSET="pixi-x86_64-unknown-linux-musl.tar.gz" ;;
    aarch64) PIXI_ASSET="pixi-aarch64-unknown-linux-musl.tar.gz" ;;
    *) echo "Unsupported arch: ${ARCH}" >&2; exit 1 ;;
  esac
  TMP_TGZ="$(mktemp "${TMPDIR}/pixi.XXXXXX.tar.gz")"
  curl --proto '=https' --tlsv1.2 -fsSL "https://github.com/prefix-dev/pixi/releases/latest/download/${PIXI_ASSET}" -o "${TMP_TGZ}"
  tar -xzf "${TMP_TGZ}" -C "${PIXI_HOME}/bin"
  chmod +x "${PIXI_HOME}/bin/pixi"
  rm -f "${TMP_TGZ}"
fi

echo "==> [6/7] Installing locked Pixi global environment (Rust, sccache, uv, ruff)"
cp -a "${REPO_ROOT}/pixi-global/pixi.toml" "${HOME}/workspace/pixi-global/pixi.toml"
cp -a "${REPO_ROOT}/pixi-global/pixi.lock" "${HOME}/workspace/pixi-global/pixi.lock"
(cd "${HOME}/workspace/pixi-global" && pixi install --locked)

# Re-source so pixi-global/.pixi/envs/default/bin and sccache are active
# shellcheck source=/dev/null
source "${HOME}/workspace/bin/rehydrate.sh"

if [ "${SKIP_CARGO_TOOLS}" -eq 0 ]; then
  echo "==> [7/7] Installing Rust CLI tools into persistent ${CARGO_HOME}/bin (binstall, nextest, ohmyrust, deny, machete, mutants)"
  if [ -z "${GITHUB_TOKEN:-}" ] && command -v gh >/dev/null 2>&1; then
    if gh auth status >/dev/null 2>&1; then
      _GH_TOK="$(gh auth token 2>/dev/null || true)"
      [ -n "${_GH_TOK}" ] && export GITHUB_TOKEN="${_GH_TOK}"
      unset _GH_TOK
    fi
  fi

  if ! command -v cargo-binstall >/dev/null 2>&1; then
    TMP_BI="$(mktemp "${TMPDIR}/binstall.XXXXXX.tgz")"
    curl --proto '=https' --tlsv1.2 -fsSL "https://github.com/cargo-bins/cargo-binstall/releases/latest/download/cargo-binstall-x86_64-unknown-linux-musl.tgz" -o "${TMP_BI}"
    tar -xzf "${TMP_BI}" -C "${CARGO_HOME}/bin"
    rm -f "${TMP_BI}"
  fi

  if ! command -v cargo-nextest >/dev/null 2>&1; then
    cargo binstall --no-confirm --disable-telemetry cargo-nextest || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-nextest
  fi
  if ! command -v ohmyrust >/dev/null 2>&1; then
    cargo binstall --no-confirm --disable-telemetry ohmyrust || env RUSTC_WRAPPER="" cargo install --locked -j 2 --git https://github.com/agnogad/ohmyrust
  fi
  if ! command -v cargo-deny >/dev/null 2>&1; then
    cargo binstall --no-confirm --disable-telemetry cargo-deny || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-deny
  fi
  if ! command -v cargo-machete >/dev/null 2>&1; then
    cargo binstall --no-confirm --disable-telemetry cargo-machete || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-machete
  fi
  if ! command -v cargo-mutants >/dev/null 2>&1; then
    cargo binstall --no-confirm --disable-telemetry cargo-mutants || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-mutants
  fi
else
  echo "==> [7/7] Skipping cargo tools (--skip-cargo-tools)"
fi

echo "==> Running final verification..."
"${HOME}/workspace/bin/verify.sh"
