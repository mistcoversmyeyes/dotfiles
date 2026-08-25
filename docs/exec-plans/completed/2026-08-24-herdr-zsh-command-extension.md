# Herdr Zsh 自定义子命令与 Completion 扩展实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在不覆盖 Herdr ELF、不改写 `herdr-open` 的前提下，为交互式 Zsh 增加 Git 风格的 `herdr <custom-subcommand>` external-command 路由，并把原生 Herdr completion 与本地 `open` completion 组合到统一的 `_herdr` 入口。

**Architecture:** `herdr()` Zsh function 只做运行时分派：PATH 中存在 `herdr-<first-arg>` 时调用 external command，否则用 `command herdr` 透传原生 CLI。`_herdr` 是 chezmoi 管理的静态 completion 文件，保留由 Herdr 0.8.2 生成并最小规范化的原生区域，再以手写 overlay 增加 `open` 候选、目录补全和 completion 路由。

**Tech Stack:** Zsh 5.8.1、Oh My Zsh `fpath`/`compdef`、Bash `herdr-open`、Herdr 0.8.2、chezmoi 2.66.1、ShellCheck、PowerShell 5.1、Git。

**Spec:** `docs/specs/2026-08-24-herdr-zsh-command-extension-design.md`

## Global Constraints

- 第一版只支持交互式 Zsh；不得增加 Bash、Fish、PowerShell 或 Elvish adapter。
- `/home/yuming/.local/bin/herdr` 必须继续是上游 ELF；不得移动、覆盖或重命名。
- `dot_local/bin/executable_herdr-open` 及其 PowerShell helper 不得修改。
- `herdr()` 只能做 external-command discovery、`shift` 和 argv/退出码透传，不得复制 launcher 业务逻辑。
- 自定义 external command 优先；`command herdr ...` 必须稳定绕过 function。
- `herdr open` 无目录时继续由 `herdr-open` 返回 usage/exit 64；不得增加默认目录。
- `_herdr` 必须是 chezmoi source 中的静态文件；不得增加 cache、mtime 检查、启动时生成或 Tab 时生成。
- 原生 completion 区域必须来自 `/home/yuming/.local/bin/herdr completion zsh`，生成版本固定记录为 `herdr 0.8.2`。
- `herdr --help` 保持上游输出，第一版不列出自定义子命令。
- project alias、alias CRUD、跨主机路径映射和 session 重命名均不在本计划。
- Windows 继续禁止 chezmoi apply；只能 apply 明确列出的 WSL targets。
- 不启动、停止或删除 Herdr named session；自动验证不得打开 WezTerm GUI。
- 不 push、不 merge，除非用户另行明确授权。

## File Map

- Create: `dot_oh-my-zsh/custom/config/herdr.zsh` — 运行时 `herdr()` external-command dispatcher。
- Modify: `dot_zshrc.tmpl` — 在现有私有 config 之后加载 `config/herdr.zsh`。
- Create: `dot_oh-my-zsh/custom/completions/_herdr` — 静态原生 completion 区域与本地 overlay。
- Create: `tests/test-herdr-zsh-extension.zsh` — 隔离的 wrapper、argv、退出码和 completion 路由测试。
- Preserve: `dot_local/bin/executable_herdr-open` — `herdr open` 的既有 external implementation。
- Preserve: `dot_local/lib/herdr-open/windows-window.ps1` — Win32 生命周期 controller。
- Update during execution: `docs/exec-plans/active/2026-08-24-herdr-zsh-command-extension.md` — 勾选步骤并记录验证；最终验收后移动到 `completed/`。

---

### Task 1: 以 TDD 建立 Zsh External-Command Dispatcher

**Files:**
- Create: `tests/test-herdr-zsh-extension.zsh`
- Create: `dot_oh-my-zsh/custom/config/herdr.zsh`
- Modify: `dot_zshrc.tmpl:89-95`

**Interfaces:**
- Consumes: Zsh 特殊关联数组 `$commands`；PATH 中的真实 `herdr` 和 `herdr-<subcommand>` executables。
- Produces: 交互式函数 `herdr()`；匹配 external command 时移除首个 subcommand 后原样转发 argv，否则原样调用 `command herdr "$@"`。

- [x] **Step 1: 写 wrapper 的失败测试与 fake executables**

