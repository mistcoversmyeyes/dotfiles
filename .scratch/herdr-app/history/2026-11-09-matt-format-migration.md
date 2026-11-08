# Matt 文档格式迁移记录

日期：2026-11-09。来源为 3fadebc734989fb33e70ad7b64eefaa915d85429；旧正文可从该提交的对应路径读取，恢复引用记录在本次会话的基线中。

## 当前文档

| 文档 | 新的职责与格式 |
|---|---|
| [项目规格](../spec.md) | Problem Statement / Solution / User Stories / Implementation Decisions / Testing Decisions / Out of Scope / Further Notes；区分本轮目标、后续 Editor 和当前部署前提 |
| [快捷键规格](../../herdr-app-keybindings/spec.md) | 使用相同 Matt 规格结构，完整保留 K-F 和 K-A 表及技术决定 |
| [GitGraph 规格](../../herdr-app-gitgraph/spec.md) | 使用相同结构，保留 G-F / G-A、固定上游、能力表和未验证边界 |
| [H-01](../../herdr-app-keybindings/issues/01-keybindings.md)、[H-02](../../herdr-app-gitgraph/issues/01-gitgraph.md) | 独立 What to build / Acceptance criteria / 执行上下文；Status、Legacy ID、Blocked by 与验收清单不变 |
| [交付计划](../plan.md) | 以工单和交付图驱动的 WBS；不重复维护完整功能规格 |

## 保全

- 三份现行规格不再使用会话流水账作为结构；旧正文由来源提交保留。Windows 维护前提仍未决定，两票继续 needs-info，不因格式变更自动就绪。
- 两份历史实施计划中的旧 Required Sub-skill 原文改为 text 围栏封存；其余正文、复选框、已完成 / 废弃状态、命令及证据保持。
- Matt setup 的既有执行清单保留为 Completed 记录，去除 Goal / Architecture / Tech Stack 的旧配方样式。
- 配置快照、调研资料、部署边界及真实 HOME 均未修改；未执行 apply、push 或 merge。
- 旧 specs / exec-plans / superpowers 目录没有恢复为当前入口；本地 tracker 和总索引保持唯一入口。

## 提交整理

原七个提交整理为四个主题：配置快照、研究证据、需求与工作包、独立 Matt 迁移。错误 CNB 发布与撤回的中间状态折入需求提交；独立迁移提交保留在最终历史中。

## 验证

- 通过：三份规格完整包含七个 Matt 章节，用户故事明确角色、意图和收益。
- 通过：K-F / K-A / G-F / G-A 及需求映射行、两张工单的验收清单和状态与来源提交一致。
- 通过：两份历史计划除封存围栏外正文逐字一致；92 个本地导航链接存在，当前入口没有围栏外旧执行指令或 Goal / Architecture / Tech Stack 配方。
- 通过：git diff --check，配置、参考资料与部署约束对比无差异。
- 通过：以实际工作文档和配置构建隔离 chezmoi fixture；Linux 仅保留四个根文档和 sentinel，共 5 个文件，Windows managed 为 0。未读取秘密、未执行 apply。

以上仅验证文档、内容保全和隔离部署排除，不表示任何 Herdr 产品功能已验收。
