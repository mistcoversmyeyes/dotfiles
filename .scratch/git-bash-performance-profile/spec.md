# Git Bash 低延迟性能分支设计

Spec status: Deprecated

Source: `docs/specs/2026-07-22-git-bash-performance-profile-design.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

> **已废弃（2026-07-23）：** Windows Git Bash 已从部署目标中移除。当前决策见 [Windows Git Bash 部署目标退役设计](../retire-windows-git-bash-target/spec.md)。

## 背景

本仓库继续使用一份 chezmoi source 和一份共享 `.bashrc` 管理 Linux/WSL Bash 与 Windows Git Bash。现有公共功能已经能够跨平台工作，但同一套 ble.sh 与 Oh My Posh 运行参数在 Git Bash 中产生明显延迟。

远端实测表明：

- Oh My Posh 完整 prompt 渲染 10 次耗时约 1.973 秒，平均约 197 毫秒；
- Windows 上单次 Git 探测进程约 48 毫秒；
- History 仅 179 条、约 4.8 KiB，不是主要瓶颈；
- Git Bash 通过 MSYS 在 NTFS 上执行逐键 filename highlighting，其成本显著高于 WSL/Linux。

因此，跨平台统一的边界调整为：统一配置来源和核心交互能力，但不强求性能敏感的 prompt 渲染与逐键高亮参数完全一致。

## 目标

1. 继续只维护一个 chezmoi 仓库和一份共享 `.bashrc`。
2. Linux/WSL 保持当前完整 ble.sh 与 Oh My Posh 体验。
3. Windows Git Bash 使用纯 Bash、零 prompt 子进程的单行彩色 prompt。
4. 降低 Git Bash 的逐字符输入延迟，同时保留 History suggestion 和主要语法高亮。
5. 保留公共 alias、completion、fzf、History 策略和快捷键。

## 非目标

- 不为 Windows 维护第二份独立 `.bashrc`。
- 不在 Git Bash 中复刻完整 P10k/OMP segment。
- 不在 prompt 中显示 Git、Python、Conda、时间或其他需要外部进程的数据。
- 不新增自动化测试脚本。
- 不改变 PowerShell 配置。

## 配置结构

共享 `.bashrc` 保持单文件结构，通过 `OSTYPE` 设置一个小型性能分支：

```text
共享初始化
├── history、alias、completion、fzf
├── ble.sh 与 History-only suggestion
├── Linux/WSL
│   ├── filename highlighting
│   └── Oh My Posh 完整主题
└── Windows Git Bash（OSTYPE=msys）
    ├── 禁用 filename highlighting
    └── 纯 Bash 单行 prompt
```

平台分支只控制性能敏感项，不复制公共初始化逻辑。

## Git Bash prompt

Git Bash 使用单行彩色 prompt：

```text
admin@LAPTOP-8RG9CBMA ~/path ❯
```

prompt 仅使用 Bash 自带的 `PS1` 转义和 ANSI/Nerd Font 字符：

- 用户名与主机名；
- 当前路径；
- `❯` 输入符号；
- 静态配色。

prompt 不执行命令替换，不启动 Git、Oh My Posh 或其他子进程。现有 `PROMPT_COMMAND` 只继续负责 History 同步。

## ble.sh 策略

两端共同保留：

- syntax highlighting；
- History-only inline suggestion；
- 灰色 `auto_complete` face；
- `Alt+L` 接受完整 suggestion；
- Tab completion menu；
- fzf integration。

Git Bash 单独设置：

```bash
bleopt highlight_filename=
```

Linux/WSL 继续设置：

```bash
bleopt highlight_filename=1
```

关闭 Git Bash filename highlighting 后，ble.sh 不再执行 command type 分类。Git Bash 将 command token 统一使用绿色 fallback，因此合法命令、alias 与 builtin 不会显示为红色，但不存在的命令也可能显示为绿色。语法错误、字符串与 History suggestion 仍保留现有颜色。

## Oh My Posh 边界

Oh My Posh 主题文件继续由 chezmoi 管理并供 Linux/WSL 使用。Git Bash 不执行 `oh-my-posh init bash`，从根源上移除每次 prompt 渲染时的 Windows executable 和 Git 探测开销。

不派生第二份 OMP theme，也不删除现有共享主题。

## 验证方式

本项目不新增自动化测试，使用轻量静态检查和真实目标机交互验证。

### 静态检查

- `bash -n dot_bashrc`；
- chezmoi source 与本机目标文件一致；
- Git worktree 无意外修改。

### WSL

- Oh My Posh 仍加载完整主题；
- filename highlighting 保持开启；
- History suggestion 与 `Alt+L` 正常。

### laptop-rog Git Bash

- `oh-my-posh` 不进入 Bash prompt 初始化链路；
- prompt 显示彩色 `用户@主机 路径 ❯`；
- `highlight_filename` 为空；
- suggestion source 仍只有 `history`；
- 灰色 suggestion 和 `Alt+L` 正常；
- 连续输入长字符串无明显粘滞；
- 连续按 Enter 不再出现当前约 200 毫秒的 OMP 渲染延迟；
- alias、completion、fzf 与非交互 SSH 无回归。

## 部署与回退

先修改并验证本机 live `.bashrc`，确认 WSL 无回归后 re-add 到 chezmoi，再提交、推送并部署到 `laptop-rog`。

远端 apply 前保留现有 `.bashrc` 备份。若 Git Bash 体验退化，只需恢复 `.bashrc` 或回退对应提交；`.bash_profile`、OpenSSH 默认 shell 和其他 Windows 配置不在本次修改范围内。
