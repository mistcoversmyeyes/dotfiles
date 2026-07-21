#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo_root"

grep -Fq 'Windows Git Bash' AGENTS.md
test -f .chezmoiignore.tmpl
grep -Fq '{{ if eq .chezmoi.os "windows" }}' .chezmoiignore.tmpl
grep -Fq '!.bashrc' .chezmoiignore.tmpl
grep -Fq '!.config/bash/**' .chezmoiignore.tmpl
grep -Fq '!.config/oh-my-posh/powerlevel10k_modern.omp.json' .chezmoiignore.tmpl

test -f .chezmoiexternal.toml.tmpl
test ! -e .chezmoiexternal.toml
grep -Fq '{{ if ne .chezmoi.os "windows" }}' .chezmoiexternal.toml.tmpl
grep -Fq '[".config/bash/vendor/blesh"]' .chezmoiexternal.toml.tmpl
grep -Fq 'v0.4.0-devel3' .chezmoiexternal.toml.tmpl
grep -Fq 'c8612ee612bc6b10dbfd6e85c6cbdfd7caf152a12d1f9de22ea0a9d735b3080c' .chezmoiexternal.toml.tmpl

echo CHEZMOI_BASH_TARGETS_OK
