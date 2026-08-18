#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
config="$repo_root/dot_config/herdr/config.toml"

test -f "$config"

python3 - "$config" <<'PY'
import sys
import tomllib
from pathlib import Path

data = tomllib.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
assert data["ui"]["agent_panel_sort"] == "spaces"

expected = {
    "focus_pane_left": ["prefix+h", "alt+left"],
    "focus_pane_down": ["prefix+j", "alt+down"],
    "focus_pane_up": ["prefix+k", "alt+up"],
    "focus_pane_right": ["prefix+l", "alt+right"],
    "split_vertical": ["prefix+v", "ctrl+alt+right"],
    "split_horizontal": ["prefix+minus", "ctrl+alt+down"],
    "close_pane": ["prefix+x", "ctrl+w"],
    "previous_tab": ["prefix+p", "ctrl+shift+tab"],
    "next_tab": ["prefix+n", "ctrl+tab"],
    "switch_tab": ["prefix+1..9", "ctrl+alt+1..9"],
}
assert data["keys"] == expected
PY

HERDR_CONFIG_PATH="$config" /home/yuming/.local/bin/herdr config check

rendered=$(chezmoi --source "$repo_root" cat ~/.config/herdr/config.toml)
expected=$(<"$config")
test "$rendered" = "$expected"

echo HERDR_CONFIG_OK
