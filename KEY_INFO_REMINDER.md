# Key Info

## Work Tracking

- 规格、工单和证据入口为 [.scratch/index.md](.scratch/index.md)，操作约定见 [issue tracker](docs/agents/issue-tracker.md)。
- 旧分支进入 main 前的文档迁移要求见[分支约定](docs/constraints/BRANCHING.md)。

## Apply Preconditions

- 渲染 1Password 模板前，确认 `op` 可用且已登录。
- apply 前审查 `chezmoi diff`。

## Maintenance Entries

- 重新生成 Bash completion 时，查阅[生成命令与版本记录](dot_config/bash/completions/README.md)。