创建 `tests/test-herdr-zsh-extension.zsh`：

```zsh
#!/usr/bin/env zsh
set -u

typeset -gi failures=0

fail() {
  print -u2 -r -- "FAIL: $1"
  (( failures += 1 ))
}

assert_eq() {
  local expected=$1 actual=$2 label=$3
  [[ $actual == "$expected" ]] || fail "$label expected <$expected>, got <$actual>"
}

assert_contains() {
  local path=$1 needle=$2 label=$3
  grep -F -- "$needle" "$path" >/dev/null 2>&1 || fail "$label missing <$needle>"
}

repo_root=${0:A:h:h}
wrapper=$repo_root/dot_oh-my-zsh/custom/config/herdr.zsh
zshrc=$repo_root/dot_zshrc.tmpl

[[ -f $wrapper ]] || {
  print -u2 -r -- "wrapper missing: $wrapper"
  exit 1
}

test_root=$(mktemp -d)
trap 'rm -r -- "$test_root"' EXIT
mkdir -p "$test_root/bin"

cat > "$test_root/bin/herdr" <<'SH'
#!/usr/bin/env sh
printf 'native\n' >> "$HERDR_TEST_LOG"
for arg in "$@"; do printf 'arg=<%s>\n' "$arg" >> "$HERDR_TEST_LOG"; done
printf 'native-out\n'
printf 'native-err\n' >&2
exit "${HERDR_NATIVE_STATUS:-0}"
SH

cat > "$test_root/bin/herdr-open" <<'SH'
#!/usr/bin/env sh
printf 'custom\n' >> "$HERDR_TEST_LOG"
for arg in "$@"; do printf 'arg=<%s>\n' "$arg" >> "$HERDR_TEST_LOG"; done
printf 'custom-out\n'
printf 'custom-err\n' >&2
exit "${HERDR_CUSTOM_STATUS:-0}"
SH

chmod +x "$test_root/bin/herdr" "$test_root/bin/herdr-open"
export PATH="$test_root/bin:$PATH"
export HERDR_TEST_LOG=$test_root/calls.log
rehash
source "$wrapper"

: > "$HERDR_TEST_LOG"
export HERDR_NATIVE_STATUS=17
herdr session 'space path' >$test_root/out 2>$test_root/err
status=$?
assert_eq 17 "$status" 'native exit status'
assert_eq native-out "$(<$test_root/out)" 'native stdout'
assert_eq native-err "$(<$test_root/err)" 'native stderr'
assert_contains "$HERDR_TEST_LOG" native 'native dispatch'
assert_contains "$HERDR_TEST_LOG" 'arg=<session>' 'native subcommand preserved'
assert_contains "$HERDR_TEST_LOG" 'arg=<space path>' 'native spaced arg preserved'

: > "$HERDR_TEST_LOG"
special="项目 space's *"
export HERDR_CUSTOM_STATUS=23
herdr open "$special" >$test_root/out 2>$test_root/err
status=$?
assert_eq 23 "$status" 'custom exit status'
assert_eq custom-out "$(<$test_root/out)" 'custom stdout'
assert_eq custom-err "$(<$test_root/err)" 'custom stderr'
assert_contains "$HERDR_TEST_LOG" custom 'custom dispatch'
assert_contains "$HERDR_TEST_LOG" "arg=<$special>" 'custom argv preserved'
grep -F native "$HERDR_TEST_LOG" >/dev/null 2>&1 && fail 'custom failure fell back to native'

: > "$HERDR_TEST_LOG"
export HERDR_NATIVE_STATUS=19
command herdr open bypass >/dev/null 2>/dev/null
status=$?
assert_eq 19 "$status" 'command herdr bypass status'
assert_contains "$HERDR_TEST_LOG" native 'command herdr bypass target'
assert_contains "$HERDR_TEST_LOG" 'arg=<open>' 'bypass keeps open argv'
grep -F custom "$HERDR_TEST_LOG" >/dev/null 2>&1 && fail 'command herdr reached custom command'

: > "$HERDR_TEST_LOG"
export HERDR_NATIVE_STATUS=29
herdr >/dev/null 2>/dev/null
status=$?
assert_eq 29 "$status" 'zero-argument native status'
assert_contains "$HERDR_TEST_LOG" native 'zero-argument native dispatch'

assert_contains "$zshrc" 'source "$ZSH_CUSTOM/config/herdr.zsh"' 'zshrc wrapper source'

(( failures == 0 )) || {
  print -u2 -r -- "$failures herdr zsh extension test(s) failed"
  exit 1
}
print -r -- HERDR_ZSH_EXTENSION_TESTS_OK
```

