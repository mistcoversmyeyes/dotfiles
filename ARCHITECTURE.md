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
                                  Linux Server / WSL / Windows HOME
```

本仓库以 chezmoi source 作为 dotfiles 的唯一版本化来源。

目标文件不作为反向 source of truth；变更应回到本仓库的 source-state。

## Source Layout

```text
dot_* / private_dot_*   chezmoi source-state 文件与目录
dot_config/             XDG 配置的 source-state
dot_oh-my-zsh/          Oh My Zsh 自定义配置与 completion
.scratch/               版本化工作规格、工单、可选计划与历史证据
docs/agents/            工单、triage 与领域文档消费规则
docs/                   仓库约束、参考资料与生成报告
.chezmoiignore          平台 target 边界
.chezmoiexternal.toml.tmpl
                        非 Windows 平台的固定外部资源
```

Windows apply 与 Linux Server / WSL 同属可用部署流程，不再将 Windows target 整体清空。平台条件按配置表达；当前 Herdr App 配置仅管理 Windows，shell 外部依赖仍仅用于非 Windows 平台。开放部署能力不表示已有 Linux 配置已经过 Windows 兼容性验收。

`.scratch/` 的隐藏目录由 chezmoi 自动忽略，`docs/agents/` 由 `.chezmoiignore` 显式排除；两者用于仓库协作，不进入 HOME target。工作入口见 [.scratch/index.md](.scratch/index.md)。

## Cross-Cutting Constraints

仓库级强约束见 [FORCE_CONSTRAIN.md](FORCE_CONSTRAIN.md)。

## External Dependency Boundaries

- 1Password CLI (`op`)：在 apply 时提供模板所需敏感字段；缺少 item 或 field 时应失败。
- `.chezmoiexternal.toml.tmpl`：仅非 Windows 平台解析外部资源。
- Git remote：在机器之间同步 chezmoi source，不承载运行时认证状态。

## Config & Startup

`chezmoi init` 获取 source。Neovim 插件由现有 LazyVim bootstrap 在首次启动时安装，不在 `chezmoi apply` 中安装。
