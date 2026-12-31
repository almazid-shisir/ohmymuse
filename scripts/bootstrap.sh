#!/usr/bin/env bash
# Sets up a Muse computer in one command (v5). Safe to run again.
# Installs everything persistently under $HOME (/home/hatch on Meta Muse).
# Order: the environment first, all of it under $HOME, then the skills, then Muse's own files.
# If the computer resets in the middle, run it again. It continues where it stopped.
# Flags:
#   --repair              Put back only what is missing. Keep every file that is there.
#   --skip-native-files   Leave ~/IDENTITY.md .. ~/MEMORY.md alone
#   --skip-cargo-tools    Skip installing cargo-nextest / ohmyrust / deny / machete / mutants
#   --skip-egress-check   Skip initial HTTPS egress preflight check
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

export HOME="${HOME:-/home/hatch}"
export USER="${USER:-$(id -un 2>/dev/null || echo root)}"

SKIP_NATIVE=0
REPAIR=0
SKIP_CARGO_TOOLS=0
SKIP_EGRESS=0
for arg in "$@"; do
  case "$arg" in
    --repair)            REPAIR=1 ;;
    --skip-native-files) SKIP_NATIVE=1 ;;
    --skip-cargo-tools)  SKIP_CARGO_TOOLS=1 ;;
    --skip-egress-check) SKIP_EGRESS=1 ;;
    *) echo "Unknown flag: $arg" >&2; exit 2 ;;
  esac
done

case "${REPO_ROOT}/" in
  "${HOME}/"*) ;;
  *) echo "ERROR: the kit is in ${REPO_ROOT}. Put it in ~/workspace/ohmymuse, because a reset wipes everything outside ${HOME}." >&2; exit 1 ;;
esac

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

# Unpacks one program from an archive. Moving it at the end means a reset never leaves half a program behind.
unpack() { # <archive> <program> <folder>
  local d; d="$(mktemp -d "${HOME}/workspace/.tmp/unpack.XXXXXX")"
  tar -xzf "$1" -C "$d" "$2" 2>/dev/null || tar -xzf "$1" -C "$d"
  chmod +x "$d/$2"; mv -f "$d/$2" "$3/$2"; rm -rf "$d" "$1"
}
works() { command -v "$1" >/dev/null 2>&1 && [ -s "$(command -v "$1")" ]; }

echo "==> [2/7] Installing helper scripts and the project template under ~/workspace/"
mkdir -p "${HOME}/workspace/.ohmymuse"
echo "${REPO_ROOT}" > "${HOME}/workspace/.ohmymuse/kit"   # ready.sh continues from here after a reset
for f in rehydrate.sh ready.sh heavy.sh lock.sh verify.sh new-project.sh worktree-audit.sh; do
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

echo "==> [3/7] Installing Pixi persistently into ${PIXI_HOME}/bin/pixi"
if ! "${PIXI_HOME}/bin/pixi" --version >/dev/null 2>&1; then
  ARCH="$(uname -m)"
  case "${ARCH}" in
    x86_64)  PIXI_ASSET="pixi-x86_64-unknown-linux-musl.tar.gz" ;;
    aarch64) PIXI_ASSET="pixi-aarch64-unknown-linux-musl.tar.gz" ;;
    *) echo "Unsupported arch: ${ARCH}" >&2; exit 1 ;;
  esac
  TMP_TGZ="$(mktemp "${TMPDIR}/pixi.XXXXXX.tar.gz")"
  curl --proto '=https' --tlsv1.2 -fsSL "https://github.com/prefix-dev/pixi/releases/latest/download/${PIXI_ASSET}" -o "${TMP_TGZ}"
  unpack "${TMP_TGZ}" pixi "${PIXI_HOME}/bin"
fi

echo "==> [4/7] Installing locked Pixi global environment (Rust, sccache, uv, ruff)"
PIXI_ENV="${HOME}/workspace/pixi-global"
for f in pixi.toml pixi.lock; do
  if [ -e "${PIXI_ENV}/${f}" ]; then
    # Tools that Muse added later live in these files, so a repair keeps them.
    if [ "${REPAIR}" -eq 1 ] || cmp -s "${REPO_ROOT}/pixi-global/${f}" "${PIXI_ENV}/${f}"; then continue; fi
    retire "${PIXI_ENV}/${f}"
  fi
  cp "${REPO_ROOT}/pixi-global/${f}" "${PIXI_ENV}/${f}"
done
# Pixi does not notice files that went missing, so build a broken environment again from the start.
for t in cargo rustc uv ruff sccache; do
  "${PIXI_ENV}/.pixi/envs/default/bin/${t}" --version >/dev/null 2>&1 || { rm -rf "${PIXI_ENV}/.pixi/envs/default"; break; }
done
(cd "${PIXI_ENV}" && pixi install --locked)

# Re-source so pixi-global/.pixi/envs/default/bin and sccache are active
# shellcheck source=/dev/null
source "${HOME}/workspace/bin/rehydrate.sh"

