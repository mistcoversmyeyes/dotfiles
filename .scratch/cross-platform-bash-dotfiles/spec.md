# 跨平台 Bash Dotfiles 设计

Spec status: Deprecated

Source: `docs/specs/2026-07-20-cross-platform-bash-dotfiles-design.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

> **已废弃（2026-07-23）：** Windows Git Bash 已从部署目标中移除。当前决策见 [Windows Git Bash 部署目标退役设计](../retire-windows-git-bash-target/spec.md)。

日期：2026-07-20（2026-07-21 简化修订）

## 背景

当前 dotfiles 以 `/home/yuming/.local/share/chezmoi` 为唯一 source of truth，通过 Git 仓库 `mistcoversmyeyes/dotfiles` 在 Linux Desktop 与 WSL2 主机之间同步。现在需要将 Windows Git for Windows 自带的 Bash 纳入同一管理体系。

实际使用边界是：

- Linux/WSL 的日常 shell 是 Zsh，Bash 低频使用；
- Windows 低频使用，但希望通过 `ssh laptop-rog` 直接进入 Git Bash；
- 不值得为 Windows 建立第二套 dotfiles，也不值得为低频 Bash 建立复杂的跨平台 login 环境框架；
- 需要共享的是 Bash 交互体验，不是所有平台的登录环境和软件安装状态。

首个目标环境：

- WSL：`/home/yuming`，GNU Bash 5.1；
- Windows：`laptop-rog`，Git Bash 5.2，`OSTYPE=msys`、`MSYSTEM=MINGW64`；
- Git Bash HOME `/c/Users/admin` 对应 Windows `C:\Users\admin`；
- Windows 已安装 fzf 与 Oh My Posh，WSL 中的 fzf 已由用户手动升级；
- Windows 尚未安装 chezmoi，未启用作为日常环境使用的 WSL。

## 目标

1. 使用一个 chezmoi 仓库同步 WSL/Linux Bash 与 Windows Git Bash 的交互配置。
2. 使用同一份 `.bashrc`、alias、history 策略、快捷键、预生成 completion 和 Oh My Posh 主题。
3. 提供接近 Oh My Zsh 的高频、可移植体验：inline suggestion、语法高亮、增强补全菜单、模糊历史与路径选择。
4. 缺少可选工具时静默降级，Bash 本身仍能启动。
5. 不污染非交互 SSH 命令、SCP 或 SFTP。
6. 验证完成后将 `laptop-rog` 的 Windows OpenSSH 默认 shell 切换为 Git Bash。

## 非目标

- 不统一 Linux 与 Windows 的 login environment。
- 不修改或接管 Linux 现有 `.profile`。
- 不修改或接管 Git for Windows 生成的 `.bash_profile`。
- 不为 Windows 建立第二套 dotfiles 仓库或同步系统。
- 不让 chezmoi 充当 apt、winget 或其他平台包管理器。
- 不按 Oh My Zsh 插件名称追求机械对称；只迁移用户可见且可靠的能力。
- 不重构现有 Zsh、Neovim、SSH、1Password 或其他无关配置。
- 不移除 PowerShell；仅停止将它作为 `laptop-rog` 的默认 SSH 交互 shell。

## 最小结构

chezmoi 中只增加 Bash 交互所需的最小结构：

```text
dot_bashrc
dot_config/bash/
├── completions/
│   └── <预生成的常用 CLI Bash completion>
└── vendor/
    └── blesh/
dot_config/oh-my-posh/
└── powerlevel10k_modern.omp.json
```

不创建 `core/`、`platform/` 或 `profile.d/` 模块树。配置规模未证明需要拆分前，`.bashrc` 保持单文件。

两端沿用现有启动关系：

```text
WSL login Bash
  -> 现有 ~/.profile
  -> ~/.bashrc

Windows login Git Bash
  -> Git for Windows 生成的 ~/.bash_profile
  -> ~/.bashrc

interactive non-login Bash
  -> ~/.bashrc
