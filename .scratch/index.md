# 工作索引

本地工作跟踪规则见 [issue tracker](../docs/agents/issue-tracker.md)。规格状态与工单状态分别记录，历史验收保留原时间及边界。

## 跨机器交接

- [在另一台 Windows 上恢复 Ubuntu WSL 工作环境](wsl-workspace-recovery/handoff.md)（实机恢复经验与跨会话交接：[2026-12-17 laptop-mechrevo-wsl 实录](wsl-workspace-recovery/history/2026-12-17-laptop-mechrevo-wsl-recovery.md)）

## 待评估

- [OD-04：按终端环境选择 gg 的提交图查看方式](herdr-gitgraph-on-demand/issues/04-gg-terminal-routing.md)

## 规格

| 主题 | Spec status | 规格 | 历史记录 |
|---|---|---|---|
| Herdr App 工作流 | Working | [spec](herdr-app/spec.md) | [决策地图](herdr-app/map.md)、[WBS](herdr-app/plan.md)、[WSL 接入记录](herdr-app/history/2026-12-17-wsl-machine.md)、[接入迁移记录](herdr-app/history/2026-11-08-main-migration.md)、[Matt 格式迁移](herdr-app/history/2026-11-09-matt-format-migration.md)、[旧 Windows 管理记录](herdr-app/history/2026-11-07-herdr-theme-windows-management.md) |
| Herdr 快捷键与 layout 切换 | Working | [spec](herdr-app-keybindings/spec.md) | 本轮保持现状；原改键取消，布局直达暂缓 |
| Herdr 社区 GitGraph 适配 | Deprecated | [spec](herdr-app-gitgraph/spec.md) | 保留社区 mod 适配记录，见 H-02 工单 |
| Herdr GitGraph 工作区固定浮窗 | Deprecated | [spec](herdr-gitgraph-on-demand/spec.md) | 保留首次交付记录，后续行为见浏览视图规格 |
| Herdr GitGraph Shell 替换与恢复 | Deprecated | [spec](herdr-gitgraph-on-demand/shell-replacement-spec.md) | 保留原设计与验证记录 |
| Herdr GitGraph 浏览视图 | Current | [spec](herdr-gitgraph-tab/spec.md) | `gg` 固定浮窗，`gg --tab` 独立标签页 |
| Matt skills 文档迁移 | Current | [spec](matt-skills-setup/spec.md) | [迁移映射](matt-skills-setup/migration.md)、[执行清单](matt-skills-setup/plan.md) |
| Herdr WezTerm CLI launcher | Current | [spec](herdr-wezterm-cli-launcher/spec.md) | [历史执行记录](herdr-wezterm-cli-launcher/history/2026-08-17-herdr-wezterm-cli-launcher.md) |
| Windows apply | Current | [spec](windows-apply/spec.md) | 已开放部署能力；GitGraph 按目标逐项部署 |
| Windows Git Bash 部署目标退役 | Partially superseded | [spec](retire-windows-git-bash-target/spec.md) | 退役前记录见下两项 |
| 跨平台 Bash dotfiles | Deprecated | [spec](cross-platform-bash-dotfiles/spec.md) | [已废弃执行记录](cross-platform-bash-dotfiles/history/2026-07-21-cross-platform-bash-dotfiles.md) |
| Git Bash 性能分支 | Deprecated | [spec](git-bash-performance-profile/spec.md) | 规格内保留原测量记录 |
| Git worktree cd | Current | [spec](git-worktree-cd/spec.md) | [历史执行记录](git-worktree-cd/history/2026-11-20-git-worktree-cd.md)、[验收记录](../docs/generated/git-worktree-cd-verification.md)、[迁移映射](git-worktree-cd/migration.md) |
| Git URL 别名驱动的主仓切换 | Current | [spec](git-url-aliases-cnb-backup/spec.md) | [首次备份计划](git-url-aliases-cnb-backup/history/2026-10-24-git-url-aliases-cnb-backup.md)、[镜像层级迁移计划](git-url-aliases-cnb-backup/history/2026-10-24-cnb-github-mirror-namespace.md)、[剩余 remote 续行记录](git-url-aliases-cnb-backup/history/2026-10-25-remaining-remote-standardization.md)、[迁移映射](dev-tools-optimize/migration.md) |
| 三个 LFS 仓库的 CNB 单端备份 | Current | [spec](cnb-lfs-snapshot-backup/spec.md) | [历史执行记录](cnb-lfs-snapshot-backup/history/2026-10-25-cnb-lfs-snapshot-backup.md)、[备份结果](../docs/generated/2026-10-25-cnb-lfs-backup-result.md)、[迁移映射](dev-tools-optimize/migration.md) |
| VS Code 系统开发格式语言服务接入 | Current | [spec](vscode-system-formats/spec.md) | [历史执行记录](vscode-system-formats/history/2026-10-17-vscode-system-formats.md)、[三类验收报告](../docs/generated/vscode-three-formats-acceptance.md)、[设备树验收结果](../docs/generated/vscode-devicetree-client-acceptance.md)、[迁移映射](dev-tools-optimize/migration.md) |
| 受管理配置的统一编辑入口 | Current | [spec](managed-config-command/spec.md) | [历史执行记录](managed-config-command/history/2026-10-09-managed-config-edit.md)、[手工验收清单](managed-config-command/history/2026-10-09-managed-config-acceptance.md)、[迁移映射](dev-tools-optimize/migration.md) |
| 系统开发工具体验优化（dev 增量迁移） | — | 见下方工单 | [历史 Backlog 快照](dev-tools-optimize/history/2026-10-09-dev-tools-backlog.md)、[迁移映射](dev-tools-optimize/migration.md) |