- [x] **Step 2: 运行 RED，确认 wrapper 尚不存在**

Run:

```bash
zsh tests/test-herdr-zsh-extension.zsh
```

Expected: nonzero，stderr 包含 `wrapper missing:`，且没有调用真实 Herdr 或 WezTerm。

- [x] **Step 3: 创建最小运行时 wrapper**

创建 `dot_oh-my-zsh/custom/config/herdr.zsh`：

```zsh
# Herdr external subcommand dispatcher for interactive Zsh.
herdr() {
  if (( $# > 0 )); then
    local herdr_external="herdr-$1"
    if (( $+commands[$herdr_external] )); then
      shift
      command "$herdr_external" "$@"
      return $?
    fi
  fi
  command herdr "$@"
}
```

- [x] **Step 4: 将 wrapper 接入现有 Zsh 初始化顺序**

在 `dot_zshrc.tmpl` 的既有：

```zsh
source "$ZSH_CUSTOM/config/config.zsh"
```

之后增加：

```zsh
source "$ZSH_CUSTOM/config/herdr.zsh"
```

不得移动 `fpath`、Oh My Zsh 或私有 config 的现有加载顺序。

- [x] **Step 5: 运行 GREEN 与语法检查**

Run:

```bash
zsh tests/test-herdr-zsh-extension.zsh
zsh -n dot_oh-my-zsh/custom/config/herdr.zsh
zsh -n dot_zshrc.tmpl
git diff --check
```

Expected: test 输出 `HERDR_ZSH_EXTENSION_TESTS_OK`；其余命令 exit 0。

- [x] **Step 6: 验证 chezmoi 只渲染预期 wrapper 和 zshrc**

Run:

```bash
chezmoi --source "$PWD" cat ~/.oh-my-zsh/custom/config/herdr.zsh |
  cmp - dot_oh-my-zsh/custom/config/herdr.zsh
chezmoi --source "$PWD" cat ~/.zshrc |
  grep -F 'source "$ZSH_CUSTOM/config/herdr.zsh"'
```

Expected: `cmp` exit 0；`grep` 只返回新增 source 行；不得执行 `chezmoi apply`。

- [x] **Step 7: 提交 runtime dispatcher**

```bash
git add dot_oh-my-zsh/custom/config/herdr.zsh dot_zshrc.tmpl tests/test-herdr-zsh-extension.zsh docs/exec-plans/active/2026-08-24-herdr-zsh-command-extension.md
git commit -m "feat(herdr): add zsh external command dispatcher"
```

---

### Task 2: 组合原生与自定义 Herdr Zsh Completion

**Files:**
- Modify: `tests/test-herdr-zsh-extension.zsh`
- Create: `dot_oh-my-zsh/custom/completions/_herdr`

**Interfaces:**
- Consumes: `/home/yuming/.local/bin/herdr completion zsh` 在 Herdr 0.8.2 生成的静态 Zsh completion；Task 1 的 `herdr()` runtime surface。
- Produces: `_herdr_native()`、`_herdr_native_commands()`、`_herdr_custom_open()` 和最终 `_herdr()`；`compdef _herdr herdr`。

- [x] **Step 1: 为 completion 文件、路由和静态生命周期增加失败测试**

在 `tests/test-herdr-zsh-extension.zsh` 的最终成功判断之前加入：

