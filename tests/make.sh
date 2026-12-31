#!/usr/bin/env bash
# new-project.sh for the tests: in the home folder of the test, with the tools of the kit that is installed in KIT_HOME.
set -euo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; own="$HOME"
if [ -n "${KIT_HOME:-}" ]; then
  unset CARGO_HOME RUSTUP_HOME PIXI_HOME; export HOME="$KIT_HOME"
  # shellcheck source=/dev/null
  source "$KIT_HOME/workspace/bin/rehydrate.sh"
  # A computer of GitHub has a rustup of its own at the front of PATH.
  export PATH="$HOME/workspace/bin:$HOME/workspace/pixi-global/.pixi/envs/default/bin:$CARGO_HOME/bin:$PATH" HOME="$own"
fi
exec bash "$kit/scripts/new-project.sh" "$@"
