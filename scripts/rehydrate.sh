#!/usr/bin/env bash
# Makes the tools in the home folder known to a shell. Every script here starts with it.
# Usage: source ~/workspace/bin/rehydrate.sh

export HOME="${HOME:-/home/hatch}"
export USER="${USER:-$(id -un 2>/dev/null || echo root)}"

_w="${HOME}/workspace"
_env="${_w}/pixi-global/.pixi/envs/default"

export PIXI_HOME="${HOME}/.pixi"
export PIXI_CACHE_DIR="${HOME}/.cache/pixi"
export CARGO_HOME="${HOME}/.cargo"
export RUSTUP_HOME="${HOME}/.rustup"
export TMPDIR="${_w}/.tmp"
export SCCACHE_DIR="${HOME}/.cache/sccache"
export SCCACHE_BASEDIRS="${_w}"
export SCCACHE_CACHE_SIZE="20G"
export SCCACHE_IDLE_TIMEOUT="0"
export SCCACHE_IGNORE_SERVER_IO_ERROR="1"
export SCCACHE_ERROR_LOG="${HOME}/.cache/sccache.log"
export UV_CACHE_DIR="${HOME}/.cache/uv"
export RUFF_CACHE_DIR="${HOME}/.cache/ruff"
mkdir -p "${TMPDIR}" "${SCCACHE_DIR}" "${PIXI_CACHE_DIR}" "${UV_CACHE_DIR}" "${RUFF_CACHE_DIR}" "${HOME}/.cache/locks"

# At the end of PATH, so that Muse's own tools in /opt/hatch/bin and /opt/hatch-image/bin always win.
# workspace/bin comes before the others: it holds the wrappers for clang, chromium and blood-browser.
for _d in "${_w}/bin" "${HOME}/.blood/bin" "${_env}/bin" "${CARGO_HOME}/bin" "${PIXI_HOME}/bin" "${_w}/node-tools/node_modules/.bin" "${HOME}/.local/bin"; do
  case ":${PATH}:" in *":${_d}:"*) ;; *) export PATH="${PATH}:${_d}" ;; esac
done

# Rust
if command -v sccache >/dev/null 2>&1; then
  export RUSTC_WRAPPER="sccache" CARGO_INCREMENTAL="0"
else
  unset RUSTC_WRAPPER
fi
export CARGO_BUILD_JOBS="2"
export CARGO_PROFILE_DEV_DEBUG="line-tables-only"
export CARGO_PROFILE_RELEASE_DEBUG="none"
export CARGO_TERM_COLOR="never"
# The linker of Ubuntu, together with Rust's own lld. A project's .cargo/config.toml stays in charge of its flags.
export CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER="/usr/bin/cc"

# Blood
export BLOOD_CC="${_w}/bin/clang"

# Browsers for the local app: Bloodwright finds blood-browser and chromium on PATH, Playwright needs these.
export PLAYWRIGHT_BROWSERS_PATH="${_w}/node-tools/browsers"
export BROWSER_PATH="${_w}/bin/chromium"
export PLAYWRIGHT_MCP_EXECUTABLE_PATH="${BROWSER_PATH}"
export CTX7_TELEMETRY_DISABLED="1"
export NPM_CONFIG_UPDATE_NOTIFIER="false"
export GIT_TERMINAL_PROMPT="0"   # git says what is wrong, and never waits for a password that nobody types

unset _w _env _d
