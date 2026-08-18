# Herdr 专用 WezTerm 与目录级 CLI 启动器实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 安装并配置一个只承载 Herdr 的 Windows WezTerm，同时从 WSL 提供 `herdr-open <directory>`，保证一个规范化目录只对应一个 WezTerm 窗口和一个 Herdr named session。

**Architecture:** WSL Bash 启动器负责路径规范化、确定性 ID、`flock` 并发控制以及 WezTerm mux 查询；WezTerm 只提供 Windows 窗口、渲染、输入和剪贴板；Herdr named session 是实际的持久化与隔离边界。Herdr 配置和启动器由当前 Linux/WSL chezmoi source 管理，Windows `%USERPROFILE%\.wezterm.lua` 直接部署但不进入 chezmoi target。

**Tech Stack:** Bash 5、coreutils、util-linux `flock`、jq、shellcheck、chezmoi 2.66.1、Herdr 0.8.0、WezTerm stable `20240203-110809-5046fc22`、Windows Package Manager 1.11。

## Global Constraints

- 权威设计是 `docs/specs/2026-08-17-herdr-wezterm-cli-launcher-design.md`。
- 当前仓库只 apply 到 Linux Server / WSL；Windows（包括 Git Bash）继续被 `.chezmoiignore` 全量排除。
- WSL 分发版固定为 `Ubuntu`，用户固定为 `yuming`，Herdr 固定路径为 `/home/yuming/.local/bin/herdr`。
- `herdr-open` 始终使用调用者传入目录的 `realpath` 结果，不提升到 Git root。
- 一个规范路径确定性映射到一个 Herdr session ID 和一个 `herdr-<session-id>` WezTerm workspace ID，不建立永久映射数据库。
- 同一目录串行启动，不同目录并行；锁等待和窗口注册各自最多 10 秒，超时禁止补开第二个窗口。
- 已有 workspace 只激活；重复 workspace、无效 JSON 或未知 WezTerm 查询失败都禁止新建窗口。
- `activate-pane` 不承诺跨 Windows 虚拟桌面切换，不实现 HWND 或虚拟桌面辅助程序。
- Herdr/WSL 非零退出时保留错误窗口，不自动重启、杀进程或替换窗口。
- Windows `.wezterm.lua` 不提交到仓库；复制前若目标已存在，必须保留带时间戳的同目录备份。
- 不执行 `herdr session stop/delete`，不删除任何已有 session、socket、日志或恢复状态。
- 不修改 Windows Terminal `settings.json`。
- 不 push、不 merge；这两项仍需用户明确授权。

## File Map

- Create: `dot_config/herdr/config.toml` — Herdr 全局 UI 与双绑定快捷键。
- Create: `dot_local/bin/executable_herdr-open` — WSL CLI 唯一受支持的目录启动入口。
- Create: `tests/verify-herdr-config.sh` — Herdr TOML 结构、官方校验器和 chezmoi 渲染验证。
- Create: `tests/test-herdr-open.sh` — 启动器的路径、ID、查重、异常查询、注册、标题、锁和超时测试。
- External create/backup: `C:\Users\26677\.wezterm.lua` — 不进入 Git 和 chezmoi target 的 Windows 宿主配置。
- Update during execution: `docs/exec-plans/active/2026-08-17-herdr-wezterm-cli-launcher.md` — 勾选步骤并记录真实验证结果；人工验收后移动到 `completed/`。

## Verified Upstream Facts

