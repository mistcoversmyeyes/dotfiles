# 跨平台 Bash Dotfiles 设计

日期：2026-07-20

## 背景

当前 dotfiles 以 `/home/yuming/.local/share/chezmoi` 为唯一 source of truth，并通过 Git 仓库 `mistcoversmyeyes/dotfiles` 在 Linux Desktop 与 WSL2 主机之间同步。现在需要将 Windows Git for Windows 自带的 Bash 纳入同一套管理体系，以避免为低频使用的 Windows 环境维护第二套 dotfiles。

首个 Windows 目标为 `laptop-rog`：

- Git Bash：GNU Bash 5.2.15，运行于 MSYS2/MINGW64；
- HOME：Git Bash 中为 `/c/Users/admin`，对应 Windows 的 `C:\Users\admin`；
- Windows OpenSSH 当前默认 shell 为 PowerShell 7，待 Bash 配置验证后切换；
- 已安装 fzf 0.74 与 Oh My Posh 29.28；
- 尚未安装 chezmoi；
- 未启用可作为日常环境使用的 WSL。

当前 WSL 目标为 `/home/yuming` 下的 GNU Bash 5.1。现有 `dot_bashrc` 主要来自 Ubuntu 默认配置，尚未提供接近 Oh My Zsh 的自动建议、语法高亮和模糊选择体验。

## 目标

1. 保持一个 chezmoi 仓库作为 Linux、WSL2 和 Windows Git Bash 的唯一配置源。
2. 让公共 Bash 行为、快捷键、alias、历史策略、补全和 prompt 尽可能一致。
3. 提供接近 Oh My Zsh 的交互体验：灰色 inline suggestion、语法高亮、增强补全菜单、模糊历史与路径选择。
4. 将操作系统差异限制在小型平台适配层和 chezmoi 部署条件中。
5. 缺少可选插件时 Bash 仍应正常启动，非交互命令不得加载交互插件。
6. 在真实 Linux PTY、Git Bash PTY、Windows OpenSSH PTY 和非交互 SSH 命令中分别验证行为。

## 非目标

- 不为 Windows 建立第二个 dotfiles 仓库或第二套配置同步系统。
- 不要求 Linux 与 Windows 共用同一个插件二进制或完全相同的绝对路径。
- 不将 Windows OpenSSH 系统策略自动应用到所有 Windows chezmoi 目标。
- 不在本次工作中重构现有 Zsh、Neovim、SSH、1Password 或其他无关配置。
- 不移除 PowerShell 本身；仅停止将它作为 `laptop-rog` 的默认 SSH 交互 shell。

## 总体架构

chezmoi source 中的 Bash 配置拆分为公共核心与运行时平台适配层：

```text
dot_bashrc
dot_bash_profile
dot_config/bash/
├── core/
│   ├── environment.bash
│   ├── history.bash
│   ├── aliases.bash
│   ├── completion.bash
│   ├── keybindings.bash
│   └── prompt.bash
├── platform/
│   ├── linux.bash
│   └── msys.bash
└── blerc
```

加载顺序：

```text
.bash_profile
  -> .bashrc
     -> 拒绝非交互会话的交互初始化
     -> 公共 core
     -> 根据 OSTYPE/MSYSTEM 加载 platform/linux.bash 或 platform/msys.bash
     -> ble.sh
     -> fzf 的 ble.sh 集成
     -> Oh My Posh
     -> ble-attach
```

`dot_bashrc` 只承担加载和故障隔离，不继续堆积具体功能。公共模块不得假设 `/usr`、`apt`、Windows 盘符或 `.exe` 后缀存在。

## chezmoi 跨平台策略

原生 chezmoi 根据 `.chezmoi.os` 决定部署目标：

- Linux/WSL2：`.chezmoi.os == "linux"`；
- Windows Git Bash：使用 Windows 原生 chezmoi，`.chezmoi.os == "windows"`；
- Git Bash 运行时再通过 `OSTYPE=msys` 与 `MSYSTEM=MINGW64` 识别 MSYS 环境。

