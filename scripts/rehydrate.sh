#!/usr/bin/env bash
# 15-second Meta Muse container-reset recovery script.
# Source this file: source ~/workspace/bin/rehydrate.sh

_MUSE_HOME="${HOME:-/home/hatch}"
_PIXI_ENV="${_MUSE_HOME}/workspace/pixi-global/.pixi/envs/default"

export PIXI_HOME="${_MUSE_HOME}/.pixi"
export PIXI_CACHE_DIR="${_MUSE_HOME}/.cache/pixi"
export CARGO_HOME="${_MUSE_HOME}/.cargo"
export RUSTUP_HOME="${_MUSE_HOME}/.rustup"
export TMPDIR="${_MUSE_HOME}/workspace/.tmp"
export SCCACHE_DIR="${_MUSE_HOME}/.cache/sccache"
export SCCACHE_BASEDIRS="${_MUSE_HOME}/workspace"
export SCCACHE_CACHE_SIZE="20G"

mkdir -p "${TMPDIR}" "${SCCACHE_DIR}" "${PIXI_CACHE_DIR}"

# Prepend in reverse order so final PATH precedence is:
# 1) pixi-global bin  2) ~/workspace/bin  3) ~/.cargo/bin  4) ~/.pixi/bin  5) system PATH
for _d in \
  "${PIXI_HOME}/bin" \
  "${CARGO_HOME}/bin" \
  "${_MUSE_HOME}/workspace/bin" \
  "${_PIXI_ENV}/bin"; do
  if [ -d "${_d}" ]; then
    case ":${PATH}:" in
      *":${_d}:"*) ;;
      *) export PATH="${_d}:${PATH}" ;;
    esac
  fi
done

# Single RUSTC_WRAPPER discipline (guarded so cargo never fails before sccache is installed)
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
# Use Ubuntu native gcc (/usr/bin/cc) paired with rustc's built-in rust-lld (avoids conda sysroot mismatch)
# Do NOT export global RUSTFLAGS so project-level .cargo/config.toml rustflags remain intact.
export CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER="/usr/bin/cc"

unset _MUSE_HOME _PIXI_ENV _d