if [ "${SKIP_CARGO_TOOLS}" -eq 0 ]; then
  echo "==> [5/7] Installing Rust CLI tools into persistent ${CARGO_HOME}/bin (binstall, nextest, ohmyrust, deny, machete, mutants)"
  if [ -z "${GITHUB_TOKEN:-}" ] && command -v gh >/dev/null 2>&1; then
    if gh auth status >/dev/null 2>&1; then
      _GH_TOK="$(gh auth token 2>/dev/null || true)"
      [ -n "${_GH_TOK}" ] && export GITHUB_TOKEN="${_GH_TOK}"
      unset _GH_TOK
    fi
  fi

  if ! works cargo-binstall; then
    TMP_BI="$(mktemp "${TMPDIR}/binstall.XXXXXX.tgz")"
    curl --proto '=https' --tlsv1.2 -fsSL "https://github.com/cargo-bins/cargo-binstall/releases/latest/download/cargo-binstall-x86_64-unknown-linux-musl.tgz" -o "${TMP_BI}"
    unpack "${TMP_BI}" cargo-binstall "${CARGO_HOME}/bin"
  fi

  if ! works cargo-nextest; then
    cargo binstall --no-confirm --disable-telemetry cargo-nextest || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-nextest
  fi
  if ! works ohmyrust; then
    cargo binstall --no-confirm --disable-telemetry ohmyrust || env RUSTC_WRAPPER="" cargo install --locked -j 2 --git https://github.com/agnogad/ohmyrust
  fi
  if ! works cargo-deny; then
    cargo binstall --no-confirm --disable-telemetry cargo-deny || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-deny
  fi
  if ! works cargo-machete; then
    cargo binstall --no-confirm --disable-telemetry cargo-machete || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-machete
  fi
  if ! works cargo-mutants; then
    cargo binstall --no-confirm --disable-telemetry cargo-mutants || env RUSTC_WRAPPER="" cargo install --locked -j 2 cargo-mutants
  fi
else
  echo "==> [5/7] Skipping cargo tools (--skip-cargo-tools)"
fi

echo "==> [6/7] Installing custom skills into ~/workspace/custom-skills/"
for name in subagent-driven-development requesting-code-review using-git-worktrees \
  verification-before-completion show-me-your-work unslop; do
  retire "${HOME}/workspace/custom-skills/${name}"   # replaced by beast-build in v5
done
rm -rf "${HOME}"/workspace/custom-skills/*.new   # left by an interrupted copy
for skill_dir in "${REPO_ROOT}/custom-skills"/*/; do
  name="$(basename "${skill_dir}")"
  dst="${HOME}/workspace/custom-skills/${name}"
  diff -rq "${skill_dir}" "${dst}" >/dev/null 2>&1 && continue
  if [ "${REPAIR}" -eq 1 ] && [ -f "${dst}/SKILL.md" ]; then continue; fi   # Muse may have improved it
  retire "${dst}"
  cp -a "${skill_dir}" "${dst}.new" && mv "${dst}.new" "${dst}"
  echo "    ${name}"
done

if [ "${SKIP_NATIVE}" -eq 0 ]; then
  echo "==> [7/7] Installing the native files"
  for f in IDENTITY.md SOUL.md; do
    cmp -s "${REPO_ROOT}/native-files/${f}" "${HOME}/${f}" && continue
    if [ "${REPAIR}" -eq 1 ] && [ -s "${HOME}/${f}" ]; then continue; fi
    retire "${HOME}/${f}"
    cp "${REPO_ROOT}/native-files/${f}" "${HOME}/${f}"
  done
  # These two may hold the user's own notes. Replace our block and keep every other line.
  for f in AGENTS.md TOOLS.md; do
    new="$(cat "${REPO_ROOT}/native-files/${f}")"; old="$(cat "${HOME}/${f}" 2>/dev/null || true)"
    if [ "${REPAIR}" -eq 1 ] && grep -q "ohmymuse start" <<<"${old}"; then continue; fi
    case "${old}" in "# Agents & Execution Rules (v4"*|"# Tools & Persistent Environment (v4"*) old="" ;; esac
    rest="$(sed '/<!-- ohmymuse start -->/,/<!-- ohmymuse end -->/d' <<<"${old}")"
    [ -z "${rest//[[:space:]]/}" ] || new="${new}"$'\n\n'"$(sed '/./,$!d' <<<"${rest}")"
    [ "${new}" != "$(cat "${HOME}/${f}" 2>/dev/null || true)" ] || continue
    retire "${HOME}/${f}"
    printf '%s\n' "${new}" > "${HOME}/${f}"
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
  echo "==> [7/7] Skipping native files (--skip-native-files)"
fi

touch "${HOME}/workspace/.ohmymuse/done"
echo "==> Checking the result"
"${HOME}/workspace/bin/verify.sh"