```zsh
completion=$repo_root/dot_oh-my-zsh/custom/completions/_herdr
[[ -f $completion ]] || {
  print -u2 -r -- "completion missing: $completion"
  exit 1
}

zsh -n "$completion" || fail 'completion zsh syntax'
assert_contains "$completion" '# Generated from herdr 0.8.2' 'completion generator version'
assert_contains "$completion" '# BEGIN GENERATED HERDR COMPLETION' 'generated region marker'
assert_contains "$completion" '# BEGIN LOCAL HERDR COMPLETION OVERLAY' 'overlay marker'
assert_contains "$completion" 'open:Open a project in a dedicated Herdr window' 'open description'

compdef() { :; }
source "$completion"

(( $+functions[_herdr_native] )) || fail '_herdr_native missing'
(( $+functions[_herdr_native_commands] )) || fail '_herdr_native_commands missing'
(( $+functions[_herdr_custom_open] )) || fail '_herdr_custom_open missing'
(( $+functions[_herdr] )) || fail '_herdr router missing'

[[ ${functions[_herdr_native_commands]} != *"'open:"* ]] ||
  fail 'native Herdr now owns open; explicit collision review required'
[[ ${functions[_herdr_commands]} == *'_herdr_native_commands'* ]] ||
  fail 'merged command list does not call native commands'
[[ ${functions[_herdr_commands]} == *'_herdr_custom_commands'* ]] ||
  fail 'merged command list does not call custom commands'
[[ ${functions[_herdr_custom_open]} == *'2:directory:_directories'* ]] ||
  fail 'open completion is not directory-only'

typeset -ga completion_calls=()
_herdr_native() { completion_calls+=(native); }
_herdr_custom_open() { completion_calls+=(open); }

words=(herdr session '')
CURRENT=3
_herdr
assert_eq native "${completion_calls[-1]-}" 'native completion route'

words=(herdr open '')
CURRENT=3
_herdr
assert_eq open "${completion_calls[-1]-}" 'custom completion route'
```

- [x] **Step 2: 运行 RED，确认 `_herdr` 尚不存在**

Run:

```bash
zsh tests/test-herdr-zsh-extension.zsh
```

Expected: nonzero，stderr 包含 `completion missing:`。

- [x] **Step 3: 生成并最小规范化 Herdr 0.8.2 原生区域**

先验证生成器身份：

```bash
/home/yuming/.local/bin/herdr --version
```

Expected: 精确输出 `herdr 0.8.2`。若版本不同，停止并先更新 spec/计划中的生成版本，不得伪造 0.8.2 header。

然后执行一次机械生成：

```bash
task_native=$(mktemp)
/home/yuming/.local/bin/herdr completion zsh >"$task_native"
awk '
  BEGIN {
    print "#compdef herdr"
    print "# Generated from herdr 0.8.2 with: /home/yuming/.local/bin/herdr completion zsh"
    print "# BEGIN GENERATED HERDR COMPLETION"
  }
  NR == 1 && $0 == "#compdef herdr" { next }
  $0 == "_herdr() {" { print "_herdr_native() {"; next }
  /^if \[ "\$funcstack\[1\]" = "_herdr" \]; then$/ { exit }
  { print }
  END { print "# END GENERATED HERDR COMPLETION" }
' "$task_native" >dot_oh-my-zsh/custom/completions/_herdr
```

生成后必须确认：

```bash
rg -n '^_herdr_native\(\)|^_herdr_commands\(\)|^# (BEGIN|END) GENERATED' \
  dot_oh-my-zsh/custom/completions/_herdr
```

Expected: 一个 `_herdr_native()`、一个原生 `_herdr_commands()` 和完整 BEGIN/END marker；不得保留原生成文件尾部的 `compdef _herdr herdr`。

- [x] **Step 4: 追加本地 completion overlay**

在生成区域之后追加以下完整内容：

```zsh

# BEGIN LOCAL HERDR COMPLETION OVERLAY
functions[_herdr_native_commands]=$functions[_herdr_commands]

_herdr_custom_commands() {
    local commands; commands=(
'open:Open a project in a dedicated Herdr window' \
    )
    _describe -t commands 'custom herdr commands' commands "$@"
}

_herdr_commands() {
    _herdr_native_commands "$@"
    _herdr_custom_commands "$@"
}

_herdr_custom_open() {
    _arguments -s -S -C \
'1:command:(open)' \
'2:directory:_directories'
}

_herdr() {
    if [[ ${words[2]-} == open ]]; then
        _herdr_custom_open "$@"
    else
        _herdr_native "$@"
    fi
}

if [[ ${funcstack[1]-} == _herdr ]]; then
    _herdr "$@"
else
    compdef _herdr herdr
fi
# END LOCAL HERDR COMPLETION OVERLAY
```

