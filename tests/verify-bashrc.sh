#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

bash -n "$repo_root/dot_bashrc"

test_noninteractive_home=$(mktemp -d)
noninteractive_output=$(HOME="$test_noninteractive_home" bash --noprofile --norc -c \
  "source '$repo_root/dot_bashrc'; printf AFTER")
rm -rf "$test_noninteractive_home"
[[ $noninteractive_output == AFTER ]]

test_home=$(mktemp -d)
trap 'rm -rf "$test_home"' EXIT

interactive_output=$(HOME="$test_home" PATH=/usr/bin:/bin \
  bash --noprofile --norc -ic "
    source '$repo_root/dot_bashrc'
    alias gpt
    alias ccli
    alias ll
    alias la
    alias l
    shopt -q histappend
    printf 'BASHRC_BASE_OK\\n'
  " 2>/dev/null)

grep -Fq "alias gpt='codex'" <<<"$interactive_output"
grep -Fq "alias ccli='claude'" <<<"$interactive_output"
grep -Fq 'BASHRC_BASE_OK' <<<"$interactive_output"

! grep -Fq '"$HOME/.cargo/env"' "$repo_root/dot_bashrc"
grep -Fq '[[ -x "$HOME/miniconda3/bin/conda" ]]' "$repo_root/dot_bashrc"
grep -Fq '_ble_contrib_fzf_base="$HOME/.config/bash/integrations/fzf"' \
  "$repo_root/dot_bashrc"

echo BASHRC_TESTS_OK
