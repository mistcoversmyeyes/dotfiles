# Matt skills 工作文档迁移

Spec status: Current

日期：2026-11-08

## 目标与已批准选择

将当前 main 的工作文档迁入版本化的 `.scratch/<feature>/`，配置 Matt engineering skills 使用本地 Markdown 工单、五个默认 triage 标签和 single-context 领域文档。

首次迁移基线为 `0c34a1074464c44bb9951607456a83afa5078a19`。当前 topic 完成首次迁移后进入 main；新分支从更新后的 main 创建。存量分支继续工作，在各自合入 main 前完成独立的文档迁移提交。

## 方案选择

- 只新增兼容入口并保留旧目录：初次改动较小，但后续需要同时维护两套工作记录入口。
- 一次迁移当前 main、存量分支接入前增量迁移：已选定。新工作立即继承统一约定，历史分支按各自进度迁移。

## 文档职责

- `.scratch/<feature>/spec.md`：规格正文。
- `.scratch/<feature>/issues/<NN>-<slug>.md`：一票一文件，记录状态、依赖和验收条件。
- `.scratch/<feature>/plan.md`：按任务需要编写的执行计划。
- `.scratch/<feature>/history/`：历史计划、证据与验证记录。
- `docs/agents/`：技能消费规则；`GLOSSARY.md` 和 `docs/adr/` 按需创建。
- 仓库约束、架构图、参考资料及生成报告继续保留各自职责。

## 保全与边界

4 份规格、2 份执行记录、3 条未解决技术债和 1 条已解决产品债全部迁移。保留原有状态、原编号、日期、验收条件及证据；历史遗留待办先分诊，已解决条目保留解决结论。历史记录中的操作命令属于原始证据，其路径由迁移映射解释。

本次变更只涉及文档和必要的部署忽略规则；不运行 chezmoi apply，不修改 Agent TOML、认证状态或运行时配置，不 push，也不移除用户 worktree。

## 验收

- [迁移映射](migration.md)覆盖所有旧规格、计划和 tracker 条目，正文与证据可追溯。
- 仓库入口、当前导航链接和路径规则全部使用新结构。
- 历史提交保留原结构；旧分支接入规则明确要求独立迁移提交。
- 本地工单、triage、领域文档三个配置可被根入口发现。
- 新增仓库文档不增加 HOME 部署目标；Windows 继续保持空 target。
- `git diff --check`、链接、保全和配置配对检查通过。
