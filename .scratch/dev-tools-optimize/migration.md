# integrate/systemetic-dev-tools-optimize 文档增量迁移映射

日期：2026-11-27

迁移前基线：`integrate/systemetic-dev-tools-optimize` 的 `855807628f913bab32be3e66e48cce973d4aa8fc`（同步 `main` `e688a58` 后、保留旧目录原位的基线；合并前 `integrate/systemetic-dev-tools-optimize` 提交为 `060b284`）。

本文件按 [分支约定](../../docs/constraints/BRANCHING.md) 记录 `integrate/systemetic-dev-tools-optimize` 接入 `main` 前的独立文档迁移映射。历史命令和旧证据保留原路径；当前导航统一指向 `.scratch/`。迁移前正文可用 `git show 855807628f913bab32be3e66e48cce973d4aa8fc:<旧路径>` 获取。

## 规格与执行计划

| 旧路径 | 新位置 | 所属主题 |
|---|---|---|
| `docs/specs/2026-10-24-github-cnb-repository-backup-design.md` | [.scratch/git-url-aliases-cnb-backup/spec.md](../git-url-aliases-cnb-backup/spec.md) | DEV-06：Git URL 别名驱动的主仓切换 |
| `docs/specs/2026-10-25-cnb-lfs-snapshot-backup-design.md` | [.scratch/cnb-lfs-snapshot-backup/spec.md](../cnb-lfs-snapshot-backup/spec.md) | DEV-06：三个 LFS 仓库的 CNB 单端备份 |
| `docs/specs/2026-10-17-vscode-system-formats-design.md` | [.scratch/vscode-system-formats/spec.md](../vscode-system-formats/spec.md) | DEV-01：VS Code 系统开发格式语言服务接入 |
| `docs/specs/2026-10-07-managed-config-command-design.md` | [.scratch/managed-config-command/spec.md](../managed-config-command/spec.md) | 受管理配置的统一编辑入口 |
| `docs/exec-plans/completed/2026-10-24-git-url-aliases-cnb-backup.md` | [.scratch/git-url-aliases-cnb-backup/history/2026-10-24-git-url-aliases-cnb-backup.md](../git-url-aliases-cnb-backup/history/2026-10-24-git-url-aliases-cnb-backup.md) | Git URL 别名与首次 CNB 批量备份计划 |
| `docs/exec-plans/completed/2026-10-24-cnb-github-mirror-namespace.md` | [.scratch/git-url-aliases-cnb-backup/history/2026-10-24-cnb-github-mirror-namespace.md](../git-url-aliases-cnb-backup/history/2026-10-24-cnb-github-mirror-namespace.md) | CNB GitHub 镜像层级迁移计划 |
| `docs/exec-plans/completed/2026-10-25-remaining-remote-standardization.md` | [.scratch/git-url-aliases-cnb-backup/history/2026-10-25-remaining-remote-standardization.md](../git-url-aliases-cnb-backup/history/2026-10-25-remaining-remote-standardization.md) | 剩余 remote 统一续行记录 |
| `docs/exec-plans/completed/2026-10-25-cnb-lfs-snapshot-backup.md` | [.scratch/cnb-lfs-snapshot-backup/history/2026-10-25-cnb-lfs-snapshot-backup.md](../cnb-lfs-snapshot-backup/history/2026-10-25-cnb-lfs-snapshot-backup.md) | CNB LFS 快照备份计划 |
| `docs/exec-plans/completed/2026-10-17-vscode-system-formats.md` | [.scratch/vscode-system-formats/history/2026-10-17-vscode-system-formats.md](../vscode-system-formats/history/2026-10-17-vscode-system-formats.md) | VS Code 系统开发格式实施计划 |
| `docs/exec-plans/active/2026-10-09-managed-config-edit.md` | [.scratch/managed-config-command/history/2026-10-09-managed-config-edit.md](../managed-config-command/history/2026-10-09-managed-config-edit.md) | 统一配置编辑入口实施计划 |
| `docs/exec-plans/active/2026-10-09-managed-config-acceptance.md` | [.scratch/managed-config-command/history/2026-10-09-managed-config-acceptance.md](../managed-config-command/history/2026-10-09-managed-config-acceptance.md) | config 命令手工验收清单 |
| `docs/exec-plans/dev-tools-backlog.md` | [历史总表快照](history/2026-10-09-dev-tools-backlog.md) 及下表拆分工单 | 系统开发工具体验优化 Backlog |
| `docs/specs/index.md` 中本分支新增的 4 项规格索引 | [工作索引](../index.md) | 规格总索引 |

