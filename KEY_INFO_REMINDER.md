# Key Info

## Current Decisions

- Windows Git Bash 已于 2026-07-23 退役；历史方案见 [docs/specs/index.md](docs/specs/index.md) 和 completed plans。
- 当前仓库是 dotfiles 的唯一版本化 source of truth；目标 HOME 不是独立维护副本。

## Apply Preconditions

- 需要 `op` 可用且已登录 1Password；缺少模板字段时应停止。
- apply 前审查 `chezmoi diff`。
- Neovim 插件在首次启动时由现有 LazyVim bootstrap 安装。

## Maintained Generated Assets

- Bash completion 的生成命令和版本记录在 `dot_config/bash/completions/README.md`。
- `dot_config/oh-my-posh/powerlevel10k_modern.omp.json` 是仓库管理的主题文件。
