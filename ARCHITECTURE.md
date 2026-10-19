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

## VS Code 系统开发格式

`dot_config/vscode-system-editing/` 保存固定后端声明、定点设置合并及项目示例；`dot_local/bin/executable_vscode-system-editing-setup` 是 WSL 显式入口。chezmoi 只部署这些文件，不在 apply／编辑器开窗时安装依赖或启动后端。install 安装公开固定包，configure 定点合并 WSL Remote Machine 设置，rollback 只恢复受管键。私有备份与运行状态留在本机，不进入 source。当前交付 Nix/CMake/Kconfig；设备树使用官方独立客户端，configure-devicetree 定点迁移语言关联/编辑选项，接受 C/C++/YAML 连带触发；设计见 [格式接入规格](docs/specs/2026-10-17-vscode-system-formats-design.md)。
