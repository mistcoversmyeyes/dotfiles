# 跨平台 Bash Dotfiles Implementation Plan

Record status: Deprecated

Source: `docs/exec-plans/completed/2026-07-21-cross-platform-bash-dotfiles.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

> **历史执行记录：** 以下步骤、技能要求、命令及验证结果记录原工作流，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../../matt-skills-setup/migration.md)。

> **已废弃（2026-07-23）：** Windows Git Bash 已从部署目标中移除。当前决策见 [Windows Git Bash 部署目标退役设计](../../retire-windows-git-bash-target/spec.md)。

旧执行框架说明（封存原文，仅用于追溯）：

```text
> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.
```

**Goal:** 用一个 chezmoi source 同步 WSL Bash 与 Windows Git Bash 的交互配置，并在验证无回归后将 `laptop-rog` 的 Windows OpenSSH 默认 shell 切换为 Git Bash。

**Architecture:** 保留两端现有 login 文件，只共享一个交互式 `dot_bashrc`。chezmoi 额外管理固定版本 ble.sh、预生成 CLI completion 和唯一的 Oh My Posh 主题；Windows 使用严格 target allowlist，所有可选平台二进制都通过能力检测加载。

**Tech Stack:** Bash 5.1/5.2、chezmoi 2.66+、ble.sh 0.4.0-devel3、fzf 0.74+、Oh My Posh 29.28、Windows OpenSSH、Git for Windows/MSYS2。

## Global Constraints

- 唯一 source of truth 是 `/home/yuming/.local/share/chezmoi`。
- Linux 现有 `.profile` 和 Windows 现有 `.bash_profile` 不修改、不纳入本次 target。
- Windows 首版只部署 `.bashrc`、`.config/bash/**` 和 `.config/oh-my-posh/powerlevel10k_modern.omp.json`。
- `gpt=codex`、`ccli=claude`、`ll`、`la`、`l` 无条件定义。
- completion 必须预生成；shell 启动时不得调用 CLI 生成 completion。
- fzf、zoxide、Oh My Posh 二进制不由 chezmoi 安装；缺失时静默跳过。
- Nerd Font 是终端客户端前置条件，不维护 ASCII 主题。
- 非交互 Bash 必须在 `.bashrc` 开头返回，不输出 profile 噪声。
- 不修改任务范围外的 SSH、Zsh、Neovim、1Password 配置。
- 当前 `/home/yuming/.1password/agent.sock` 返回 `Connection refused`；远端阶段开始前必须恢复 agent，不能绕过认证。

---

### Task 1: 建立跨平台 chezmoi 边界

**Files:**
- Modify: `AGENTS.md`
- Create: `.chezmoiignore.tmpl`
- Rename/Modify: `.chezmoiexternal.toml` -> `.chezmoiexternal.toml.tmpl`
- Create: `tests/verify-chezmoi-bash-targets.sh`

**Interfaces:**
- Consumes: chezmoi 内置模板变量 `.chezmoi.os`。
- Produces: Windows Bash allowlist、Linux-only Oh My Zsh externals、两端共用的固定 ble.sh external。

- [ ] **Step 1: 写失败的边界测试**

创建 `tests/verify-chezmoi-bash-targets.sh`：

```bash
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
```

- [ ] **Step 2: 运行测试并确认失败**

Run: `bash tests/verify-chezmoi-bash-targets.sh`

Expected: FAIL，因为 `AGENTS.md` 尚未声明 Windows Git Bash，且 ignore/external 模板尚不存在。

- [ ] **Step 3: 实现最小 target 配置**

将 `AGENTS.md` 的平台约束改为：

```markdown
- 本仓库是 chezmoi 的 dotfiles 存放仓库
- 本仓库支持 Linux Desktop / WSL2；Windows 仅支持 Git for Windows 的 Bash，并且只 apply 经过审核的 Bash 子集
- 本仓库的配置采用 chezmoi 管理非敏感部分，使用 1Password 管理敏感部分
- 将本地 dotfiles 纳入 chezmoi 管理时，敏感内容必须先上传到 1Password，再替换为借助 op 管理的模板
```

创建 `.chezmoiignore.tmpl`，Windows 从全量忽略中只放行 Bash target 及其父目录：

```text
{{ if eq .chezmoi.os "windows" }}
*
!.bashrc
!.config
!.config/bash
!.config/bash/**
!.config/oh-my-posh
!.config/oh-my-posh/powerlevel10k_modern.omp.json
{{ end }}
```

将 `.chezmoiexternal.toml` 改名为 `.chezmoiexternal.toml.tmpl`，保留 Linux/WSL 的 Zsh externals，并为所有平台增加校验过的 ble.sh archive：

```toml
{{ if ne .chezmoi.os "windows" }}
[".oh-my-zsh/custom/plugins/zsh-autosuggestions"]
type = "git-repo"
url = "https://gitee.com/mirrors/zsh-autosuggestions.git"

[".oh-my-zsh/custom/plugins/zsh-syntax-highlighting"]
type = "git-repo"
url = "https://gitee.com/fast-mirrors/zsh-syntax-highlighting.git"

[".oh-my-zsh/custom/themes/powerlevel10k"]
type = "git-repo"
url = "https://gitee.com/romkatv/powerlevel10k.git"
{{ end }}

[".config/bash/vendor/blesh"]
type = "archive"
url = "https://github.com/akinomyoga/ble.sh/releases/download/v0.4.0-devel3/ble-0.4.0-devel3.tar.xz"
format = "tar.xz"
stripComponents = 1
exact = true
checksum.sha256 = "c8612ee612bc6b10dbfd6e85c6cbdfd7caf152a12d1f9de22ea0a9d735b3080c"
```

- [ ] **Step 4: 验证配置**

Run:

```bash
bash tests/verify-chezmoi-bash-targets.sh
chezmoi doctor
chezmoi diff --no-pager
```

Expected: `CHEZMOI_BASH_TARGETS_OK`；chezmoi 可解析模板；diff 只显示本任务预期 target。

- [ ] **Step 5: 提交**

```bash
git add AGENTS.md .chezmoiignore.tmpl .chezmoiexternal.toml.tmpl tests/verify-chezmoi-bash-targets.sh
git add -u .chezmoiexternal.toml
git commit -m "feat(chezmoi): add Windows Bash target boundary"
```

---

### Task 2: 重写共享 `.bashrc`

**Files:**
- Modify: `dot_bashrc`
- Create: `tests/verify-bashrc.sh`

**Interfaces:**
- Consumes: `$HOME/.config/bash/completions/*.bash`、`$HOME/.config/bash/vendor/blesh/ble.sh`、`$HOME/.config/oh-my-posh/powerlevel10k_modern.omp.json`。
- Produces: 稳定 alias/history、可选 Conda/ble/fzf/zoxide/Oh My Posh 初始化、无输出的非交互路径。

- [ ] **Step 1: 写失败的 Bash 行为测试**

创建 `tests/verify-bashrc.sh`：

```bash
#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

bash -n "$repo_root/dot_bashrc"

noninteractive_output=$(HOME=$(mktemp -d) bash --noprofile --norc -c \
  "source '$repo_root/dot_bashrc'; printf AFTER")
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

echo BASHRC_TESTS_OK
```

- [ ] **Step 2: 运行测试并确认失败**

Run: `bash tests/verify-bashrc.sh`

Expected: FAIL，因为 `gpt`/`ccli` 尚不存在，且当前 `.bashrc` 仍重复加载 Cargo、无条件执行 Conda fallback。

- [ ] **Step 3: 写入最小共享 `.bashrc`**

将 `dot_bashrc` 重写为以下结构：

```bash
# Shared interactive Bash configuration managed by chezmoi.

case $- in
    *i*) ;;
    *) return ;;
esac

if [[ ${__CHEZMOI_BASHRC_LOADED:-0} == 1 ]]; then
    return
fi
__CHEZMOI_BASHRC_LOADED=1

HISTCONTROL=ignoreboth:erasedups
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s histappend checkwinsize

__bash_history_sync() {
    history -a
    history -n
}
PROMPT_COMMAND="__bash_history_sync${PROMPT_COMMAND:+;$PROMPT_COMMAND}"

if [[ -x "$HOME/miniconda3/bin/conda" ]]; then
    __conda_setup=$("$HOME/miniconda3/bin/conda" shell.bash hook 2>/dev/null) &&
        eval "$__conda_setup"
elif [[ -r "$HOME/miniconda3/etc/profile.d/conda.sh" ]]; then
    source "$HOME/miniconda3/etc/profile.d/conda.sh"
fi
unset __conda_setup

if command -v dircolors >/dev/null 2>&1; then
    if [[ -r "$HOME/.dircolors" ]]; then
        eval "$(dircolors -b "$HOME/.dircolors")"
    else
        eval "$(dircolors -b)"
    fi
    alias ls='ls --color=auto'
    alias grep='grep --color=auto'
fi

alias gpt='codex'
alias ccli='claude'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

if ! shopt -oq posix; then
    for __completion_loader in \
        /usr/share/bash-completion/bash_completion \
        /etc/bash_completion
    do
        if [[ -r $__completion_loader ]]; then
            source "$__completion_loader"
            break
        fi
    done

    for __git_completion in \
        /mingw64/share/git/completion/git-completion.bash \
        /usr/share/git/completion/git-completion.bash
    do
        if [[ -r $__git_completion ]]; then
            source "$__git_completion"
            break
        fi
    done
fi
unset __completion_loader __git_completion

if [[ -d "$HOME/.config/bash/completions" ]]; then
    for __completion_file in "$HOME/.config/bash/completions/"*.bash; do
        [[ -r $__completion_file ]] && source "$__completion_file"
    done
fi
unset __completion_file

if declare -F _codex >/dev/null 2>&1; then
    complete -F _codex -o bashdefault -o default gpt
fi

PS1='\u@\h:\w\$ '

__blesh_path="$HOME/.config/bash/vendor/blesh/ble.sh"
if [[ -r $__blesh_path ]]; then
    source "$__blesh_path" --attach=none

    if command -v fzf >/dev/null 2>&1 && declare -F ble-import >/dev/null 2>&1; then
        ble-import -d integration/fzf-completion
        ble-import -d integration/fzf-key-bindings
    fi
fi
unset __blesh_path

if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init bash)"
fi

__omp_theme="$HOME/.config/oh-my-posh/powerlevel10k_modern.omp.json"
if command -v oh-my-posh >/dev/null 2>&1 && [[ -r $__omp_theme ]]; then
    eval "$(oh-my-posh init bash --strict --config "$__omp_theme")"
fi
unset __omp_theme

if [[ -n ${BLE_VERSION:-} ]] && declare -F ble-attach >/dev/null 2>&1; then
    ble-attach
fi
```

- [ ] **Step 4: 运行测试并确认通过**

Run: `bash tests/verify-bashrc.sh`

Expected: `BASHRC_TESTS_OK`。

- [ ] **Step 5: 提交**

```bash
git add dot_bashrc tests/verify-bashrc.sh
git commit -m "feat(bash): add shared interactive profile"
```

---

### Task 3: 纳入预生成 completion 与共享主题

**Files:**
- Create: `dot_config/bash/completions/chezmoi.bash`
- Create: `dot_config/bash/completions/codex.bash`
- Create: `dot_config/bash/completions/uv.bash`
- Create: `dot_config/bash/completions/uvx.bash`
- Create: `dot_config/bash/completions/README.md`
- Create: `dot_config/oh-my-posh/powerlevel10k_modern.omp.json`
- Create: `tests/verify-bash-assets.sh`

**Interfaces:**
- Consumes: chezmoi 2.66.1、Codex CLI 0.144.6、uv/uvx 0.10.0、本机现有 Oh My Posh JSON。
- Produces: 启动时只需 source 的静态补全文件和两端共用主题。

- [ ] **Step 1: 写失败的资产测试**

创建 `tests/verify-bash-assets.sh`：

```bash
#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
completion_dir="$repo_root/dot_config/bash/completions"
theme="$repo_root/dot_config/oh-my-posh/powerlevel10k_modern.omp.json"

for name in chezmoi codex uv uvx; do
    test -s "$completion_dir/$name.bash"
    bash -n "$completion_dir/$name.bash"
done

grep -Fq 'chezmoi version v2.66.1' "$completion_dir/README.md"
grep -Fq 'codex-cli 0.144.6' "$completion_dir/README.md"
grep -Fq 'Claude Code 2.1.185 does not provide a usable Bash completion generator' \
    "$completion_dir/README.md"

jq -e . "$theme" >/dev/null
[[ $(sha256sum "$theme" | awk '{print $1}') == \
   2d7caadaee8007bf952b18eeb8d340e05c66f4179105357ba75b73d052537a89 ]]

echo BASH_ASSETS_OK
```

- [ ] **Step 2: 运行测试并确认失败**

Run: `bash tests/verify-bash-assets.sh`

Expected: FAIL，因为 completion 与主题尚未纳入 source。

- [ ] **Step 3: 生成 completion**

执行机械生成命令，并在文件首行插入生成来源注释：

```bash
mkdir -p dot_config/bash/completions
chezmoi completion bash > dot_config/bash/completions/chezmoi.bash
codex completion bash > dot_config/bash/completions/codex.bash
uv generate-shell-completion bash > dot_config/bash/completions/uv.bash
uvx --generate-shell-completion bash > dot_config/bash/completions/uvx.bash
```

`README.md` 精确记录：

```markdown
# Pre-generated Bash completions

- `chezmoi.bash`: `chezmoi completion bash`, chezmoi version v2.66.1.
- `codex.bash`: `codex completion bash`, codex-cli 0.144.6.
- `uv.bash`: `uv generate-shell-completion bash`, uv 0.10.0.
- `uvx.bash`: `uvx --generate-shell-completion bash`, uvx 0.10.0.
- Claude Code 2.1.185 does not provide a usable Bash completion generator: `claude completion bash` produced no output within 5 seconds, so no fake completion is committed.
```

- [ ] **Step 4: 纳入唯一主题**

将已验证 JSON、SHA-256 为 `2d7caadaee8007bf952b18eeb8d340e05c66f4179105357ba75b73d052537a89` 的文件复制为：

```text
dot_config/oh-my-posh/powerlevel10k_modern.omp.json
```

来源是 `/mnt/c/Users/26677/.config/oh-my-posh/powerlevel10k_modern.omp.json`，不得修改内容或生成 Bash 专用副本。

- [ ] **Step 5: 运行资产与 Bash 测试**

Run:

```bash
bash tests/verify-bash-assets.sh
bash tests/verify-bashrc.sh
```

Expected: `BASH_ASSETS_OK` 与 `BASHRC_TESTS_OK`。

- [ ] **Step 6: 提交**

```bash
git add dot_config/bash/completions dot_config/oh-my-posh tests/verify-bash-assets.sh
git commit -m "feat(bash): add generated completions and shared prompt"
```

---

### Task 4: 在 WSL 应用并验证真实 Bash

**Files:**
- Target only: `~/.bashrc`, `~/.config/bash/**`, `~/.config/oh-my-posh/powerlevel10k_modern.omp.json`
- Preserve: `~/.profile`

**Interfaces:**
- Consumes: Tasks 1-3 的 chezmoi source。
- Produces: 当前 WSL 中可工作的 Bash 交互体验和回归证据。

- [ ] **Step 1: 运行全部静态测试**

Run:

```bash
bash tests/verify-chezmoi-bash-targets.sh
bash tests/verify-bashrc.sh
bash tests/verify-bash-assets.sh
git diff --check
```

Expected: 三个 `*_OK`，无 whitespace error。

- [ ] **Step 2: 预取 external 并用临时 HOME 验证**

Run:

```bash
test_home=$(mktemp -d)
chezmoi --destination "$test_home" apply \
  --parent-dirs \
  "$test_home/.bashrc" \
  "$test_home/.config/bash" \
  "$test_home/.config/oh-my-posh/powerlevel10k_modern.omp.json"
HOME="$test_home" TERM=xterm-256color \
  bash --noprofile --rcfile "$test_home/.bashrc" -i
```

在真实交互 PTY 中逐条运行 `alias gpt`、`alias ccli`、`complete -p codex`、
`complete -p gpt`、`printf '%s\n' "$BLE_VERSION"`、`type -t fzf-history-widget`。

Expected: ble.sh 加载无错误，alias、codex/gpt completion 与 fzf integration 存在。
不得使用 `bash -i -c` 验证 ble.sh：ble.sh 检测到 `BASH_EXECUTION_STRING` 后会主动拒绝加载。

- [ ] **Step 3: 安装缺失的 Linux Oh My Posh 二进制**

若 `command -v oh-my-posh` 失败，则从官方 `https://ohmyposh.dev/install.sh` 下载到 `/tmp`，先人工检查脚本，再以参数 `-v v29.28.0` 固定安装 29.28.0 到 `$HOME/.local/bin`。安装后运行：

```bash
oh-my-posh version
```

Expected: `29.28.0`。

- [ ] **Step 4: 备份并 apply 明确 target**

Run:

```bash
backup_dir="$HOME/.local/state/chezmoi-backups/bash-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup_dir"
cp -a "$HOME/.bashrc" "$backup_dir/.bashrc"
cp -a "$HOME/.profile" "$backup_dir/.profile-reference"
chezmoi diff --no-pager .bashrc .config/bash .config/oh-my-posh/powerlevel10k_modern.omp.json
chezmoi apply .bashrc .config/bash .config/oh-my-posh/powerlevel10k_modern.omp.json
```

Expected: `.profile` hash不变；Bash targets 与 source 一致。

- [ ] **Step 5: 真实 PTY 验证**

Run:

```bash
profile_before=$(sha256sum "$HOME/.profile")
TERM=xterm-256color bash --login -i
profile_after=$(sha256sum "$HOME/.profile")
test "$profile_before" = "$profile_after"
```

在该交互 shell 中逐条检查 alias、completion、`BLE_VERSION`、fzf functions 和 `oh-my-posh version` 后退出。

Expected: 无启动错误；`.profile` hash 不变。人工检查 inline suggestion、语法高亮、Tab menu、`Ctrl-R`、`Ctrl-T`、`Alt-C` 和 Oh My Posh 渲染。

- [ ] **Step 6: 提交 WSL 验证记录**

在计划末尾的 Execution Record 填写版本、测试命令和结果，然后提交：

```bash
git add docs/exec-plans/completed/2026-07-21-cross-platform-bash-dotfiles.md
git commit -m "test(bash): record WSL interactive verification"
```

---

### Task 5: 恢复 SSH 认证并在 Windows 初始化 chezmoi

**Files:**
- Remote target: `C:\Users\admin\.local\share\chezmoi` 或 Windows chezmoi 默认 source path
- Remote managed: `C:\Users\admin\.bashrc`, `C:\Users\admin\.config\bash\**`, `C:\Users\admin\.config\oh-my-posh\powerlevel10k_modern.omp.json`
- Preserve: `C:\Users\admin\.bash_profile`

**Interfaces:**
- Consumes: 已推送到 `origin/main` 的 Tasks 1-4。
- Produces: Windows 原生 chezmoi target、严格 allowlist 审计结果、可工作的直接 Git Bash。

- [ ] **Step 1: 恢复并验证 1Password SSH agent**

Run:

```bash
SSH_AUTH_SOCK=/home/yuming/.1password/agent.sock ssh-add -l
ssh laptop-rog 'Write-Output SSH_PWSH_OK'
```

Expected: agent 列出密钥；远端返回 `SSH_PWSH_OK`。若 socket 仍 `Connection refused`，停止远端阶段并要求用户解锁/重启 1Password；不得改用新密钥或密码绕过。

- [ ] **Step 2: 推送本地提交**

Run:

```bash
git push origin main
```

Expected: `origin/main` 包含 spec、plan 与实现提交。

- [ ] **Step 3: 安装 Windows 原生 chezmoi**

在仍以 Pwsh 为默认 shell 时运行：

```powershell
winget install --id twpayne.chezmoi -e --accept-package-agreements --accept-source-agreements
```

Expected: `chezmoi.exe --version` 成功。

- [ ] **Step 4: 初始化私有仓库但不 apply**

在 Git Bash 中验证远端 GitHub SSH 认证，然后初始化：

```bash
ssh -T git@github.com
chezmoi init git@github.com:mistcoversmyeyes/dotfiles.git
```

Expected: source 拉取成功；未改写 HOME target。若远端 GitHub SSH 认证失败，停止并修复既有认证，不复制 token 到命令行。

- [ ] **Step 5: 审计 Windows target state**

在 Git Bash 中运行：

```bash
chezmoi managed
chezmoi ignored
chezmoi diff --no-pager
```

Expected managed target 仅包含：

```text
.bashrc
.config/bash/**
.config/oh-my-posh/powerlevel10k_modern.omp.json
```

出现 `.profile`、`.bash_profile`、`.ssh`、`.oh-my-zsh`、systemd、Nix、Neovim 或 1Password target 时立即停止。

- [ ] **Step 6: 备份并 apply**

在 Pwsh 中创建时间戳备份，保留 `.bash_profile`；随后在 Git Bash 中 apply allowlist：

```bash
chezmoi apply .bashrc .config/bash .config/oh-my-posh/powerlevel10k_modern.omp.json
```

Expected: `.bash_profile` hash 不变，managed files 与 source hash 一致。

- [ ] **Step 7: 直接 Git Bash 验证**

Run from Pwsh without `-c`:

```powershell
& 'C:\Program Files\Git\bin\bash.exe' --login -i
```

在打开的 Git Bash 中逐条运行 `alias gpt`、`alias ccli`、`complete -p codex`、
`complete -p gpt`、`printf '%s\n' "$BLE_VERSION"`、`type -t fzf-history-widget`。

Expected: 无启动错误。人工验证 inline suggestion、语法高亮、fzf 和 Oh My Posh。

---

### Task 6: 切换 Windows OpenSSH 默认 shell 并完成端到端验证

**Files:**
- Remote registry: `HKLM\SOFTWARE\OpenSSH\DefaultShell`
- Remote registry: `HKLM\SOFTWARE\OpenSSH\DefaultShellCommandOption`
- Verification record: `docs/exec-plans/completed/2026-07-21-cross-platform-bash-dotfiles.md`

**Interfaces:**
- Consumes: Task 5 已通过的 Git Bash HOME。
- Produces: `ssh laptop-rog` 默认进入 Git Bash，并保留远程命令、SCP/SFTP、显式 Pwsh 能力。

- [ ] **Step 1: 备份并设置注册表**

在当前 Pwsh SSH 会话中运行管理员 PowerShell：

```powershell
$stamp = Get-Date -Format yyyyMMdd-HHmmss
$backup = Join-Path $HOME ".config-backups\openssh-shell-$stamp.reg"
New-Item -ItemType Directory -Force (Split-Path $backup) | Out-Null
reg.exe export HKLM\SOFTWARE\OpenSSH $backup /y

New-ItemProperty -Path HKLM:\SOFTWARE\OpenSSH `
  -Name DefaultShell `
  -Value 'C:\Program Files\Git\bin\bash.exe' `
  -PropertyType String -Force
New-ItemProperty -Path HKLM:\SOFTWARE\OpenSSH `
  -Name DefaultShellCommandOption `
  -Value '-c' `
  -PropertyType String -Force
```

Expected: 两个值写入成功；备份路径存在。若权限不足，停止并让用户在本机管理员终端执行同样命令。

- [ ] **Step 2: 新建交互 SSH 会话验证**

Run:

```bash
ssh -t laptop-rog 'printf "SSH_GIT_BASH_OK\n"; exec bash -i'
```

Expected: `SSH_GIT_BASH_OK`，随后进入带 ble.sh 与 Oh My Posh 的 Git Bash。人工验证中文输入、suggestion、Tab menu 与 fzf 快捷键。

- [ ] **Step 3: 验证非交互 SSH**

Run:

```bash
test "$(ssh laptop-rog 'printf ok')" = ok
```

Expected: 只返回 `ok`，无 prompt/profile 噪声。

- [ ] **Step 4: 验证 SCP/SFTP**

Run:

```bash
probe=$(mktemp)
printf probe > "$probe"
scp "$probe" laptop-rog:/c/Users/admin/AppData/Local/Temp/codex-bash-probe.txt
sftp -b - laptop-rog <<'SFTP'
ls /c/Users/admin/AppData/Local/Temp/codex-bash-probe.txt
SFTP
```

Expected: 上传和查询成功。验证完成后删除远端临时 probe。

- [ ] **Step 5: 验证显式 Pwsh**

Run:

```bash
ssh -t laptop-rog 'pwsh -NoLogo -Command "Write-Output EXPLICIT_PWSH_OK"'
```

Expected: `EXPLICIT_PWSH_OK`。

- [ ] **Step 6: 最终验证与提交记录**

Run:

```bash
bash tests/verify-chezmoi-bash-targets.sh
bash tests/verify-bashrc.sh
bash tests/verify-bash-assets.sh
git diff --check
git status --short --branch
```

Expected: 全部通过；仅计划中的 Execution Record 可能待提交。填写结果后：

```bash
git add docs/exec-plans/completed/2026-07-21-cross-platform-bash-dotfiles.md
git commit -m "test(bash): record Windows SSH verification"
git push origin main
```

## Execution Record

- WSL 静态测试：2026-07-21 通过 `verify-chezmoi-bash-targets.sh`、`verify-bashrc.sh`、`verify-bash-assets.sh` 与 `git diff --check`。
- WSL 临时 HOME：绝对 destination targets apply 成功；确认 `.bashrc`、completion、ble.sh 与主题均生成。发现并修正原计划误用相对 target。
- WSL 真实 PTY：2026-07-21 通过无 `-c` 的 `bash --login -i` 验证；Oh My Posh 主题渲染正常，ble.sh 为 `0.4.0-devel3+1a5c451c`，fzf functions、alias、Codex/gpt completion 均存在。
- WSL Oh My Posh：官方脚本以 `-v v29.28.0` 安装，`oh-my-posh version` 返回 `29.28.0`。
- WSL apply：仅更新 `.bashrc`、`.config/bash/**` 与共享主题；`.profile` SHA-256 前后均为 `a3dd89824f306d974dc2221115711f5d604323a9dfc63ad32e7f3a1db74094e1`；备份位于 `~/.local/state/chezmoi-backups/bash-20260721-222500/`。
- Windows chezmoi target audit：尚未执行。
- Windows Git Bash：尚未执行。
- Windows OpenSSH / SCP / SFTP / Pwsh：尚未执行。
- 已知阻塞：`/home/yuming/.1password/agent.sock` 当前拒绝连接；Task 5 前必须恢复。
