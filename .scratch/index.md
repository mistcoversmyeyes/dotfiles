# 工作索引

本地工作跟踪规则见 [issue tracker](../docs/agents/issue-tracker.md)。规格状态与工单状态分别记录，历史验收保留原时间及边界。

## 待评估

- [OD-04：按终端环境选择 gg 的提交图查看方式](herdr-gitgraph-on-demand/issues/04-gg-terminal-routing.md)

## 规格

| 主题 | Spec status | 规格 | 历史记录 |
|---|---|---|---|
| Herdr App 工作流 | Working | [spec](herdr-app/spec.md) | [决策地图](herdr-app/map.md)、[WBS](herdr-app/plan.md)、[接入迁移记录](herdr-app/history/2026-11-08-main-migration.md)、[Matt 格式迁移](herdr-app/history/2026-11-09-matt-format-migration.md)、[旧 Windows 管理记录](herdr-app/history/2026-11-07-herdr-theme-windows-management.md) |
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

当前状态以各工单的 Status 为准。