新增 `.chezmoiignore.tmpl`，在 Windows 忽略明确不兼容的 Linux 专用目标，例如 systemd user units、Nix 配置及其他经过审计确认仅适用于 Linux 的文件。默认行为必须是保守部署：未经确认兼容的现有配置不得因为引入 Windows target 而自动写入 Windows HOME。

插件安装规则可由 chezmoi 管理，但安装产物不直接提交到 dotfiles 仓库：

- 纯脚本插件优先使用固定版本的 external 或带版本校验的安装脚本；
- 平台二进制使用各平台对应产物；
- 安装脚本必须可重复执行，并在工具已满足版本要求时保持无操作；
- 1Password 仍只管理敏感信息，不用于保存公开插件或普通 Bash 配置。

## 交互组件

### ble.sh

ble.sh 作为 Bash 行编辑层，提供：

- inline 自动建议；
- Bash 语法高亮；
- syntax-aware completion；
- 可用 Tab、Shift-Tab 与方向键选择的补全菜单；
- 与共享历史配合的建议来源。

使用固定版本安装到 `${XDG_DATA_HOME:-$HOME/.local/share}/blesh`。`.bashrc` 先以 `--noattach` 加载，所有 prompt 和插件集成完成后再执行 `ble-attach`，避免初始化顺序破坏 prompt。

### fzf

两端统一使用支持 `fzf --bash` 的版本基线。当前 Windows fzf 0.74 满足要求；当前 WSL fzf 0.29 不满足，需要升级或安装用户级新版。

在启用 ble.sh 时，不直接 `eval "$(fzf --bash)"` 覆盖行编辑器，而使用 ble.sh 官方提供的 `integration/fzf-completion` 与 `integration/fzf-key-bindings`。目标快捷键包括：

- `Ctrl-R`：模糊历史搜索；
- `Ctrl-T`：模糊文件和目录选择；
- `Alt-C`：模糊目录切换；
- `**<Tab>`：fzf 模糊补全。

### bash-completion

公共模块负责“加载可用的 bash-completion”，平台适配层只提供候选路径：

- Linux 优先系统 bash-completion；
- Git Bash 加载 Git for Windows 自带的 Git completion，并加载其他实际存在的 completion 文件；
- 不存在时静默跳过，不输出启动错误。

### zoxide

统一初始化 zoxide 的 Bash 集成。Linux 当前已有 zoxide；Windows 需要安装对应二进制。若命令不可用则跳过初始化，`cd` 仍保持 Bash 原生行为。

### Oh My Posh

两端使用同一个受 chezmoi 管理的主题文件。初始化前检查 `oh-my-posh` 是否可用；Linux 安装用户级二进制，Windows复用现有安装。

首版复用 `laptop-rog` 当前的 `powerlevel10k_modern.omp.json` 作为视觉基线。prompt 初始化必须位于 ble.sh attach 之前，并在缺少 Nerd Font 或 Oh My Posh 时提供简单、可读的 Bash fallback prompt。

## History 与快捷键

历史配置应避免多终端互相覆盖：

- 开启 `histappend`；
- 忽略重复命令和前导空格命令；
- 提高 `HISTSIZE` 与 `HISTFILESIZE`；
- 在每次提示符出现前合并新历史，而不是仅在退出时写入；
- Linux 与 Windows 各自保留本机历史文件，不通过 Git 或 chezmoi 同步历史内容。

编辑模式使用 Emacs 风格。inline suggestion 默认以右方向键或 End 接受完整候选，并保留 ble.sh 的单词级接受能力。具体按键不得复刻 PowerShell 中为 PSReadLine MenuComplete 缺陷编写的 Backspace workaround，除非 Git Bash 实测出现相同问题。

## Alias 与函数

公共 alias 至少包含：