- Herdr 0.8.0 的一个 action 可使用字符串数组保留多个快捷键；官方示例明确同时配置 prefix 和直接按键：[Herdr configuration](https://herdr.dev/docs/configuration/#keybindings)。本机目标 TOML 已用 `herdr config check` 验证为 `config: ok`。
- WezTerm stable 支持 `disable_default_key_bindings`、`CloseOnCleanExit`、JSON `cli list`、`activate-pane --pane-id` 和 `set-window-title --pane-id`：[default keys](https://wezterm.org/config/default-keys.html)、[exit behavior](https://wezterm.org/config/lua/config/exit_behavior.html)、[CLI list](https://wezterm.org/cli/cli/list.html)、[set-window-title](https://wezterm.org/cli/cli/set-window-title.html)。
- `wezterm start` 不加 `--always-new-process` 时会委托已有 GUI 创建新窗口；`--workspace` 指定可查询的 mux workspace：[wezterm start](https://wezterm.org/cli/start.html)。

---

### Task 1: 纳管并验证 Herdr 快捷键配置

**Files:**
- Create: `tests/verify-herdr-config.sh`
- Create: `dot_config/herdr/config.toml`

**Interfaces:**
- Consumes: `/home/yuming/.local/bin/herdr config check`、chezmoi source naming。
- Produces: 可渲染为 `~/.config/herdr/config.toml` 的有效 Herdr 0.8.0 配置。

- [ ] **Step 1: 写失败的配置验证脚本**

创建 `tests/verify-herdr-config.sh`：

```bash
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
```

- [ ] **Step 2: 运行测试并确认失败**

Run: `bash tests/verify-herdr-config.sh`

Expected: FAIL at `test -f` because `dot_config/herdr/config.toml` does not exist.

- [ ] **Step 3: 创建最小 Herdr 配置**

创建 `dot_config/herdr/config.toml`：

```toml
[keys]
focus_pane_left = ["prefix+h", "alt+left"]
focus_pane_down = ["prefix+j", "alt+down"]
focus_pane_up = ["prefix+k", "alt+up"]
focus_pane_right = ["prefix+l", "alt+right"]
split_vertical = ["prefix+v", "ctrl+alt+right"]
split_horizontal = ["prefix+minus", "ctrl+alt+down"]
close_pane = ["prefix+x", "ctrl+w"]
previous_tab = ["prefix+p", "ctrl+shift+tab"]
next_tab = ["prefix+n", "ctrl+tab"]
switch_tab = ["prefix+1..9", "ctrl+alt+1..9"]

[ui]
agent_panel_sort = "spaces"
```

- [ ] **Step 4: 验证配置和测试脚本**

Run:

```bash
bash tests/verify-herdr-config.sh
shellcheck tests/verify-herdr-config.sh
git diff --check
```

Expected: `config: ok` and `HERDR_CONFIG_OK`; shellcheck and whitespace checks exit 0.

- [ ] **Step 5: 提交原子变更**

```bash
git add dot_config/herdr/config.toml tests/verify-herdr-config.sh
git commit -m "feat(herdr): manage ergonomic keybindings"
```

---

### Task 2: 以 TDD 实现 `herdr-open`

**Files:**
- Create: `tests/test-herdr-open.sh`
- Create: `dot_local/bin/executable_herdr-open`

**Interfaces:**
- Consumes: one directory argument; WSL `Ubuntu`; `realpath`, `sha256sum`, `flock`, `jq`; WezTerm CLI JSON rows containing `workspace` and numeric `pane_id`。
- Produces: `~/.local/bin/herdr-open`; deterministic globals `SESSION_ID`, `WORKSPACE_ID`, `PATH_HASH`; exact argv launch of `wsl.exe ... herdr --session`。

- [ ] **Step 1: 写失败的启动器测试**

创建 `tests/test-herdr-open.sh`。测试通过 source guard 直接验证函数，并用共享临时文件模拟 WezTerm；不得在生产脚本中增加测试模式：

```bash
#!/usr/bin/env bash
set -uo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
script="$repo_root/dot_local/bin/executable_herdr-open"
test_root=$(mktemp -d)
trap 'rm -rf -- "$test_root"' EXIT

failures=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  failures=$((failures + 1))
}

assert_eq() {
  local expected=$1 actual=$2 label=$3
  [[ "$actual" == "$expected" ]] || fail "$label: expected <$expected>, got <$actual>"
}

assert_file_contains() {
  local file=$1 needle=$2 label=$3
  grep -Fq -- "$needle" "$file" || fail "$label: missing <$needle>"
}

test -f "$script" || {
  printf 'expected implementation to be absent for the red run: %s\n' "$script" >&2
  exit 1
}

# shellcheck source=../dot_local/bin/executable_herdr-open
source "$script"
production_preflight=$(declare -f preflight)
production_is_wsl=$(declare -f is_wsl)

mkdir -p "$test_root/repo/nested" "$test_root/项目 空间"
ln -s "$test_root/repo/nested" "$test_root/nested-link"

canonical=$(canonicalize_directory "$test_root/repo/nested") || fail 'canonicalize existing directory'
assert_eq "$(realpath "$test_root/repo/nested")" "$canonical" 'keep passed directory itself'
make_identity "$canonical"
expected_hash=$(printf '%s' "$canonical" | sha256sum)
expected_hash=${expected_hash%% *}
assert_eq "nested-${expected_hash:0:12}" "$SESSION_ID" 'ascii session id'
assert_eq "herdr-$SESSION_ID" "$WORKSPACE_ID" 'workspace id'

linked=$(canonicalize_directory "$test_root/nested-link") || fail 'canonicalize symlink'
assert_eq "$canonical" "$linked" 'symlink identity'

unicode=$(canonicalize_directory "$test_root/项目 空间") || fail 'canonicalize unicode path'
make_identity "$unicode"
unicode_hash=$(printf '%s' "$unicode" | sha256sum)
unicode_hash=${unicode_hash%% *}
assert_eq "workspace-${unicode_hash:0:12}" "$SESSION_ID" 'unicode fallback slug'

long_name=abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghij
mkdir -p "$test_root/$long_name"
make_identity "$(realpath "$test_root/$long_name")"
(( ${#SESSION_ID} <= 64 )) || fail 'session id exceeds 64 ASCII bytes'

if canonicalize_directory "$test_root/missing" >/dev/null 2>&1; then
  fail 'missing directory accepted'
fi

fake_dir="$test_root/fake-wezterm"
mkdir -p "$fake_dir"
calls="$fake_dir/calls"
: >"$calls"
FAKE_MODE=existing

preflight() { return 0; }
lock_timeout_seconds() { printf '10\n'; }
registration_timeout_seconds() { printf '10\n'; }

run_wezterm() {
  printf '%s\n' "$*" >>"$calls"
  case "$1 $2" in
    'cli list')
      case "$FAKE_MODE" in
        existing|activation-error)
          jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:7}]'
          ;;
        duplicate)
          jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:7},{workspace:$ws,pane_id:8}]'
          ;;
        invalid)
          printf '{not-json\n'
          ;;
        query-error)
          return 9
          ;;
        create|title-error)
          if [[ -f "$fake_dir/registered" ]]; then
            jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:9}]'
          else
            printf '[]\n'
          fi
          ;;
        timeout)
          printf '[]\n'
          ;;
      esac
      ;;
    'cli activate-pane')
      [[ "$FAKE_MODE" != activation-error ]]
      ;;
    'cli set-window-title')
      printf '%s\n' "$@" >"$fake_dir/title-argv"
      [[ "$FAKE_MODE" != title-error ]]
      ;;
    'start --workspace')
      printf '%s\n' "$@" >"$fake_dir/start-argv"
      printf 'start\n' >>"$fake_dir/start-events"
      [[ "$FAKE_MODE" == create || "$FAKE_MODE" == title-error ]] && : >"$fake_dir/registered"
      return 0
      ;;
    *)
      fail "unexpected fake wezterm call: $*"
      return 99
      ;;
  esac
}

existing_dir="$test_root/existing"
mkdir -p "$existing_dir"
existing_output=$(main "$existing_dir") || fail 'existing workspace activation failed'
assert_eq "herdr-open: 该目录的 Herdr 窗口已经存在，已请求激活：$(realpath "$existing_dir")" "$existing_output" 'existing stdout'
assert_file_contains "$calls" 'cli activate-pane --pane-id 7' 'activate existing pane'

FAKE_MODE=activation-error
: >"$calls"
if main "$existing_dir" >"$fake_dir/activation.out" 2>"$fake_dir/activation.err"; then
  fail 'activation failure accepted'
fi
assert_file_contains "$fake_dir/activation.out" '窗口已经存在，已请求激活' 'activation failure stdout'
assert_file_contains "$fake_dir/activation.err" '窗口存在，但 WezTerm 激活请求失败' 'activation failure diagnostic'
if grep -Fq 'start --workspace' "$calls"; then
  fail 'activation failure spawned another window'
fi

FAKE_MODE=duplicate
: >"$calls"
if main "$existing_dir" >/dev/null 2>"$fake_dir/duplicate.err"; then
  fail 'duplicate workspace accepted'
fi
assert_file_contains "$fake_dir/duplicate.err" '发现多个 WezTerm pane' 'duplicate diagnostic'
if grep -Fq 'start --workspace' "$calls"; then
  fail 'duplicate workspace spawned another window'
fi

FAKE_MODE=invalid
if main "$existing_dir" >/dev/null 2>"$fake_dir/invalid.err"; then
  fail 'invalid JSON accepted'
fi
assert_file_contains "$fake_dir/invalid.err" '返回了无效 JSON' 'invalid JSON diagnostic'

FAKE_MODE=query-error
if main "$existing_dir" >/dev/null 2>"$fake_dir/query.err"; then
  fail 'query failure accepted'
fi
assert_file_contains "$fake_dir/query.err" '无法查询 WezTerm pane' 'query failure diagnostic'

FAKE_MODE=create
rm -f -- "$fake_dir/registered" "$fake_dir/start-events"
: >"$calls"
create_dir="$test_root/concurrent"
mkdir -p "$create_dir"
main "$create_dir" >"$fake_dir/first.out" 2>"$fake_dir/first.err" &
first_pid=$!
main "$create_dir" >"$fake_dir/second.out" 2>"$fake_dir/second.err" &
second_pid=$!
wait "$first_pid" || fail 'first concurrent invocation failed'
wait "$second_pid" || fail 'second concurrent invocation failed'
start_count=$(grep -c '^start$' "$fake_dir/start-events" || true)
assert_eq '1' "$start_count" 'one spawn for concurrent same-directory calls'
assert_file_contains "$calls" 'cli set-window-title --pane-id 9 Herdr — concurrent' 'set registered window title'
activation_count=$(grep -c 'cli activate-pane --pane-id 9' "$calls" || true)
assert_eq '1' "$activation_count" 'second caller activates registered pane'

FAKE_MODE=create
rm -f -- "$fake_dir/registered" "$fake_dir/start-events"
main "$unicode" >/dev/null 2>"$fake_dir/unicode.err" || fail 'unicode and space launch failed'
mapfile -t start_argv <"$fake_dir/start-argv"
mapfile -t title_argv <"$fake_dir/title-argv"
assert_eq "$unicode" "${start_argv[8]}" 'unicode directory remains one --cd argv'
assert_eq 'Herdr — 项目 空间' "${title_argv[4]}" 'unicode basename remains one title argv'

FAKE_MODE=title-error
rm -f -- "$fake_dir/registered" "$fake_dir/start-events"
: >"$calls"
title_error_dir="$test_root/title-error"
mkdir -p "$title_error_dir"
if main "$title_error_dir" >/dev/null 2>"$fake_dir/title.err"; then
  fail 'title failure accepted'
fi
assert_file_contains "$fake_dir/title.err" '窗口已注册，但设置窗口标题失败' 'title failure diagnostic'
FAKE_MODE=existing
main "$title_error_dir" >/dev/null 2>"$fake_dir/title-retry.err" || fail 'title failure retry did not activate existing window'
title_start_count=$(grep -c '^start$' "$fake_dir/start-events" || true)
assert_eq '1' "$title_start_count" 'title failure retry does not spawn another window'

FAKE_MODE=timeout
rm -f -- "$fake_dir/registered" "$fake_dir/start-events"
registration_timeout_seconds() { printf '1\n'; }
timeout_dir="$test_root/registration-timeout"
mkdir -p "$timeout_dir"
if main "$timeout_dir" >/dev/null 2>"$fake_dir/timeout.err"; then
  fail 'registration timeout accepted'
fi
assert_file_contains "$fake_dir/timeout.err" '等待 WezTerm workspace 注册超时' 'registration timeout diagnostic'
registration_timeout_seconds() { printf '10\n'; }

lock_dir="$test_root/lock-timeout"
mkdir -p "$lock_dir"
make_identity "$(realpath "$lock_dir")"
exec {held_lock}>"/tmp/herdr-open-$PATH_HASH.lock"
flock "$held_lock"
lock_timeout_seconds() { printf '1\n'; }
if main "$lock_dir" >/dev/null 2>"$fake_dir/lock.err"; then
  fail 'lock timeout accepted'
fi
assert_file_contains "$fake_dir/lock.err" '等待目录启动锁超时' 'lock timeout diagnostic'
flock -u "$held_lock"
exec {held_lock}>&-

eval "$production_preflight"
is_wsl() { return 1; }
if preflight >/dev/null 2>"$fake_dir/non-wsl.err"; then
  fail 'non-WSL preflight accepted'
fi
assert_file_contains "$fake_dir/non-wsl.err" '只支持从 WSL 运行' 'non-WSL diagnostic'
eval "$production_is_wsl"

if (( failures > 0 )); then
  printf '%d herdr-open test(s) failed\n' "$failures" >&2
  exit 1
fi

echo HERDR_OPEN_TESTS_OK
```

- [ ] **Step 2: 运行测试并确认失败**

Run: `bash tests/test-herdr-open.sh`

Expected: FAIL because `dot_local/bin/executable_herdr-open` does not exist.

- [ ] **Step 3: 实现启动器**

创建 `dot_local/bin/executable_herdr-open`：

```bash
#!/usr/bin/env bash
set -uo pipefail

HERDR_BIN=/home/yuming/.local/bin/herdr
WSL_EXE='C:\Windows\System32\wsl.exe'
WEZTERM_BIN=
SESSION_ID=
WORKSPACE_ID=
PATH_HASH=
ORIGINAL_BASENAME=
MATCHING_PANES=()

usage() {
  printf 'usage: herdr-open <directory>\n'
}

die() {
  printf 'herdr-open: %s\n' "$1" >&2
  return 1
}

is_wsl() {
  [[ -r /proc/sys/kernel/osrelease ]] && grep -qi microsoft /proc/sys/kernel/osrelease
}

resolve_wezterm_bin() {
  local from_path candidate
  from_path=$(command -v wezterm.exe 2>/dev/null || true)
  for candidate in \
    "$from_path" \
    '/mnt/c/Program Files/WezTerm/wezterm.exe' \
    '/mnt/c/Users/26677/AppData/Local/Programs/WezTerm/wezterm.exe'
  do
    if [[ -n "$candidate" && -f "$candidate" ]]; then
      WEZTERM_BIN=$candidate
      return 0
    fi
  done
  die '找不到 wezterm.exe；请先安装 Windows WezTerm'
}

preflight() {
  is_wsl || { die '只支持从 WSL 运行'; return 1; }
  [[ ${WSL_DISTRO_NAME:-} == Ubuntu ]] || { die '当前 WSL 分发版不是 Ubuntu'; return 1; }
  [[ $(id -un) == yuming ]] || { die '当前 WSL 用户不是 yuming'; return 1; }

  local command_name
  for command_name in realpath sha256sum flock jq; do
    command -v "$command_name" >/dev/null 2>&1 || {
      die "缺少依赖：$command_name"
      return 1
    }
  done

  [[ -x "$HERDR_BIN" ]] || { die "Herdr 不可执行：$HERDR_BIN"; return 1; }
  resolve_wezterm_bin || return 1
  "$WEZTERM_BIN" --version >/dev/null 2>&1 || {
    die 'Windows interop 无法执行 wezterm.exe'
    return 1
  }
}

canonicalize_directory() {
  local input=$1
  [[ -d "$input" ]] || { die "目录不存在：$input"; return 1; }
  realpath -- "$input"
}

make_identity() {
  local canonical=$1 slug
  ORIGINAL_BASENAME=$(basename -- "$canonical")
  PATH_HASH=$(printf '%s' "$canonical" | sha256sum)
  PATH_HASH=${PATH_HASH%% *}

  slug=$(printf '%s' "$ORIGINAL_BASENAME" | LC_ALL=C sed -E 's/[^A-Za-z0-9._-]+/-/g; s/^-+//; s/-+$//')
  slug=$(printf '%s' "$slug" | LC_ALL=C cut -b 1-51)
  [[ -n "$slug" ]] || slug=workspace

  SESSION_ID="${slug}-${PATH_HASH:0:12}"
  WORKSPACE_ID="herdr-$SESSION_ID"
}

run_wezterm() {
  "$WEZTERM_BIN" "$@"
}

query_panes() {
  local output
  output=$(run_wezterm cli list --format json) || {
    die '无法查询 WezTerm pane；为避免重复窗口，本次不创建窗口'
    return 1
  }
  jq -e 'type == "array" and all(.[]; (.workspace | type == "string") and (.pane_id | type == "number"))' \
    >/dev/null 2>&1 <<<"$output" || {
      die 'wezterm cli list 返回了无效 JSON；为避免重复窗口，本次不创建窗口'
      return 1
    }
  printf '%s\n' "$output"
}

load_matching_panes() {
  local json=$1
  mapfile -t MATCHING_PANES < <(
    jq -r --arg workspace "$WORKSPACE_ID" \
      '.[] | select(.workspace == $workspace) | .pane_id' <<<"$json"
  )
}

activate_existing() {
  local canonical=$1 pane_id=$2
  printf 'herdr-open: 该目录的 Herdr 窗口已经存在，已请求激活：%s\n' "$canonical"
  run_wezterm cli activate-pane --pane-id "$pane_id" || {
    die "窗口存在，但 WezTerm 激活请求失败：$canonical"
    return 1
  }
}

lock_timeout_seconds() {
  printf '10\n'
}

registration_timeout_seconds() {
  printf '10\n'
}

spawn_and_register() {
  local canonical=$1 json deadline title
  run_wezterm start \
    --workspace "$WORKSPACE_ID" \
    -- \
    "$WSL_EXE" \
    -d Ubuntu \
    --cd "$canonical" \
    --exec "$HERDR_BIN" \
    --session "$SESSION_ID" || {
      die 'WezTerm 窗口创建请求失败'
      return 1
    }

  deadline=$((SECONDS + $(registration_timeout_seconds)))
  while (( SECONDS < deadline )); do
    json=$(query_panes) || return 1
    load_matching_panes "$json"
    case ${#MATCHING_PANES[@]} in
      0)
        sleep 0.1
        ;;
      1)
        title="Herdr — $ORIGINAL_BASENAME"
        run_wezterm cli set-window-title --pane-id "${MATCHING_PANES[0]}" "$title" || {
          die '窗口已注册，但设置窗口标题失败；禁止补开第二个窗口'
          return 1
        }
        return 0
        ;;
      *)
        die "发现多个 WezTerm pane 使用 workspace $WORKSPACE_ID；禁止继续创建"
        return 1
        ;;
    esac
  done

  die "等待 WezTerm workspace 注册超时：$WORKSPACE_ID；禁止补开第二个窗口"
}

open_locked() (
  local canonical=$1 json lock_file lock_fd
  lock_file="/tmp/herdr-open-$PATH_HASH.lock"
  exec {lock_fd}>"$lock_file"
  flock -w "$(lock_timeout_seconds)" "$lock_fd" || {
    die "等待目录启动锁超时：$canonical；禁止补开第二个窗口"
    return 1
  }

  json=$(query_panes) || return 1
  load_matching_panes "$json"
  case ${#MATCHING_PANES[@]} in
    0)
      spawn_and_register "$canonical"
      ;;
    1)
      activate_existing "$canonical" "${MATCHING_PANES[0]}"
      ;;
    *)
      die "发现多个 WezTerm pane 使用 workspace $WORKSPACE_ID；禁止继续创建"
      return 1
      ;;
  esac
)

main() {
  if (( $# != 1 )); then
    usage >&2
    return 64
  fi

  preflight || return 1

  local canonical
  canonical=$(canonicalize_directory "$1") || return 1
  make_identity "$canonical"
  open_locked "$canonical"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
```

- [ ] **Step 4: 运行测试并只修复真实失败**

Run:

```bash
bash tests/test-herdr-open.sh
shellcheck dot_local/bin/executable_herdr-open tests/test-herdr-open.sh
git diff --check
```

Expected: `HERDR_OPEN_TESTS_OK`; shellcheck and whitespace checks exit 0. If the red test itself contains a wrong mock assumption, correct the test and record the exact reason in this plan before changing production behavior.

- [ ] **Step 5: 提交原子变更**

```bash
git add dot_local/bin/executable_herdr-open tests/test-herdr-open.sh
git commit -m "feat(herdr): add directory window launcher"
```

---

### Task 3: 安装 WezTerm 并部署专用 Windows 配置

**Files:**
- External create: `C:\Users\26677\.wezterm.lua`
- External backup when needed: `C:\Users\26677\.wezterm.lua.before-herdr-<yyyyMMdd-HHmmss>`
- Temporary staging: `/tmp/herdr-wezterm-config/.wezterm.lua`

**Interfaces:**
- Consumes: winget package `wez.wezterm`; `MesloLGS NF`; WSL Herdr absolute path。
- Produces: WezTerm stable executable and a host config that leaves only copy/paste bindings enabled。

- [ ] **Step 1: 再次确认安装输入没有漂移**

Run:

```bash
winget.exe show --id wez.wezterm --exact --source winget --accept-source-agreements
```

Expected: package ID `wez.wezterm`, publisher `Wez Furlong`, version `20240203-110809-5046fc22`. If the stable package version changed, stop this task and refresh the WezTerm CLI/config compatibility checks in the active plan before installation.

- [ ] **Step 2: 安装 WezTerm stable**

Run:

```bash
winget.exe install \
  --id wez.wezterm \
  --exact \
  --source winget \
  --silent \
  --disable-interactivity \
  --accept-package-agreements \
  --accept-source-agreements
```

Expected: winget reports a successful install. Then locate and verify the binary without requiring a WSL restart:

```bash
find '/mnt/c/Program Files/WezTerm' \
     '/mnt/c/Users/26677/AppData/Local/Programs/WezTerm' \
     -maxdepth 2 -type f -iname wezterm.exe -print
source dot_local/bin/executable_herdr-open
resolve_wezterm_bin
wezterm_bin=$WEZTERM_BIN
"$wezterm_bin" --version
```

Expected: the search prints one executable path and `--version` contains `20240203-110809-5046fc22`.

- [ ] **Step 3: 验证字体前提**

```bash
source dot_local/bin/executable_herdr-open
resolve_wezterm_bin
wezterm_bin=$WEZTERM_BIN
"$wezterm_bin" ls-fonts --list-system | rg -F 'MesloLGS NF'
```

Expected: at least one matching system font. A missing font blocks config deployment because the approved config does not include a font fallback.

- [ ] **Step 4: 在临时目录生成完整 Lua 配置**

Create `/tmp/herdr-wezterm-config/.wezterm.lua` with `apply_patch`:

```lua
local wezterm = require 'wezterm'
local config = wezterm.config_builder()

config.default_prog = {
  'C:\\Windows\\System32\\wsl.exe',
  '-d',
  'Ubuntu',
  '--cd',
  '~',
  '--exec',
  '/home/yuming/.local/bin/herdr',
}

config.initial_cols = 160
config.initial_rows = 48
config.font = wezterm.font 'MesloLGS NF'
config.font_size = 14.0
config.enable_tab_bar = false
config.disable_default_key_bindings = true
config.exit_behavior = 'CloseOnCleanExit'

config.keys = {
  {
    key = 'C',
    mods = 'CTRL|SHIFT',
    action = wezterm.action.CopyTo 'Clipboard',
  },
  {
    key = 'V',
    mods = 'CTRL|SHIFT',
    action = wezterm.action.PasteFrom 'Clipboard',
  },
}

wezterm.on('format-window-title', function(tab)
  if tab.window_title and tab.window_title ~= '' then
    return tab.window_title
  end
  return 'Herdr'
end)

return config
```

- [ ] **Step 5: 在复制前验证临时配置**

```bash
source dot_local/bin/executable_herdr-open
resolve_wezterm_bin
wezterm_bin=$WEZTERM_BIN
staged_config=$(wslpath -w /tmp/herdr-wezterm-config/.wezterm.lua)
"$wezterm_bin" --config-file "$staged_config" show-keys --lua
"$wezterm_bin" --config-file "$staged_config" ls-fonts --text Herdr
```

Expected: both commands exit 0; keyboard output contains only the two explicit clipboard key assignments and no WezTerm pane/tab/window shortcut; font resolution uses `MesloLGS NF`.

- [ ] **Step 6: 备份并复制到 Windows 用户目录**

```bash
staged_config=$(wslpath -w /tmp/herdr-wezterm-config/.wezterm.lua)
powershell.exe -NoProfile -Command '
$source = $args[0]
$target = Join-Path $HOME ".wezterm.lua"
if (Test-Path -LiteralPath $target) {
  $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
  Copy-Item -LiteralPath $target -Destination "$target.before-herdr-$stamp"
}
Copy-Item -LiteralPath $source -Destination $target
' "$staged_config"
```

Expected: `C:\Users\26677\.wezterm.lua` exists. If a previous config existed, exactly one timestamped backup from this run exists beside it.

- [ ] **Step 7: 验证真实目标配置和 WSL 可发现性**

```bash
source dot_local/bin/executable_herdr-open
resolve_wezterm_bin
wezterm_bin=$WEZTERM_BIN
"$wezterm_bin" --config-file 'C:\Users\26677\.wezterm.lua' show-keys --lua
bash tests/test-herdr-open.sh
```

Expected: config loads; the launcher test still passes; `resolve_wezterm_bin` finds either the refreshed PATH entry or one of the two approved installation paths.

No Git commit is created for this task: the only persistent changes are the installed Windows package and the deliberately untracked Windows user config. Record the installed binary path, version, target config SHA-256 and any backup path in this active plan.

---

### Task 4: 精确 apply WSL targets

**Files:**
- Deploy: `~/.config/herdr/config.toml`
- Deploy: `~/.local/bin/herdr-open`

**Interfaces:**
- Consumes: the two verified chezmoi source files from Tasks 1 and 2。
- Produces: executable WSL CLI and active Herdr keymap; no Windows target。

- [ ] **Step 1: 运行仓库测试和渲染预检**

```bash
bash tests/verify-herdr-config.sh
bash tests/test-herdr-open.sh
shellcheck tests/verify-herdr-config.sh tests/test-herdr-open.sh dot_local/bin/executable_herdr-open
chezmoi cat ~/.config/herdr/config.toml
chezmoi cat ~/.local/bin/herdr-open
```

Expected: both test success markers; shellcheck exits 0; both target files render. Confirm `.chezmoiignore` still contains the Windows full-ignore rule.

- [ ] **Step 2: 审查精确 target diff**

```bash
chezmoi diff --no-pager ~/.config/herdr/config.toml ~/.local/bin/herdr-open
```

Expected: only the approved Herdr config and new launcher. Existing `[ui] agent_panel_sort = "spaces"` remains present.

- [ ] **Step 3: 只 apply 两个 WSL target**

```bash
chezmoi apply --verbose ~/.config/herdr/config.toml ~/.local/bin/herdr-open
```

Expected: `~/.local/bin/herdr-open` is executable; no Windows target appears.

- [ ] **Step 4: 验证部署结果并刷新当前 Herdr 配置**

```bash
test -x ~/.local/bin/herdr-open
test "$(command -v herdr-open)" = /home/yuming/.local/bin/herdr-open
cmp dot_config/herdr/config.toml ~/.config/herdr/config.toml
cmp dot_local/bin/executable_herdr-open ~/.local/bin/herdr-open
/home/yuming/.local/bin/herdr config check
/home/yuming/.local/bin/herdr server reload-config
```

Expected: both `cmp` commands exit 0; `config: ok`; the running default session accepts the reload. New named sessions will load the same config on creation.

No Git commit is created because this task only deploys already committed source files.

---

### Task 5: 真实窗口验证和用户人工验收

**Files:**
- Runtime only: WezTerm windows and Herdr named sessions for the two selected directories。

**Interfaces:**
- Consumes: installed WezTerm, deployed `.wezterm.lua`, deployed `herdr-open`。
- Produces: technical evidence plus the user's manual acceptance decision。

- [ ] **Step 1: 验证首次无 GUI 查询行为**

Ensure no WezTerm GUI window is open, then run:

```bash
source ~/.local/bin/herdr-open
resolve_wezterm_bin
wezterm_bin=$WEZTERM_BIN
"$wezterm_bin" cli list --format json
```

Expected for the pinned stable build: exit 0 and valid JSON, normally `[]` because the CLI may auto-start an empty mux service. Any nonzero result blocks the launch test; capture stderr and update the query classifier before proceeding rather than treating the error as “no windows.”

- [ ] **Step 2: 从两个真实目录启动两个独立窗口**

```bash
herdr-open /mnt/c/Users/26677/.local/share/chezmoi
herdr-open /home/yuming/self_study/CS229
```

Expected: two WezTerm windows, two distinct `herdr-*` workspaces, two distinct Herdr named sessions, titles respectively containing `chezmoi` and `CS229`.

Collect structural evidence:

```bash
"$wezterm_bin" cli list --format json | jq '[.[] | select(.workspace | startswith("herdr-")) | {window_id,pane_id,workspace,window_title,cwd}]'
/home/yuming/.local/bin/herdr session list
```

- [ ] **Step 3: 验证同目录查重和激活**

```bash
herdr-open /mnt/c/Users/26677/.local/share/chezmoi
```

Expected stdout:

```text
herdr-open: 该目录的 Herdr 窗口已经存在，已请求激活：/mnt/c/Users/26677/.local/share/chezmoi
```

Expected: WezTerm window count does not increase; the existing pane receives the activation request. Cross-virtual-desktop switching is not judged.

- [ ] **Step 4: 用户人工验证窗口与快捷键**

The user manually checks in either Herdr window:

- Initial size is approximately 160×48, font is MesloLGS NF 14, WezTerm tab bar is hidden.
- `Alt+Left/Down/Up/Right` moves Herdr pane focus.
- `Ctrl+Alt+Right` and `Ctrl+Alt+Down` create right/down Herdr splits.
- `Ctrl+W` closes the focused Herdr pane.
- `Ctrl+Shift+Tab`, `Ctrl+Tab`, and `Ctrl+Alt+1..9` navigate Herdr tabs.
- Existing `prefix+h/j/k/l`, `prefix+v`, `prefix+minus`, `prefix+x`, `prefix+p/n`, and `prefix+1..9` still work.
- `Ctrl+Shift+C` and `Ctrl+Shift+V` are handled by WezTerm; Herdr direct shortcuts are not intercepted by WezTerm.

- [ ] **Step 5: 用户人工验证正常 detach 与重新连接**

In one window, use `prefix+q` to detach.

Expected: the WezTerm window closes because Herdr exits cleanly; the named session remains in `herdr session list`. Run the same `herdr-open` command again; expected: a new window attaches to the existing named session and restores its Herdr workspace state.

- [ ] **Step 6: 用户人工验证异常退出保留故障现场**

Launch an isolated failure probe that uses the same WezTerm config but no Herdr session:

```bash
"$wezterm_bin" start \
  --workspace herdr-exit-behavior-probe \
  -- \
  'C:\Windows\System32\wsl.exe' \
  -d Ubuntu \
  --exec /bin/sh \
  -c 'exit 23'
```

Expected: the window remains open and shows the failed process status because `exit_behavior = 'CloseOnCleanExit'`. The user manually closes this probe after inspection.

- [ ] **Step 7: 等待用户验收结论**

Do not mark the plan complete from automated evidence alone. Ask the user whether the real window behavior and shortcuts pass. If any item fails, keep the plan under `active/`, reproduce the exact failing layer (Windows → WezTerm → Herdr), and use `superpowers:systematic-debugging` before changing config.

---

### Task 6: 归档实施证据

**Files:**
- Move: `docs/exec-plans/active/2026-08-17-herdr-wezterm-cli-launcher.md` -> `docs/exec-plans/completed/2026-08-17-herdr-wezterm-cli-launcher.md`

**Interfaces:**
- Consumes: all automated evidence and explicit user acceptance from Task 5。
- Produces: completed execution record without changing the approved design scope。

- [ ] **Step 1: 记录最终验证事实**

Append a `## Verification Record` section before moving the file. Record exact commands and outcomes for:

- installed WezTerm version and executable path;
- Windows `.wezterm.lua` SHA-256 and backup path, or “no previous file”;
- both repository test success markers and shellcheck;
- `herdr config check` and exact chezmoi target diff/apply;
- two real directory/workspace/session identities;
- same-directory no-duplicate result;
- normal detach/reattach and failure-hold observations;
- user's manual acceptance statement and date.

- [ ] **Step 2: 运行交付前完整验证**

```bash
bash tests/verify-herdr-config.sh
bash tests/test-herdr-open.sh
shellcheck tests/verify-herdr-config.sh tests/test-herdr-open.sh dot_local/bin/executable_herdr-open
/home/yuming/.local/bin/herdr config check
git diff --check main...HEAD
git diff --check
git status --short --branch
```

Expected: all checks exit 0; before archival, status shows only the tracked progress edits in this active plan and no uncommitted implementation/config files.

- [ ] **Step 3: 移动计划并提交证据**

```bash
git mv \
  docs/exec-plans/active/2026-08-17-herdr-wezterm-cli-launcher.md \
  docs/exec-plans/completed/2026-08-17-herdr-wezterm-cli-launcher.md
git add docs/exec-plans/completed/2026-08-17-herdr-wezterm-cli-launcher.md
git commit -m "docs(plan): complete herdr wezterm rollout"
```

- [ ] **Step 4: 最终状态检查**

```bash
git log --oneline --decorate main..HEAD
git status --short --branch
```

Expected: implementation commits are atomic and the worktree is clean. Stop before push or merge and report the topic branch for user review.
