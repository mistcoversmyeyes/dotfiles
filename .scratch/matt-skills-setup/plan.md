# Matt skills 文档迁移执行清单

Record status: Completed

## Outcome

 按[已批准设计](spec.md)完成当前 main 的文档迁移和技能配置。

## Migration approach

 保留规格与历史记录正文，拆分旧 tracker，统一导航与消费规则。首次迁移作为一个可独立审阅的原子提交，验证后按仓库规则集成到本地 main。

## Tools

 Markdown、Git、Python 标准库、chezmoi。

## 执行与验证

- [x] 将 4 份规格、2 份历史计划迁入对应主题，添加状态、来源和归档说明。
- [x] 拆分 3 条未解决技术债和 1 条已解决产品债，完整保留原文和原编号。
- [x] 写入工作索引、迁移映射和三个 `docs/agents/` 配置。
- [x] 更新 AGENTS、FORCE_CONSTRAIN、ARCHITECTURE、KEY_INFO_REMINDER 和分支接入规则。
- [x] 对新增部署文档补充必要忽略规则。
- [x] 核对基线正文、导航链接、残留入口和 Agent/Skill 配对。
- [x] 用隔离 fixture 验证 Linux/WSL 新文档不进入 HOME，Windows target 仍为空。
- [x] 运行 `git diff --check` 并检查提交范围。

以上为独立迁移提交生成前的执行记录，验证细节见 [verification](history/2026-11-08-verification.md)。随后独立提交，确认 main 未前进后按仓库规则完成本地集成；实际提交与集成结果以 Git 历史和分支引用为准，保留 topic 与用户 worktree。

## 审阅重点

- Deprecated 与 Current 规格的语义分别保留；Current 不意味着待实施。
- 历史计划中的旧技能要求只作为记录保留。
- 旧 tracker 的解决条件和用户授权边界逐条保留。
- Markdown 导航修正为新路径，历史命令原样保留并可通过映射追溯。
- 新增忽略规则只覆盖 `docs/agents/`，现有部署目标边界另行核对。

本记录覆盖文档、导航和隔离部署边界验证；历史步骤不作为新的待执行任务。
