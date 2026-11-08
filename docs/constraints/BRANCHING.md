# Branching Strategy

## Branch Hierarchy

本仓库不设长期 `dev` 或 sprint 集成分支；`main` 保持可审查、可部署，变更通过短生命周期 topic branch 完成。

```text
main
├── feat/*
├── fix/*
├── perf/*
├── refactor/*
├── test/*
├── docs/*
├── harness/*
├── chore/*
└── hotfix/*
```

## Naming Rules

| Prefix | Purpose | Example |
|---|---|---|
| `feat/*` | 新增或扩展 dotfiles 能力 | `feat/nvim-plugin-config` |
| `fix/*` | 修复配置或部署问题 | `fix/bash-startup` |
| `perf/*` | 改善 shell 或工具启动性能 | `perf/bash-prompt` |
| `refactor/*` | 不改变目标行为的配置重组 | `refactor/bash-layout` |
| `test/*` | 验证脚本或测试资产 | `test/chezmoi-render` |
| `docs/*` | 纯文档变更 | `docs/update-bootstrap-notes` |
| `harness/*` | 文档 Harness 或 Agent 约束 | `harness/document-map` |
| `chore/*` | 仓库维护与工具调整 | `chore/external-version` |
| `hotfix/*` | `main` 上需立即处理的配置故障 | `hotfix/broken-shell-init` |

## Branch Protections

- `main` 禁止直接提交，只接受 topic branch 或 `hotfix/*` 合入；不使用 squash merge。
- 共享分支禁止重写公共历史。
- `push` 与 `merge` 必须获得用户明确授权。

## Topic Merge Strategy

### 开发中

- 未完成的 topic branch 不执行最终合入。
- 同步目标分支、整理 commits 或处理协作分支，由当前任务负责人按实际冲突决定。
- Topic 仍在共享开发时禁止 rebase 或其他历史重写。

### 完成后最终合入

1. 冻结 topic branch，确认没有协作者继续 push。
2. Rebase 到实际目标分支最新 HEAD，整理 commits 并解决冲突。
3. 存量旧文档结构分支按下节完成并独立提交迁移；合入前再次确认目标 HEAD 未变化，变化则重新 rebase 并复核迁移。
4. 运行 `git rev-list --count <target>..<topic>`：
   - `< 4` 个 commits：`--ff-only`；
   - `>= 4` 个 commits：`--no-ff`，保留 topic 边界。
5. 合入后结束 topic branch 生命周期，再清理对应 worktree。

### 旧文档结构分支接入

- 首次迁移进入 main 后，新分支从更新后的 main 创建并遵循当前工作跟踪规则。
- 存量分支可继续原流程；在最终合入 main 前，完成独立的文档迁移提交。
- 迁移提交将该分支新增或修改的旧规格、计划、债务条目归入 `.scratch/<feature>/`，更新维护入口和导航链接，并记录旧路径、新位置与原始编号。
- 同主题已在 main 存在时合并内容；保留仍有效的验收标准、历史状态和证据，解决重复正文与状态冲突。
- 历史提交保留原结构；迁移提交只包含文档及其必要的路径配置更新，功能修复另行提交。
- 合入前检查迁移覆盖范围、链接、状态和残余旧入口，并运行该分支必要的功能验证。
- 迁移提交必须保留在最终进入 main 的历史中；已无旧结构内容的分支不制造空迁移提交。

## Worktree Convention

- 非平凡变更或并发任务使用独立 worktree；单文件、小范围修改可在干净的 topic branch 中完成。
- Worktree 可放在仓库根 `.worktrees/<safe-name>/`；使用该路径前必须确认 `.worktrees/` 已被 Git 忽略，否则放在仓库外。
- 未经用户明确授权，不从未审查的 worktree 对真实 HOME 执行 `chezmoi apply`。
- 合入状态未经确认时不得删除 worktree。

## TODO(harden)

- 用 hook 或 CI 校验受保护分支、branch 命名与 topic merge 前置条件。