## 工单

| 原编号 | 工单 |
|---|---|
| H-01 | [01：快捷键与 layout 切换](herdr-app-keybindings/issues/01-keybindings.md) |
| H-02 | [01：社区 GitGraph 适配](herdr-app-gitgraph/issues/01-gitgraph.md) |
| OD-01 | [01：启动与正常返回闭环](herdr-gitgraph-on-demand/issues/01-launch-and-resume.md) |
| OD-02 | [02：关闭保护与失败恢复](herdr-gitgraph-on-demand/issues/02-safe-close-and-recovery.md) |
| OD-03 | [03：日常双栏兼容与正式交付](herdr-gitgraph-on-demand/issues/03-daily-delivery-and-maintenance.md) |
| TD-2026-08-20-01 | [01：direct Tab 编码](herdr-wezterm-cli-launcher/issues/01-direct-tab-key-encoding.md) |
| TD-2026-08-21-01 | [02：无窗口 GUI 恢复](herdr-wezterm-cli-launcher/issues/02-windowless-gui-recovery.md) |
| TD-2026-08-21-02 | [03：controller 锁预算](herdr-wezterm-cli-launcher/issues/03-controller-lock-budget.md) |
| PD-2026-08-20-01 | [04：OSC palette replies](herdr-wezterm-cli-launcher/issues/04-osc-palette-replies.md) |
| DEV-01 | [01：VS Code 系统开发常用文件格式编辑体验优化](dev-tools-optimize/issues/01-vscode-system-formats.md) |
| DEV-02 | [02：Neovim 系统开发常用文件格式编辑体验优化](dev-tools-optimize/issues/02-nvim-system-formats.md) |
| DEV-03 | [03：Agent runtime 配置与使用体验优化](dev-tools-optimize/issues/03-agent-runtime-config.md) |
| DEV-04 | [04：Git CLI 配置与交互体验优化](dev-tools-optimize/issues/04-git-cli-interaction.md) |
| DEV-05 | [05：Codex Memory 调优与记忆维护](dev-tools-optimize/issues/05-codex-memory-tuning.md) |
| DEV-06 | [06：Git 主仓别名切换与 CNB 备份](dev-tools-optimize/issues/06-git-aliases-cnb-backup.md) |
| DEV-07 | [07：新 CLI 的 Zsh 补全一键接入](dev-tools-optimize/issues/07-zsh-completion-onboarding.md) |
| DEV-08 | [08：跨机器命令行开发环境自动恢复](dev-tools-optimize/issues/08-cross-machine-dev-env-recovery.md) |
| DEV-09 | [09：VS Code 配置同步的账号独立替代方案](dev-tools-optimize/issues/09-vscode-accountless-settings-sync.md) |
| None（已解决项） | [10：Bash／Zsh／POSIX sh 编辑体验](dev-tools-optimize/issues/10-shell-editing-experience.md) |
| None（已解决项） | [11：VS Code 插件启动优化](dev-tools-optimize/issues/11-vscode-extension-startup-optimization.md) |
| None（已解决项） | [12：统一 `config <tool>` 配置编辑入口](dev-tools-optimize/issues/12-managed-config-command-entry.md) |

当前状态以各工单的 Status 为准。
