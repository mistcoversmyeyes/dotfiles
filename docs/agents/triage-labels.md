# Triage Labels

| Canonical role | 本仓库取值 | 含义 |
|---|---|---|
| needs-triage | needs-triage | 待维护者评估 |
| needs-info | needs-info | 等待补充信息或前提 |
| ready-for-agent | ready-for-agent | 范围、前提和验收条件齐备，可由 Agent 执行 |
| ready-for-human | ready-for-human | 需要人工处理 |
| wontfix | wontfix | 明确不处理，并记录理由 |

技能提及上述角色时使用本表取值。本地工单通过 `Status:` 表达状态，不创建远端标签。

## 生命周期

五个 canonical role 保持上述映射。另用 `claimed` 表示执行中、`resolved` 表示对应工单的完成条件已满足；这两个值是生命周期状态。

Wayfinding 决策子票采用 `open` / `claimed` / `resolved` 生命周期，归属所选地图并按 Type 派发；普通实施工单使用上述 triage 角色决定执行就绪状态。地图成员和领取规则见 [issue tracker](issue-tracker.md)。

迁移时保留原有的关闭或废弃结论。规格的 Current / Deprecated 与工单的分诊、执行状态分别记录；规格仍有效不代表需要重新实施。
