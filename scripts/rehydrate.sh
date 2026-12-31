#!/usr/bin/env bash
# 15-second Meta Muse container-reset recovery script (v3 Full-Stack Edition).
# Safe to source from interactive AND non-interactive (process/workflow/subagent) shells.
# Usage: source ~/workspace/bin/rehydrate.sh

export HOME="${HOME:-/home/hatch}"
export USER="${USER:-$(id -un 2>/dev/null || echo root)}"

_PIXI_ENV="${HOME}/workspace/pixi-global/.pixi/envs/default"

export PIXI_HOME="${HOME}/.pixi"
export PIXI_CACHE_DIR="${HOME}/.cache/pixi"
export CARGO_HOME="${HOME}/.cargo"
export RUSTUP_HOME="${HOME}/.rustup"
export TMPDIR="${HOME}/workspace/.tmp"
export SCCACHE_DIR="${HOME}/.cache/sccache"
export SCCACHE_BASEDIRS="${HOME}/workspace"
export SCCACHE_CACHE_SIZE="20G"
export SCCACHE_IDLE_TIMEOUT="0"
export SCCACHE_IGNORE_SERVER_IO_ERROR="1"
export SCCACHE_ERROR_LOG="${HOME}/.cache/sccache.log"
export UV_CACHE_DIR="${HOME}/.cache/uv"
export RUFF_CACHE_DIR="${HOME}/.cache/ruff"

mkdir -p "${TMPDIR}" "${SCCACHE_DIR}" "${PIXI_CACHE_DIR}" "${UV_CACHE_DIR}" "${RUFF_CACHE_DIR}" "${HOME}/.cache/locks"

# APPEND user tool dirs AFTER existing PATH so /opt/hatch/bin (414 connector CLIs)
# and /opt/hatch-image/bin (npm/bun) stay FIRST and are NEVER shadowed.
for _d in \
  "${_PIXI_ENV}/bin" \
  "${HOME}/workspace/bin" \
  "${CARGO_HOME}/bin" \
  "${PIXI_HOME}/bin"; do
  if [ -d "${_d}" ]; then
    case ":${PATH}:" in
      *":${_d}:"*) ;;
      *) export PATH="${PATH}:${_d}" ;;
    esac
  fi
done

# Single RUSTC_WRAPPER discipline (guarded so cargo never aborts before sccache is installed)
if command -v sccache >/dev/null 2>&1; then
  export RUSTC_WRAPPER="sccache"
  export CARGO_INCREMENTAL="0"
else
  unset RUSTC_WRAPPER
fi

export CARGO_BUILD_JOBS="2"
export CARGO_PROFILE_DEV_DEBUG="line-tables-only"
export CARGO_PROFILE_RELEASE_DEBUG="none"
export CARGO_TERM_COLOR="never"
# Use Ubuntu native /usr/bin/cc paired with rustc's built-in rust-lld (avoids conda sysroot mismatch).
# Do NOT export global RUSTFLAGS so project .cargo/config.toml rustflags remain intact.
export CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER="/usr/bin/cc"

unset _PIXI_ENV _d
