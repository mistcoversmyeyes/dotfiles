# Git worktree cd 文档迁移映射

功能分支原始验收提交为 `16fee4e`，rebase 基线为 `main` 的 `160c116`。按[分支约定](../../docs/constraints/BRANCHING.md)独立迁移该主题的规格和完成记录。

| 旧路径或入口 | 新位置 |
|---|---|
| `docs/specs/2026-11-16-git-worktree-cd-design.md` | [现行规格](spec.md) |
| `docs/exec-plans/active/2026-11-20-git-worktree-cd.md`，完成后移至 `docs/exec-plans/completed/2026-11-20-git-worktree-cd.md` | [历史执行记录](history/2026-11-20-git-worktree-cd.md) |
| `docs/specs/index.md` 中的功能索引项 | [工作索引](../index.md) |

| 原计划编号 | 已完成事项 | 原提交 → rebase 后提交 |
|---|---|---|
| Task 1 | 注册根校验和当前 shell 导航 | `e150ddd` → `cab5d70` |
| Task 2 | Bash、Zsh 补全及启动集成 | `35b91a4` → `dc3ba4d`，审查修复 `c290352` → `ff8b172` |
| Task 3 | 集成验收与文档 | `16fee4e` → `23b3494` |

任务编号保存在历史计划中，原计划没有独立工单或债务条目。两篇调研仍由[参考索引](../../docs/references/index.md)索引。[自动及人工验收证据](../../docs/generated/git-worktree-cd-verification.md)与历史计划相互引用。已完成的旧文档可用 `git show 16fee4e:<旧路径>` 查询，执行中的旧计划在 `2566856`。
