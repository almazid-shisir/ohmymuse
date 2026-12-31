#!/usr/bin/env bash
# Health, persistence, PATH-shadowing, flock, 20 native-skills, Cursor-leak, and token-budget verifier (v4).
set -euo pipefail

export HOME="${HOME:-/home/hatch}"
if [ -f "${HOME}/workspace/bin/rehydrate.sh" ]; then
  # shellcheck source=/dev/null
  source "${HOME}/workspace/bin/rehydrate.sh"
fi

echo "=== 1. Persistent Environment & Safety Checks ==="
printf "HOME=%s\nUSER=%s\nPIXI_HOME=%s\nCARGO_HOME=%s\nTMPDIR=%s\nRUSTC_WRAPPER=%s\nCARGO_INCREMENTAL=%s\nCARGO_BUILD_JOBS=%s\nLINKER=%s\n" \
  "${HOME}" "${USER:-UNSET}" "${PIXI_HOME:-UNSET}" "${CARGO_HOME:-UNSET}" "${TMPDIR:-UNSET}" \
  "${RUSTC_WRAPPER:-UNSET}" "${CARGO_INCREMENTAL:-UNSET}" "${CARGO_BUILD_JOBS:-UNSET}" \
  "${CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER:-UNSET}"

if [ "${RUSTC_WRAPPER:-}" = "sccache" ] && [ "${CARGO_INCREMENTAL:-}" != "0" ]; then
  echo "ERROR: CARGO_INCREMENTAL must be 0 when RUSTC_WRAPPER=sccache!" >&2
  exit 1
fi
if [ "${TMPDIR:-/tmp}" = "/tmp" ]; then
  echo "WARN: TMPDIR is pointing to ephemeral 512 MB /tmp!" >&2
fi

flock -n "${HOME}/.cache/locks/verify.lock" true && echo "  [OK] flock on persistent ${HOME}/.cache/locks/"

if [ -d "/opt/hatch/bin" ]; then
  case ":${PATH}:" in
    *":/opt/hatch/bin:"*"${HOME}/workspace/pixi-global"*)
      echo "  [OK] /opt/hatch/bin precedes Pixi/Cargo in PATH (zero connector CLI shadowing)" ;;
    *)
      echo "  [WARN] /opt/hatch/bin does not precede Pixi/Cargo in PATH!" ;;
  esac
fi

for helper in rehydrate.sh bd-safe.sh verify.sh new-rust-project.sh new-fullstack-project.sh worktree-audit.sh; do
  if [ -x "${HOME}/workspace/bin/${helper}" ]; then
    echo "  [OK] ~/workspace/bin/${helper}"
  else
    echo "  [MISS] ~/workspace/bin/${helper}"
    exit 1
  fi
done

echo ""
echo "=== 2. Installed Global Toolchain Versions ==="
for bin in pixi rustc cargo sccache bd rg sqlite3 just uv ruff; do
  if command -v "${bin}" >/dev/null 2>&1; then
    ver="$("${bin}" --version 2>&1 | head -n 1 || true)"
    printf "  [OK] %-16s %s\n" "${bin}" "${ver}"
  else
    printf "  [MISS] %-14s not in PATH\n" "${bin}"
  fi
done

for cbin in cargo-nextest ohmyrust cargo-deny cargo-machete cargo-mutants cargo-gc; do
  if command -v "${cbin}" >/dev/null 2>&1; then
    ver="$("${cbin}" --version 2>&1 | head -n 1 || true)"
    printf "  [OK] %-16s %s\n" "${cbin}" "${ver}"
  else
    printf "  [WARN] %-14s not installed yet\n" "${cbin}"
  fi
done

echo ""
echo "=== 3. Native Files Token Budget (<5,000 tokens target) ==="
total_words=0
for f in IDENTITY.md SOUL.md USER.md AGENTS.md TOOLS.md MEMORY.md; do
  if [ -f "${HOME}/${f}" ]; then
    w="$(wc -w < "${HOME}/${f}")"
    l="$(wc -l < "${HOME}/${f}")"
    total_words=$((total_words + w))
    printf "  %-14s %4d lines  %4d words\n" "${f}" "${l}" "${w}"
  fi
done
echo "  TOTAL WORDS: ${total_words} (~$((total_words * 13 / 10)) est. tokens)"

echo ""
echo "=== 4. Native Custom Skills (~/workspace/custom-skills/, 20 expected) ==="
ALL_SKILLS=(
  ohmyrust
  systematic-debugging
  test-driven-development
  verification-before-completion
  subagent-driven-development
  using-git-worktrees
  requesting-code-review
  frontend-design
  vercel-react-best-practices
  supabase-postgres-best-practices
  python-pro
  e2e-testing-patterns
  swarm
  arena
  interrogate
  blast-radius
  create-verification-skill
  show-me-your-work
  hillclimb
  unslop
)
missing_skills=0
for sk in "${ALL_SKILLS[@]}"; do
  if [ -f "${HOME}/workspace/custom-skills/${sk}/SKILL.md" ] && [ -f "${HOME}/workspace/custom-skills/${sk}/skill.yaml" ]; then
    echo "  [OK] ${sk} (SKILL.md + skill.yaml)"
  else
    echo "  [MISS] ${sk}"
    missing_skills=$((missing_skills + 1))
  fi
done
if [ ! -x "${HOME}/workspace/custom-skills/show-me-your-work/scripts/log.sh" ]; then
  echo "  [MISS] show-me-your-work/scripts/log.sh not executable!"
  missing_skills=$((missing_skills + 1))
fi
if [ "${missing_skills}" -gt 0 ]; then
  echo "ERROR: ${missing_skills} expected custom skills or helpers missing!" >&2
  exit 1
fi

echo ""
echo "=== 5. Zero Cursor-Path Leakage Check ==="
if grep -rnE '~/.cursor/|\.cursor/skills|pstack-models\.mdc|cloud_base_branch|environment: "cloud"' \
    "${HOME}/workspace/custom-skills/" "${HOME}/workspace/bin/worktree-audit.sh" >/dev/null 2>&1; then
  echo "ERROR: Cursor-specific path or command leaked into Meta Muse skills/scripts!" >&2
  exit 1
else
  echo "  [OK] Zero Cursor paths/commands in ~/workspace/custom-skills/ and ~/workspace/bin/"
fi

echo ""
echo "=== 6. ohmyrust doctor --json ==="
if command -v ohmyrust >/dev/null 2>&1; then
  ohmyrust doctor --json || true
else
  echo "  (skipped: ohmyrust binary not installed yet)"
fi
