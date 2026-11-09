# AGENTS.md — Repo Map

> 使用 chezmoi 与 1Password 管理 Linux Server / WSL / Windows dotfiles。

```text
AGENTS.md                          ← 当前入口与仓库级约束
ARCHITECTURE.md                    ← source layout、渲染边界与外部依赖
FORCE_CONSTRAIN.md                 ← 不可违反的约束与文档产物路径
KEY_INFO_REMINDER.md               ← 部署前提、维护入口和易遗漏事实
.scratch/
├── index.md                       ← 工作规格、工单与历史记录入口
└── <feature>/                     ← spec.md、issues/、可选 plan.md、history/
docs/
├── agents/                        ← Issue tracker、triage 与领域文档消费规则
├── constraints/
│   ├── BRANCHING.md               ← 分支、合入与旧文档迁移规则
│   └── COMMIT.md                  ← 提交格式与原子提交规则
├── references/
│   └── index.md                   ← 本地参考资料索引
└── generated/                     ← 自动生成的审计与探索报告
```

## Repository Constraints

- 支持 Linux Server / WSL / Windows apply；平台适配与部署边界见 [FORCE_CONSTRAIN.md](FORCE_CONSTRAIN.md)。
- 非敏感配置由 chezmoi 管理，敏感配置由 1Password 管理。
- 本地 dotfile 含敏感内容时，必须先用 `op` 上传，再改成 apply 时渲染的模板。

## Agent skills

### Issue tracker

创建、读取、拆分或更新工单与规格时，先读 [本地工作跟踪规则](docs/agents/issue-tracker.md)；工作入口为 [.scratch/index.md](.scratch/index.md)。

### Triage labels

分诊或修改工单状态时，使用 [默认 triage 标签与生命周期约定](docs/agents/triage-labels.md)。

### Domain docs

探索代码、命名领域概念或讨论架构决策前，先读 [single-context 领域文档规则](docs/agents/domain.md)。
