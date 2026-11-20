# Architecture Map

## System Overview

```text
Git repository (chezmoi source)
├── non-sensitive source files ───────────────┐
├── 1Password-backed templates ── op ─────────┤
└── external declarations ────────────────────┤
                                              ▼
                                       chezmoi apply
                                              │
                                              ▼
                                  Linux Server / WSL HOME
```

本仓库以 chezmoi source 作为 dotfiles 的唯一版本化来源。

目标文件不作为反向 source of truth；变更应回到本仓库的 source-state。

## Source Layout

```text
dot_* / private_dot_*   chezmoi source-state 文件与目录
dot_config/             XDG 配置的 source-state
  git-worktree/         Bash/Zsh 导航分派、Python 根目录解析与补全适配
dot_oh-my-zsh/          Oh My Zsh 自定义配置与 completion
.scratch/               版本化工作规格、工单、可选计划与历史证据
docs/agents/            工单、triage 与领域文档消费规则
docs/                   仓库约束、参考资料与生成报告
.chezmoiignore          平台 target 边界
.chezmoiexternal.toml.tmpl
                        非 Windows 平台的固定外部资源
```

`.scratch/` 的隐藏目录由 chezmoi 自动忽略，`docs/agents/` 由 `.chezmoiignore` 显式排除；两者用于仓库协作，不进入 HOME target。工作入口见 [.scratch/index.md](.scratch/index.md)。

## Cross-Cutting Constraints

仓库级强约束见 [FORCE_CONSTRAIN.md](FORCE_CONSTRAIN.md)。

## External Dependency Boundaries

- 1Password CLI (`op`)：在 apply 时提供模板所需敏感字段；缺少 item 或 field 时应失败。
- `.chezmoiexternal.toml.tmpl`：仅非 Windows 平台解析外部资源。
- Git remote：在机器之间同步 chezmoi source，不承载运行时认证状态。
- `git worktree cd`：交互式 shell function 在当前 shell 执行 builtin cd；Python 3 标准库读取 Git 的 NUL 机器格式，仅接受注册的根目录。普通 Git 原样转交，不启动 Python。
- worktree 补全：Zsh 复用已有 OMZ completion 菜单；Bash 复用原生 Git completion，有 ble.sh 时显示独立描述，普通 Readline 退化为路径候选。

## Config & Startup

`chezmoi init` 获取 source。Neovim 插件由现有 LazyVim bootstrap 在首次启动时安装，不在 `chezmoi apply` 中安装。
