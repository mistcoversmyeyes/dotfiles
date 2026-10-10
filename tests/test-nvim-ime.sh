#!/usr/bin/env bash
set -euo pipefail
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
nvim_bin=${NVIM_BIN:-nvim}
suite=${1:-all}
case "$suite" in state|backend|events|all) ;; *) echo 'Usage: test-nvim-ime.sh [state|backend|events|all]' >&2; exit 2 ;; esac
scratch=$(mktemp -d /tmp/nvim-ime-tests.XXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
export XDG_CONFIG_HOME="$scratch/config" XDG_DATA_HOME="$scratch/data"
export XDG_STATE_HOME="$scratch/state" XDG_CACHE_HOME="$scratch/cache"
export NVIM_LOG_FILE="$scratch/nvim.log"
export NVIM_IME_TEST_ROOT="$repo_root" NVIM_IME_TEST_TMP="$scratch"
for test_suite in state backend events; do
  if [[ "$suite" == all || "$suite" == "$test_suite" ]]; then
    test_file="$repo_root/tests/nvim/test-ime-$test_suite.lua"
    [[ "$test_suite" == state ]] && test_file="$repo_root/tests/nvim/test-ime.lua"
    "$nvim_bin" --headless -u NONE -i NONE -l "$test_file"
  fi
done
