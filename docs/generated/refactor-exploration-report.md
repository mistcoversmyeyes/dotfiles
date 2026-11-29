# 文档整理探索报告

> **历史快照：** 下文记录先前文档整理时的现场，所列缺口和路径不代表当前状态。当前入口见 [工作索引](../../.scratch/index.md)，路径沿革见 [迁移映射](../../.scratch/matt-skills-setup/migration.md)。

## 已有文档与地图情况

- 重构前只有 4 行 `AGENTS.md`，包含仓库约束但没有文档索引。
- `docs/superpowers/` 下有三份 specs 和一份已废弃 implementation plan，均未被地图索引。
- `.grill/chezmoi-onepassword-dotfiles-first-round.md` 包含早期决策；用户决定保留原位，不迁移。

## 需要补齐的文档

重构前缺少 ARCHITECTURE.md、FORCE_CONSTRAIN.md、KEY_INFO_REMINDER.md，以及 constraints、specs、exec-plans、references、generated 的标准闭包。

## 职责重复或多余的文档

- `docs/superpowers/specs/` 与标准 `docs/specs/` 路径职责重复。
- `docs/superpowers/plans/` 与标准 `docs/exec-plans/` 路径职责重复。
- 历史 Git Bash 文档已经标注废弃，但保留设计演进与验证记录，不删除。

## 位置或引用不一致的问题

- AGENTS.md 不是文档地图，所有现有 harness 文档均不可从地图发现。
- FORCE_CONSTRAIN.md 不存在，未记录 Superpowers artifact path override。
- 现有 Markdown 相对链接没有断链；路径迁移后需要同步更新引用。

## 审查发现

- Windows Git Bash 已退役，以 2026-07-23 的退役设计和当前仓库实现为准。
- 敏感内容必须进入 1Password 后再模板化；可在后续 harden 中增加机械检查。
- 旧实施计划中的 Windows 操作与测试代表历史状态，不再是当前执行入口。