不得在 overlay 中调用 `herdr completion zsh`、写 cache、运行 `herdr-open` 或执行任何 GUI/session 副作用。

- [x] **Step 5: 运行 GREEN、静态一致性与既有 Herdr 回归测试**

Run:

```bash
zsh tests/test-herdr-zsh-extension.zsh
zsh -n dot_oh-my-zsh/custom/completions/_herdr
bash tests/test-herdr-open.sh
bash tests/verify-herdr-config.sh
shellcheck dot_local/bin/executable_herdr-open tests/test-herdr-open.sh tests/verify-herdr-config.sh
git diff --check
```

Expected:

```text
HERDR_ZSH_EXTENSION_TESTS_OK
HERDR_OPEN_TESTS_OK
config: ok
HERDR_CONFIG_OK
```

其余命令 exit 0；不得启动 WezTerm GUI。

- [x] **Step 6: 验证静态 completion 可由 chezmoi 原样渲染**

Run:

```bash
chezmoi --source "$PWD" cat ~/.oh-my-zsh/custom/completions/_herdr |
  cmp - dot_oh-my-zsh/custom/completions/_herdr
chezmoi --source "$PWD" diff \
  ~/.oh-my-zsh/custom/config/herdr.zsh \
  ~/.oh-my-zsh/custom/completions/_herdr \
  ~/.zshrc
```

Expected: `cmp` exit 0；diff 只包含三个预期 WSL targets；无 Windows target。

- [x] **Step 7: 提交 completion 组合**

```bash
git add dot_oh-my-zsh/custom/completions/_herdr tests/test-herdr-zsh-extension.zsh docs/exec-plans/active/2026-08-24-herdr-zsh-command-extension.md
git commit -m "feat(herdr): compose native and custom zsh completion"
```

---

### Task 3: 精确部署、人工验收与计划归档

**Files:**
- Deploy: `~/.oh-my-zsh/custom/config/herdr.zsh`
- Deploy: `~/.oh-my-zsh/custom/completions/_herdr`
- Deploy: `~/.zshrc`
- Move after acceptance: `docs/exec-plans/active/2026-08-24-herdr-zsh-command-extension.md` → `docs/exec-plans/completed/2026-08-24-herdr-zsh-command-extension.md`

**Interfaces:**
- Consumes: Task 1 的 `herdr()`；Task 2 的 `_herdr`；现有 `/home/yuming/.local/bin/herdr` 与 `/home/yuming/.local/bin/herdr-open`。
- Produces: 新交互式 Zsh 中可用的 `herdr open <directory>` 与组合 completion；完成的验证记录和归档计划。

- [x] **Step 1: 在 apply 前运行完整无 GUI gate**

Run:

```bash
zsh tests/test-herdr-zsh-extension.zsh
bash tests/test-herdr-open.sh
bash tests/verify-herdr-config.sh
test_win=$(wslpath -w "$PWD/tests/test-herdr-open-windows.ps1")
helper_win=$(wslpath -w "$PWD/dot_local/lib/herdr-open/windows-window.ps1")
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
  -File "$test_win" -HelperPath "$helper_win"
zsh -n dot_oh-my-zsh/custom/config/herdr.zsh
zsh -n dot_oh-my-zsh/custom/completions/_herdr
zsh -n dot_zshrc.tmpl
shellcheck dot_local/bin/executable_herdr-open tests/test-herdr-open.sh tests/verify-herdr-config.sh
git diff --check
```

Expected: 四个 suite marker `HERDR_ZSH_EXTENSION_TESTS_OK`、`HERDR_OPEN_TESTS_OK`、`HERDR_CONFIG_OK`、`HERDR_WINDOWS_CONTROLLER_TESTS_OK`；其余命令 exit 0。任一失败时停止，不 apply。

- [x] **Step 2: 审计并 apply 精确三个 WSL targets**

先运行：

```bash
chezmoi --source "$PWD" diff \
  ~/.oh-my-zsh/custom/config/herdr.zsh \
  ~/.oh-my-zsh/custom/completions/_herdr \
  ~/.zshrc
```

确认 diff 只包含 spec 批准的 wrapper、completion 和 source 行后执行：