## 待办与已解决工单

| 旧文件 | 原编号 | 新位置 | 迁入状态 |
|---|---|---|---|
| `docs/exec-plans/dev-tools-backlog.md` | DEV-01 | [01：VS Code 系统开发常用文件格式编辑体验优化](issues/01-vscode-system-formats.md) | needs-triage |
| `docs/exec-plans/dev-tools-backlog.md` | DEV-02 | [02：Neovim 系统开发常用文件格式编辑体验优化](issues/02-nvim-system-formats.md) | needs-triage |
| `docs/exec-plans/dev-tools-backlog.md` | DEV-03 | [03：Agent runtime 配置与使用体验优化](issues/03-agent-runtime-config.md) | needs-triage |
| `docs/exec-plans/dev-tools-backlog.md` | DEV-04 | [04：Git CLI 配置与交互体验优化](issues/04-git-cli-interaction.md) | needs-triage |
| `docs/exec-plans/dev-tools-backlog.md` | DEV-05 | [05：Codex Memory 调优与记忆维护](issues/05-codex-memory-tuning.md) | needs-triage |
| `docs/exec-plans/dev-tools-backlog.md` | DEV-06 | [06：Git 主仓别名切换与 CNB 备份](issues/06-git-aliases-cnb-backup.md) | needs-triage |
| `docs/exec-plans/dev-tools-backlog.md` | DEV-07 | [07：新 CLI 的 Zsh 补全一键接入](issues/07-zsh-completion-onboarding.md) | needs-triage |
| `docs/exec-plans/dev-tools-backlog.md` | DEV-08 | [08：跨机器命令行开发环境自动恢复](issues/08-cross-machine-dev-env-recovery.md) | needs-triage |
| `docs/exec-plans/dev-tools-backlog.md` | DEV-09 | [09：VS Code 配置同步的账号独立替代方案](issues/09-vscode-accountless-settings-sync.md) | needs-triage |
| `docs/exec-plans/dev-tools-backlog.md` | None（已解决项） | [10：Bash／Zsh／POSIX sh 编辑体验](issues/10-shell-editing-experience.md) | resolved |
| `docs/exec-plans/dev-tools-backlog.md` | None（已解决项） | [11：VS Code 插件启动优化](issues/11-vscode-extension-startup-optimization.md) | resolved |
| `docs/exec-plans/dev-tools-backlog.md` | None（已解决项） | [12：统一 `config <tool>` 配置编辑入口](issues/12-managed-config-command-entry.md) | resolved |

## 保全与移除

- 4 份规格、7 份执行/验收记录和 `dev-tools-backlog.md` 正文完整保留；导航链接统一更新为 `.scratch/`、`docs/generated/` 和 `docs/references/` 现行路径。
- 9 条待推进待办（`DEV-01`–`DEV-09`）按 [issue tracker](../../docs/agents/issue-tracker.md) 拆为一票一文件并默认迁入 `needs-triage`；3 条已解决主题保留原关闭结论并标为 `resolved`。
- `docs/references/` 与 `docs/generated/` 保留原位，仅修正其中指向旧 `docs/specs/`、`docs/exec-plans/` 的失效相对链接。
- 历史提交保留原结构；迁移完成后移除残余 `docs/specs/` 与 `docs/exec-plans/` 目录。
- 未包含尚未合入 `integrate/systemetic-dev-tools-optimize` 的 `feat/nvim-editing-experience` 分支文档；该分支后续在接入前按同一规则单独迁移。
