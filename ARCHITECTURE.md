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
scripts/                一次性仓库维护工具，不部署到 HOME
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

## Git URL Aliases

`dot_gitconfig` includes `~/.config/git/url-aliases.gitconfig`, sourced from `dot_config/git/url-aliases.gitconfig`. Fixed `github:`, `cnb:` and `cnb-mirror:` prefixes identify platform and mirror addresses; `work:owner/repo` selects the active work platform. Eligible repositories with an original GitHub origin use local remotes `origin` / `github` / `cnb-mirror`, each with its matching fetch/tracking namespace. Work branches track origin. Repositories without an original GitHub origin are not automatically normalized; unrelated upstream/platform remotes are preserved. Raw platform URLs and credentials are not rewritten.

Move the single `work:` mapping between the CNB mirror and GitHub blocks in the chezmoi source, then selectively apply the alias file. Current mirrors preserve the original owner/repo under `mistcoversmyeys/github.com/`; CNB native projects use the fixed `cnb:` prefix. Global configuration resolves addresses; per-repository push combinations are separate and deferred. No owner-specific or repository-local transition rules are retained.

`scripts/cnb_snapshot_backup.py` is a one-shot migration utility with real-Git tests. `.chezmoiignore` excludes it and its dedicated test from HOME targets; private audit/config backups remain under the Git common directory, outside source-state.
