#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
completion_dir="$repo_root/dot_config/bash/completions"
fzf_integration_dir="$repo_root/dot_config/bash/integrations/fzf"
theme="$repo_root/dot_config/oh-my-posh/powerlevel10k_modern.omp.json"

for name in chezmoi codex uv uvx; do
    test -s "$completion_dir/$name.bash"
    bash -n "$completion_dir/$name.bash"
done

for name in key-bindings completion; do
    test -s "$fzf_integration_dir/$name.bash"
    bash -n "$fzf_integration_dir/$name.bash"
done

grep -Fq 'chezmoi version v2.66.1' "$completion_dir/README.md"
grep -Fq 'codex-cli 0.144.6' "$completion_dir/README.md"
grep -Fq 'fzf 0.74.1' "$completion_dir/README.md"
grep -Fq 'Claude Code 2.1.185 does not provide a usable Bash completion generator' \
    "$completion_dir/README.md"

jq -e . "$theme" >/dev/null
[[ $(sha256sum "$theme" | awk '{print $1}') == \
   2d7caadaee8007bf952b18eeb8d340e05c66f4179105357ba75b73d052537a89 ]]

echo BASH_ASSETS_OK
