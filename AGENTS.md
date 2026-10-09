# AGENTS.md — Repo Map

> 使用 chezmoi 与 1Password 管理 Linux Server / WSL dotfiles。

```text
AGENTS.md                          ← 当前入口与仓库级约束
ARCHITECTURE.md                    ← source layout、渲染边界与外部依赖
FORCE_CONSTRAIN.md                 ← 不可违反的约束与文档产物路径
KEY_INFO_REMINDER.md               ← 部署前提、维护入口和易遗漏事实
docs/
├── constraints/
│   ├── BRANCHING.md               ← 分支、合入与 worktree 规范
│   └── COMMIT.md                  ← 提交格式与原子提交规则
├── specs/
│   └── index.md                   ← 设计规格及当前状态
├── exec-plans/
│   ├── active/                    ← 正在执行的实现计划
│   ├── completed/                 ← 已完成或废弃的实现计划
│   ├── dev-tools-backlog.md        ← 系统开发工具体验优化待办及收尾状态
│   ├── tech-debt-tracker.md       ← 技术债
│   └── product-debt-tracker.md    ← 产品语义与设计债
├── references/
│   └── index.md                   ← 本地参考资料索引
└── generated/                     ← 自动生成的审计与探索报告
```

## Repository Constraints

- 本仓库仅支持 Linux Server / WSL；Windows（包括 Windows Git Bash）禁止 apply。
- 非敏感配置由 chezmoi 管理，敏感配置由 1Password 管理。
- 本地 dotfile 含敏感内容时，必须先用 `op` 上传，再改成 apply 时渲染的模板。
