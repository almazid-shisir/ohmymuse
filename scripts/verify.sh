#!/usr/bin/env bash
# Health, persistence, anti-conflict, and token-budget verifier for Meta Muse Rust Beast Mode.
set -euo pipefail

TARGET_HOME="${HOME:-/home/hatch}"
if [ -f "${TARGET_HOME}/workspace/bin/rehydrate.sh" ]; then
  # shellcheck source=/dev/null
  source "${TARGET_HOME}/workspace/bin/rehydrate.sh"
fi

echo "=== 1. Persistent Environment Variables ==="
printf "PIXI_HOME=%s\nPIXI_CACHE_DIR=%s\nCARGO_HOME=%s\nTMPDIR=%s\nRUSTC_WRAPPER=%s\nCARGO_INCREMENTAL=%s\nCARGO_BUILD_JOBS=%s\nLINKER=%s\nRUSTFLAGS=%s\n" \
  "${PIXI_HOME:-UNSET}" "${PIXI_CACHE_DIR:-UNSET}" "${CARGO_HOME:-UNSET}" "${TMPDIR:-UNSET}" \
  "${RUSTC_WRAPPER:-UNSET}" "${CARGO_INCREMENTAL:-UNSET}" "${CARGO_BUILD_JOBS:-UNSET}" \
  "${CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER:-UNSET}" "${RUSTFLAGS:-UNSET}"

if [ "${RUSTC_WRAPPER:-}" = "sccache" ] && [ "${CARGO_INCREMENTAL:-}" != "0" ]; then
  echo "ERROR: CARGO_INCREMENTAL must be 0 when RUSTC_WRAPPER=sccache!" >&2
  exit 1
fi

echo ""
echo "=== 2. Installed Toolchain Versions ==="
for bin in pixi rustc cargo sccache bd rg sqlite3 just; do
  if command -v "${bin}" >/dev/null 2>&1; then
    ver="$("${bin}" --version 2>&1 | head -n 1 || true)"
    printf "  [OK] %-14s %s\n" "${bin}" "${ver}"
  else
    printf "  [MISS] %-12s not in PATH\n" "${bin}"
  fi
done

for cbin in cargo-nextest ohmyrust cargo-deny cargo-machete; do
  if command -v "${cbin}" >/dev/null 2>&1; then
    ver="$("${cbin}" --version 2>&1 | head -n 1 || true)"
    printf "  [OK] %-14s %s\n" "${cbin}" "${ver}"
  else
    printf "  [WARN] %-12s not installed yet\n" "${cbin}"
  fi
done

echo ""
echo "=== 3. Native Files Token Budget (<5,000 tokens target) ==="
total_words=0
for f in IDENTITY.md SOUL.md USER.md AGENTS.md TOOLS.md MEMORY.md; do
  if [ -f "${TARGET_HOME}/${f}" ]; then
    w="$(wc -w < "${TARGET_HOME}/${f}")"
    l="$(wc -l < "${TARGET_HOME}/${f}")"
    total_words=$((total_words + w))
    printf "  %-14s %4d lines  %4d words\n" "${f}" "${l}" "${w}"
  fi
done
echo "  TOTAL WORDS: ${total_words} (~$((total_words * 13 / 10)) est. tokens)"

echo ""
echo "=== 4. Custom Skills & Plugins ==="
[ -f "${TARGET_HOME}/workspace/custom-skills/ohmyrust/SKILL.md" ] && echo "  [OK] ~/workspace/custom-skills/ohmyrust/SKILL.md" || echo "  [MISS] ohmyrust custom skill"
[ -f "${TARGET_HOME}/workspace/tools/superpowers/.muse-plugin/plugin.json" ] && echo "  [OK] ~/workspace/tools/superpowers/.muse-plugin/plugin.json" || echo "  [MISS] superpowers plugin"

echo ""
echo "=== 5. ohmyrust doctor --json ==="
if command -v ohmyrust >/dev/null 2>&1; then
  ohmyrust doctor --json || true
else
  echo "  (skipped: ohmyrust binary not installed yet)"
fi
