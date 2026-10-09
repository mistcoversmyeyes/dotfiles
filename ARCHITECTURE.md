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

`config <tool>` 是本仓库管理的 Zsh function，使用独立登记表定位受管理文件并调用 `chezmoi edit` 编辑源状态。
登记表位于 `~/.config/config-edit/registry.zsh`；Zsh 初始化时读取，普通工具查询使用内存快照，
`config reload` 或重新 source `.zshrc` 刷新，失败保留旧快照。
单候选直接编辑，多候选通过 fzf 多选；原生参数按数组完整转交，参数补全调用 `chezmoi __complete edit`。
原有 SSH/Zsh 程序保持原样，`zshrc` 也编辑 chezmoi 源文件。运行时不查询秘密，不维护 chezmoi 选项清单。

加载链为 `.zshrc → config.zsh → config_edit.zsh → registry.zsh`；补全通过已有 `$ZSH_CUSTOM/completions` 加载。
首次初始化只读取登记，不启动外部进程、枚举目录或编辑器；目录按对应工具实际编辑时枚举。
命令契约、18 个入口的覆盖范围、验证与部署边界见
[受管理配置的统一编辑入口](docs/specs/2026-10-07-managed-config-command-design.md)。