```

Linux 现有 `.profile` 保持不变，继续负责当前已有的用户 PATH 与 Cargo 环境。现有 Conda 初始化位于 `.bashrc`，实施时保留该功能，但必须先确认 Conda 可执行文件或初始化脚本存在；Windows 未安装 Conda 时静默跳过。共享 `.bashrc` 不再重复加载 Cargo 环境，也不假定任何可选工具已经安装。

## `.bashrc` 职责

`.bashrc` 是唯一共享的 Bash 入口，按固定顺序完成：

1. 检查当前是否为交互 Bash；非交互时立即返回，不输出任何文本；
2. 设置 history 与少量稳定 shell options；
3. 对现有 Conda 等可选工具做存在性检测后初始化；
4. 定义公共 alias；
5. 加载系统或 Git for Windows 已提供的 bash-completion；
6. 加载 chezmoi 管理的预生成 CLI completion；
7. 加载固定版本 ble.sh；
8. 通过 ble.sh 官方集成加载 fzf；
9. 当命令存在时初始化 zoxide；
10. 当命令存在时以共享主题初始化 Oh My Posh；
11. 完成 `ble-attach`。

只有出现确实无法通过能力检测解决的平台差异时，才允许在 `.bashrc` 中加入一个小型 `case "${OSTYPE:-}"`。不得为了结构对称预先创建平台分支。

## 交互组件

### ble.sh

ble.sh 提供：

- 灰色 inline suggestion；
- Bash 语法高亮；
- syntax-aware completion；
- 可用 Tab、Shift-Tab 与方向键选择的补全菜单；
- 单词级和整条建议接受操作。

ble.sh 由 chezmoi external 固定版本，部署到 `.config/bash/vendor/blesh`。`.bashrc` 先以 `--noattach` 加载，在 prompt 与 fzf 集成完成后执行 `ble-attach`。

### fzf

不直接执行 `eval "$(fzf --bash)"` 覆盖 ble.sh 行编辑器，而使用 ble.sh 官方的 `integration/fzf-completion` 与 `integration/fzf-key-bindings`。

目标快捷键：

- `Ctrl-R`：模糊历史搜索；
- `Ctrl-T`：模糊文件和目录选择；
- `Alt-C`：模糊目录切换；
- `**<Tab>`：fzf 模糊补全。

实施时记录两端实际 fzf 版本并进行功能测试。不因为未使用的 `fzf --bash` 建立额外版本要求；只有实测证明现有版本不兼容时才处理版本问题。

### zoxide

仅当 `zoxide` 命令存在时初始化 Bash 集成。命令缺失时保持 Bash 原生 `cd`，不输出错误，也不由 chezmoi 自动安装。

### Oh My Posh

现有 `powerlevel10k_modern.omp.json` 纳入 chezmoi，成为唯一的 Oh My Posh 主题。Linux Bash 与 Windows Git Bash直接引用同一文件，不复制、不派生 Bash 专用主题。

Nerd Font 是 Windows Terminal、WSL 终端和 SSH 客户端的默认前置条件。远端 shell 不尝试检测字体，也不维护 ASCII 主题。Oh My Posh 程序缺失或初始化失败时使用简单、无额外输出的 PS1 fallback。

## History 与编辑行为

共享 history 配置：

- 开启 `histappend`；
- 忽略重复命令和前导空格命令；
- 提高 `HISTSIZE` 与 `HISTFILESIZE`；
- 及时写入并合并其他会话的新历史；
- Linux 与 Windows 各自保留本机 history 文件，不通过 Git 同步历史内容。

编辑模式使用 Emacs。inline suggestion 默认可用右方向键或 End 接受完整候选，并保留单词级接受能力。除非 Git Bash 实测出现相同问题，不复刻 PowerShell 中针对 PSReadLine MenuComplete 的 Backspace workaround。

## Alias

以下公共 alias 无条件定义：

- `gpt=codex`；
- `ccli=claude`；
- `ll='ls -alF'`；
- `la='ls -A'`；
- `l='ls -CF'`。

目标 CLI 未安装时，由 shell 在执行 alias 时正常报告 `command not found`。首版不迁移 `vim=nvim`、`python=python3`、`gdb='gdb -q'`、`ccr=cc-switch` 或 Zsh 配置编辑 alias。

alias 只在交互 shell 中加载，不影响 `bash -c`、SSH 远程命令或脚本。

## 预生成 completion

常用 CLI 的 Bash completion 在维护 chezmoi source 时提前生成，提交到 `.config/bash/completions/`。不得在每次 shell 启动时调用 CLI 动态生成。

每个生成文件记录生成命令和 CLI 版本。CLI 升级导致补全语法变化时，在 source 中重新生成。

必须通过验收：

- `git`；
- `ssh`；
- `chezmoi`；
- `codex`，且 `gpt` 复用相同 completion；
- `claude`，若当前 CLI 提供可靠的 Bash completion，且 `ccli` 复用相同 completion；
- `uv` 与 `uvx`。

命令存在时加载的补全可包括 `cargo`、`rustup`、`npm`、`npx`、`pnpm`、`kubectl`、`cmake`、`mvn`、`op`、`opencode` 及其他高频工具。没有可靠 Bash 生成器的工具明确记录为未支持，不伪造补全。

## chezmoi 跨平台边界

实施前更新仓库 `AGENTS.md`，将受支持目标明确为 Linux Desktop、WSL2 与 Windows Git Bash，并说明 Windows 只部署审核过的 Bash 子集。

`.chezmoiignore.tmpl` 为 Windows 定义严格 allowlist：

- `.bashrc`；
- `.config/bash/**`；
- `.config/oh-my-posh/powerlevel10k_modern.omp.json`。

Windows 不部署 `.profile`、`.bash_profile`、Zsh、systemd、Nix、Neovim、SSH、1Password、Linux 工具链配置或其他现有目标。`.chezmoiexternal.*` 同样模板化：Windows 只获取 allowlist 中固定版本的 ble.sh，不获取 Oh My Zsh externals。

首次 Windows apply 前必须检查 `chezmoi managed`、`chezmoi ignored` 与 `chezmoi diff`；出现 allowlist 之外的目标立即停止。

## 依赖管理

采用混合管理：

- chezmoi 固定并部署纯 Bash 资源 ble.sh；
- chezmoi 管理 `.bashrc`、预生成 completion 和 Oh My Posh 主题；
- fzf、zoxide、Oh My Posh 等平台二进制由各平台预先安装；
- chezmoi 不调用 apt、winget 或网络二进制安装器；
- 可选二进制缺失时 `.bashrc` 静默跳过对应集成。

## Windows chezmoi 首次 bootstrap

Windows 原生 chezmoi 的首次安装是手动、文档化的一次性操作：

1. 使用 winget 安装 Windows 原生 chezmoi；
2. 在 Git Bash 中执行 `chezmoi init` 获取现有仓库，但暂不 apply；
3. 审查 `chezmoi managed`、`chezmoi ignored` 与 `chezmoi diff`；
4. 用户确认后手动执行首次 `chezmoi apply`；
5. 之后仍由用户决定何时执行 `chezmoi update/diff/apply`。

不创建仓库外 bootstrap 脚本，不使用 `curl | shell`。现有 Windows `.bash_profile` 保持原样，不纳入 chezmoi。

## 渐进实施与回退

按以下顺序启用，每一步单独验证：

1. 共享 `.bashrc` 的交互判断、history 与 alias；
2. 系统 bash-completion 与预生成 CLI completion；
3. ble.sh；
4. ble.sh 官方 fzf integration；
5. zoxide 与共享 Oh My Posh 主题；
6. Windows OpenSSH `DefaultShell`。

每个阶段失败只回退该阶段。ble.sh 在 MSYS/SSH PTY 中失败，不推翻共享 `.bashrc`；仅禁用该组件。只有共享 `.bashrc` 本身无法可靠运行时，才考虑由同一个 chezmoi 仓库渲染 Windows 专用版本。

应用前备份 WSL 与 Windows 现有 `.bashrc`，但不修改两端 login 文件。先使用临时 HOME 或显式 `bash --rcfile` 测试，再覆盖真实目标。

## Windows OpenSSH 切换

所有 Bash 交互阶段通过后，才修改：

```text
HKLM\SOFTWARE\OpenSSH\DefaultShell
HKLM\SOFTWARE\OpenSSH\DefaultShellCommandOption
```

目标值分别为 Git for Windows `bash.exe` 的完整路径与 `-c`。修改前导出原注册表值，但不维护额外 Pwsh 登录入口。切换后使用新连接验证。

仍可显式执行 `ssh -t laptop-rog pwsh -NoLogo` 启动 PowerShell，但它不是日常入口。

## 验证标准

### 静态与 target state

- `.bashrc` 通过 `bash -n`；
- 非交互 Bash 在加载 `.bashrc` 时无输出，并且不加载 alias、prompt、ble.sh；
- Linux 与 Windows chezmoi 数据上下文均能渲染；
- Windows target state 仅包含 allowlist；
- Windows 不拉取 Oh My Zsh externals，不求值敏感模板；
- 不修改或提交任务范围外的 SSH、Zsh、Neovim、1Password 配置。

### WSL Bash

- 现有 `.profile` 内容和 login 环境行为不变；
- Bash 启动无错误；
- `gpt`、`ccli`、`ll`、`la`、`l` 存在；
- inline suggestion、语法高亮、补全菜单与 fzf 快捷键工作；
- 必选 CLI completion 能生成候选；
- zoxide 与 Oh My Posh 在已安装时正常初始化；
- 多终端 history 合并正常。

### Windows Git Bash

- 现有 `.bash_profile` 内容不变并继续加载 `.bashrc`；
- Bash 启动无错误，Windows `.exe` 与 `/c/...` 路径正常；
- 公共 alias、history、suggestion、补全、fzf 与 prompt 行为可用；
- 未安装 zoxide 等可选工具时无启动错误；
- `gpt`/`ccli` 在受支持时复用目标命令 completion。

### Windows OpenSSH

- `ssh laptop-rog` 进入交互 Git Bash；
- SSH PTY 中 ble.sh、fzf、中文输入与 prompt 正常重绘；
- `ssh laptop-rog 'printf ok'` 只返回 `ok`；
- SCP 与 SFTP 正常；
- `ssh -t laptop-rog pwsh -NoLogo` 仍可显式启动 PowerShell。

## 日常维护

日常修改只在 chezmoi source 中进行：

```text
chezmoi edit / chezmoi cd
  -> chezmoi diff
  -> 本机 apply 与验证
  -> Git commit / push
  -> 其他目标按需执行 chezmoi update/diff/apply
```

Windows 不维护手写的游离 `.bashrc`。新增能力优先使用 `command -v` 或文件存在性检测；只有真实平台差异出现时才加入一个小型平台分支。
