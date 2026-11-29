# 首次文档迁移映射

日期：2026-11-08

基线：`main` / `chore/mattskillsetup` 的 `0c34a1074464c44bb9951607456a83afa5078a19`。

本文件记录路径沿革。历史命令保留旧路径作为证据；当前导航使用新位置。迁移前正文可用 `git show <基线>:<旧路径>` 获取。

## 文件

| 旧路径 | 新位置 |
|---|---|
| `docs/specs/2026-07-20-cross-platform-bash-dotfiles-design.md` | [.scratch/cross-platform-bash-dotfiles/spec.md](../cross-platform-bash-dotfiles/spec.md) |
| `docs/specs/2026-07-22-git-bash-performance-profile-design.md` | [.scratch/git-bash-performance-profile/spec.md](../git-bash-performance-profile/spec.md) |
| `docs/specs/2026-07-23-retire-windows-git-bash-target-design.md` | [.scratch/retire-windows-git-bash-target/spec.md](../retire-windows-git-bash-target/spec.md) |
| `docs/specs/2026-08-17-herdr-wezterm-cli-launcher-design.md` | [.scratch/herdr-wezterm-cli-launcher/spec.md](../herdr-wezterm-cli-launcher/spec.md) |
| `docs/exec-plans/completed/2026-07-21-cross-platform-bash-dotfiles.md` | [.scratch/cross-platform-bash-dotfiles/history/2026-07-21-cross-platform-bash-dotfiles.md](../cross-platform-bash-dotfiles/history/2026-07-21-cross-platform-bash-dotfiles.md) |
| `docs/exec-plans/completed/2026-08-17-herdr-wezterm-cli-launcher.md` | [.scratch/herdr-wezterm-cli-launcher/history/2026-08-17-herdr-wezterm-cli-launcher.md](../herdr-wezterm-cli-launcher/history/2026-08-17-herdr-wezterm-cli-launcher.md) |
| `docs/specs/index.md` | [.scratch/index.md](../index.md) |

## 债务条目

| 旧文件 | 原编号 | 新位置 | 迁入状态 |
|---|---|---|---|
| `docs/exec-plans/tech-debt-tracker.md` | TD-2026-08-20-01 | [.scratch/herdr-wezterm-cli-launcher/issues/01-direct-tab-key-encoding.md](../herdr-wezterm-cli-launcher/issues/01-direct-tab-key-encoding.md) | needs-triage |
| `docs/exec-plans/tech-debt-tracker.md` | TD-2026-08-21-01 | [.scratch/herdr-wezterm-cli-launcher/issues/02-windowless-gui-recovery.md](../herdr-wezterm-cli-launcher/issues/02-windowless-gui-recovery.md) | needs-triage |
| `docs/exec-plans/tech-debt-tracker.md` | TD-2026-08-21-02 | [.scratch/herdr-wezterm-cli-launcher/issues/03-controller-lock-budget.md](../herdr-wezterm-cli-launcher/issues/03-controller-lock-budget.md) | needs-triage |
| `docs/exec-plans/product-debt-tracker.md` | PD-2026-08-20-01 | [.scratch/herdr-wezterm-cli-launcher/issues/04-osc-palette-replies.md](../herdr-wezterm-cli-launcher/issues/04-osc-palette-replies.md) | resolved |

## 保全与移除

- 规格正文、历史计划、风险、关闭条件、原始编号和已解决结论均保留；导航链接随位置更新。
- 历史记录中的旧技能要求仅表示当时工作流，不自动成为当前指令。
- 原规格索引已由工作索引替代，旧 tracker 拆为一票一文件；空的 `docs/exec-plans/active/.gitkeep` 随旧目录移除。
- 早期 `.grill/` 记录保持原位；`docs/generated/` 保留并标注历史快照。
- 未重写迁移前历史，未根据历史环境自动提升待办就绪状态。
- 后续旧分支中的新内容应按主题归入现有路径；记录增量来源、条目编号与新位置，按[分支约定](../../docs/constraints/BRANCHING.md)独立提交。
