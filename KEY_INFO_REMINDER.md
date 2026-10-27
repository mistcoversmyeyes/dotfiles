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

## Git URL prefix maintenance

- Maintain mappings in `dot_config/git/url-aliases.gitconfig`; `dot_gitconfig` only includes the target file.
- Global design is limited to alias-driven primary-platform switching: fixed `github:` / `cnb:` / `cnb-mirror:`, mutable `work:`. Dual-push configuration is per repository and deferred.
- Live mirror namespace: `mistcoversmyeys/github.com/<owner>/<repo>`; native CNB projects stay outside it. The 42 approved backup repositories and the final aliases are deployed; no owner-specific or temporary repository-local work rules remain. See the current [spec](docs/specs/2026-10-24-github-cnb-repository-backup-design.md).
- Replace all work-prefix mappings when switching platforms; longest matching prefixes win. Do not map aliases through other aliases.
- Preserve raw platform URLs and project `.gitmodules`; aliases do not create repos or perform background backup.

- CNB batch result and paused repositories: `docs/generated/2026-10-24-github-cnb-batch-result.md`; private evidence/config backups: common Git directory `recovery/cnb-batch-20261024/`. Only reviewed GitHub tracking snapshots were uploaded, no tags or local-ahead branches.

- Namespace migration result: [42 repositories](docs/generated/2026-10-24-cnb-mirror-migration-result.md); private evidence: common Git directory `recovery/cnb-mirror-migration-20261024/`. Root organization protection was temporarily disabled with explicit authorization and verified restored. DragonOS was moved manually by the user; its local GitHub origin and sensitive-history upload pause remain unchanged.

- Three-remote normalization: [45 eligible repositories](docs/generated/2026-10-24-git-remote-standardization.md), 57 worktrees. Remote names are `origin`, `github`, `cnb-mirror`, matching fetch namespaces; skip non-GitHub origins and unready mirrors. Four formerly paused private backups were approved separately; see [review and results](docs/generated/2026-10-24-cnb-private-backup-review.md).