```bash
chezmoi --source "$PWD" apply --verbose --force --no-tty --use-builtin-diff \
  ~/.oh-my-zsh/custom/config/herdr.zsh \
  ~/.oh-my-zsh/custom/completions/_herdr \
  ~/.zshrc
```

Expected: exit 0；不得 apply Windows target、Herdr config、`herdr-open` 或 PowerShell helper。

- [x] **Step 3: 运行部署后只读验证**

Run:

```bash
cmp dot_oh-my-zsh/custom/config/herdr.zsh ~/.oh-my-zsh/custom/config/herdr.zsh
cmp dot_oh-my-zsh/custom/completions/_herdr ~/.oh-my-zsh/custom/completions/_herdr
grep -F 'source "$ZSH_CUSTOM/config/herdr.zsh"' ~/.zshrc
zsh -lic 'whence -w herdr; command herdr --version; command herdr session list >/dev/null'
chezmoi --source "$PWD" diff \
  ~/.oh-my-zsh/custom/config/herdr.zsh \
  ~/.oh-my-zsh/custom/completions/_herdr \
  ~/.zshrc
```

Expected: 两个 `cmp` exit 0；`herdr: function`；版本为 `herdr 0.8.2`；最终三 target diff 为空。不得调用 `herdr open`。

- [x] **Step 4: 请求用户在新 Zsh 中进行一次人工验收**

请用户新开一个 Zsh 或执行 `exec zsh`，逐项确认：

```text
herdr <Tab>             同时显示原生命令与 open 描述
herdr session <Tab>     原生 session 子命令补全正常
herdr open <Tab>        只显示目录
herdr open              保持 usage 和 exit 64
command herdr --version 绕过 wrapper，显示 herdr 0.8.2
herdr --help             保持原生输出，不列出 open
herdr open <测试目录>    打开或激活该目录对应的既有 Herdr 窗口
```

最后一项会产生真实 GUI 副作用，只能由用户手动执行和报告；worker 不代替用户调用。

- [x] **Step 5: 根据人工结果完成或停止**

若任一 completion、透传或 `herdr open` 行为不符合预期：记录精确输入、候选/输出和退出码，保持 plan active，不归档、不声明完成。

若全部通过：在本计划末尾追加 Verification Record，包含自动 suite marker、apply 三 target、post-diff empty 和用户原话；将本文件移动到：

```text
docs/exec-plans/completed/2026-08-24-herdr-zsh-command-extension.md
```

- [x] **Step 6: 提交完成记录**

```bash
git add -A -- docs/exec-plans/active docs/exec-plans/completed
git commit -m "docs(plan): complete herdr zsh extension rollout"
```

- [x] **Step 7: 最终分支验证**

Run:

```bash
zsh tests/test-herdr-zsh-extension.zsh
bash tests/test-herdr-open.sh
bash tests/verify-herdr-config.sh
git diff --check a833619..HEAD
git status --short --branch
```

Expected: all suite markers pass；diff check exit 0；工作树 clean。不得 push 或 merge。

## Verification Record

- Final no-GUI gate: `HERDR_ZSH_COMPLETION_ALIGNMENT_TESTS_OK`（PTY columns `17/17`、`30/30`）、`HERDR_ZSH_EXTENSION_TESTS_OK`、`HERDR_OPEN_TESTS_OK`、`HERDR_CONFIG_OK`、`HERDR_WINDOWS_CONTROLLER_TESTS_OK`；Zsh syntax、ShellCheck 与 `git diff --check` 均 exit 0。
- Exact deployment: earlier authorized apply named only `~/.oh-my-zsh/custom/config/herdr.zsh`、`~/.oh-my-zsh/custom/completions/_herdr` 与 `~/.zshrc`; byte checks passed and the exact three-target built-in post-diff was empty. The alignment fix at commit `f76cc8df4043cc3ba6ec52dfc6c5fe958781a1f7` preserved the generated completion region byte-for-byte, was redeployed only to `~/.oh-my-zsh/custom/completions/_herdr`, passed `cmp`, and left its one-target post-diff empty. The final exact three-target built-in post-diff was also empty.
- Manual acceptance: the user reported that all original checklist items passed; the real `herdr open <test-directory>` opened and foregrounded the correct window. After the alignment redeploy, the user confirmed “the alignment fix is correct” and said “`open` now appears alphabetically among the other subcommands.”
