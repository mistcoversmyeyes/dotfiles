# Key Info

## Current Decisions

- Windows Git Bash 已于 2026-07-23 退役；历史方案与当前规格见 [工作索引](.scratch/index.md)，执行记录保留在各主题的 `history/`。
- 当前仓库是 dotfiles 的唯一版本化 source of truth；目标 HOME 不是独立维护副本。

## Work Tracking

- 规格、工单和证据使用 [.scratch/](.scratch/index.md)，操作约定见 [issue tracker](docs/agents/issue-tracker.md)。
- 旧分支在进入 main 前先独立提交文档迁移，顺序见 [分支约定](docs/constraints/BRANCHING.md)。

## Apply Preconditions

- 需要 `op` 可用且已登录 1Password；缺少模板字段时应停止。
- apply 前审查 `chezmoi diff`。
- Neovim 插件在首次启动时由现有 LazyVim bootstrap 安装。

## Maintained Generated Assets

- Bash completion 的生成命令和版本记录在 `dot_config/bash/completions/README.md`。
- `dot_config/oh-my-posh/powerlevel10k_modern.omp.json` 是仓库管理的主题文件。

## Git Worktree Navigation

- 设计见 [Git worktree cd 规格](.scratch/git-worktree-cd/spec.md)。入口与依赖见[使用说明](dot_config/git-worktree/README.md)；需要 Python 3 与支持 `worktree list --porcelain -z` 的 Git。
- Bash 模块在最终 ble-attach 前加载；Zsh 在 OMZ 和用户配置后加载，使用既有菜单，不重跑 compinit。
- 部署后开启新 shell；普通 Readline 没有独立描述栏，ble.sh / Zsh 分别提供候选说明。