- `gpt=codex`；
- `ccli=claude`；
- `ll`、`la`、`l` 等无平台歧义的列表命令。

仅当目标命令存在时才定义依赖第三方程序的 alias。涉及剪贴板、打开文件、包管理器、Windows 路径或 Linux 系统管理的 alias 必须进入平台适配文件。

alias 只在交互 shell 中加载，不能影响 `bash -c`、SSH 远程命令或脚本执行。

## Windows OpenSSH 切换

`laptop-rog` 的 Bash dotfiles 完成部署并通过直接 Git Bash 测试后，才修改：

```text
HKLM\SOFTWARE\OpenSSH\DefaultShell
HKLM\SOFTWARE\OpenSSH\DefaultShellCommandOption
```

目标值分别为 Git for Windows 的 `bash.exe` 完整路径和 `-c`。修改前导出原注册表值，但不维护额外的 Pwsh 登录入口。切换后必须新建 SSH 连接验证，不能依赖修改前已经存在的会话。

显式启动 PowerShell 仍可通过远程命令完成，例如 `ssh -t laptop-rog pwsh -NoLogo`，但它不是本方案维护的日常入口。

## 故障处理与回退

所有可选插件均采用能力检测：缺少 ble.sh、fzf、zoxide 或 Oh My Posh 时，只禁用对应增强功能，不能阻止 Bash 提示符出现。

实施时先在临时 HOME 或显式测试入口中验证渲染结果，之后才覆盖真实 HOME。远端现有 `.bashrc`、`.bash_profile` 和 OpenSSH 注册表值均须先备份。

若某个插件仅在 Git Bash/MSYS 下不可靠，则在 `platform/msys.bash` 中禁用该插件，继续共享其余 core。只有公共加载结构本身无法可靠运行时，才回退到 Windows 专用 Bash 配置；即使回退，配置仍由同一个 chezmoi 仓库管理，不建立第二套同步系统。

## 验证标准

### 静态验证

- chezmoi 模板在 Linux 与 Windows 数据上下文中均可渲染；
- `.chezmoiignore.tmpl` 不会将 Linux-only 文件部署到 Windows；
- 所有 Bash 文件通过 `bash -n`；
- 非交互 Bash 不加载 prompt、ble.sh 或 alias；
- 不引入明文 secret；
- 不修改或提交既存的 `private_dot_ssh/private_config` 工作区变更。

### Linux/WSL 交互验证

- Bash 启动无错误；
- inline suggestion、语法高亮与补全菜单可见；
- `Ctrl-R`、`Ctrl-T`、`Alt-C` 工作；
- zoxide 与 Oh My Posh 正常初始化；
- 新 shell 可读取其他会话刚写入的历史。

### Windows Git Bash 验证

- 从 Windows Terminal 或直接 `bash.exe` 启动时无错误；
- MSYS 平台适配被正确选中；
- 与 Linux 相同的公共 alias、建议、补全、fzf 和 prompt 行为可用；
- Windows 可执行文件和 `/c/...` 路径仍能正常使用。

### Windows OpenSSH 验证

- `ssh laptop-rog` 进入交互 Git Bash；
- SSH PTY 中 ble.sh、fzf 与 prompt 正常渲染；
- `ssh laptop-rog 'printf ok'` 返回 `ok` 且无 profile 噪声；
- `scp` 或 `sftp` 可正常传输；
- `ssh -t laptop-rog pwsh -NoLogo` 仍可按需显式启动 PowerShell。

## 同步与维护流程

日常修改只在 chezmoi source 中进行：

```text
chezmoi edit / chezmoi cd
  -> chezmoi diff
  -> 本机 apply 与验证
  -> Git commit / push
  -> 其他 Linux 主机和 Windows Git Bash 执行 chezmoi update
```

Windows 不维护手写的游离 `.bashrc`。需要新增平台差异时，优先顺序为：能力检测、运行时小型适配、chezmoi 模板条件、最后才是完整平台分支。
