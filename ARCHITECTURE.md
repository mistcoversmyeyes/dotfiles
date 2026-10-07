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
dot_oh-my-zsh/          Oh My Zsh 自定义配置与 completion
docs/                   设计、约束、执行计划、参考资料与生成报告
.chezmoiignore          平台 target 边界
.chezmoiexternal.toml.tmpl
                        非 Windows 平台的固定外部资源
```

## Cross-Cutting Constraints

仓库级强约束见 [FORCE_CONSTRAIN.md](FORCE_CONSTRAIN.md)。

## External Dependency Boundaries

- 1Password CLI (`op`)：在 apply 时提供模板所需敏感字段；缺少 item 或 field 时应失败。
- `.chezmoiexternal.toml.tmpl`：仅非 Windows 平台解析外部资源。
- Git remote：在机器之间同步 chezmoi source，不承载运行时认证状态。

## Config & Startup

`chezmoi init` 获取 source。Neovim 插件由现有 LazyVim bootstrap 在首次启动时安装，不在 `chezmoi apply` 中安装。

## Configuration Editing Commands

已有 `ssh config`、`zsh config` 与 `zshrc` 入口通过 `chezmoi edit` 编辑源配置。
拟统一为本仓库管理的 Zsh function `config <tool>`，以独立 Zsh 数据登记文件或纯配置目录；
登记数据部署到 `~/.config/config-edit/registry.zsh`，在 Zsh 初始化时读取并缓存；
`config reload` 显式刷新，`config registry` 通过 chezmoi 编辑登记源文件。
一个候选直接编辑，多个候选通过 fzf 多选，参数与 Zsh 补全复用 chezmoi 原生能力。
命令契约、初始覆盖范围、初始化缓存与重载规则见
[受管理配置的统一编辑入口](docs/specs/2026-10-07-managed-config-command-design.md)。
该规格已获设计确认；实施计划与实际入口实现仍需分别完成。
