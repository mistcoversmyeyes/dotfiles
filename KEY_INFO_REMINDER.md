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

## Git URL prefix maintenance

- Maintain mappings in `dot_config/git/url-aliases.gitconfig`; `dot_gitconfig` only includes the target file.
- Global design is limited to alias-driven primary-platform switching: fixed `github:` / `cnb:` / `cnb-mirror:`, mutable `work:`. Dual-push configuration is per repository and deferred.
- Live mirror namespace: `mistcoversmyeys/github.com/<owner>/<repo>`; native CNB projects stay outside it. The 42 approved backup repositories and the final aliases are deployed; no owner-specific or temporary repository-local work rules remain. See the current [spec](docs/specs/2026-10-24-github-cnb-repository-backup-design.md).
- Replace all work-prefix mappings when switching platforms; longest matching prefixes win. Do not map aliases through other aliases.
- Preserve raw platform URLs and project `.gitmodules`; aliases do not create repos or perform background backup.

- CNB batch result and paused repositories: `docs/generated/2026-10-24-github-cnb-batch-result.md`; private evidence/config backups: common Git directory `recovery/cnb-batch-20261024/`. Only reviewed GitHub tracking snapshots were uploaded, no tags or local-ahead branches.

- Namespace migration result: [42 repositories](docs/generated/2026-10-24-cnb-mirror-migration-result.md); private evidence: common Git directory `recovery/cnb-mirror-migration-20261024/`. Root organization protection was temporarily disabled with explicit authorization and verified restored. DragonOS was moved manually by the user; its local GitHub origin and sensitive-history upload pause remain unchanged.

- Three-remote normalization: [45 eligible repositories](docs/generated/2026-10-24-git-remote-standardization.md), 57 worktrees. Remote names are `origin`, `github`, `cnb-mirror`, matching fetch namespaces; skip non-GitHub origins and unready mirrors. Four formerly paused private backups were approved separately; see [review and results](docs/generated/2026-10-24-cnb-private-backup-review.md).

## VS Code 格式配置

- `vscode-system-editing-setup install` 显式安装 CMake/Kconfig 后端，`configure` 定点写入其设置和 CMakeLists.txt 精确关联；独立设备树客户端固定 0.14.2，另用 `configure-devicetree` 配置；旧通用客户端设备树 manifest 被拒绝，历史备份仍可回滚。不会随 apply／打开文件自动安装。
- 配置目标是当前 WSL Remote Machine，其他 Profile 也可读取；cmake／kconfig 使用通用客户端，设备树使用独立客户端及 devicetree 语言 ID（含 C/C++/YAML 触发）；原 dts snippets 需扩充 scope。Nix、Shuck、*.asm 与 *.txt 关联保留，新增已批准的 CMakeLists.txt 精确例外。
- 私有备份在 `~/.local/state/vscode-system-editing/backups/`；回滚使用输出的精确备份目录，不能整份覆盖之后修改的 settings。

## Git Worktree Navigation

- 设计见 [Git worktree cd 规格](.scratch/git-worktree-cd/spec.md)。入口与依赖见[使用说明](dot_config/git-worktree/README.md)；需要 Python 3 与支持 `worktree list --porcelain -z` 的 Git。
- Bash 模块在最终 ble-attach 前加载；Zsh 在 OMZ 和用户配置后加载，使用既有菜单，不重跑 compinit。
- 部署后开启新 shell；普通 Readline 没有独立描述栏，ble.sh / Zsh 分别提供候选说明。
