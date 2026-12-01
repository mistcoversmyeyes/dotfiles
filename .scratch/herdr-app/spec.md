# Herdr 开发工作流

Spec status: Working

## Problem Statement

用户需要在终端模拟器与 VS Code 之间切换，分别完成 shell / Agent 协作、Git 查看和文件工作，希望用 Herdr 的工作视图减少切换，并保持与 Windows Terminal、zsh 兼容的快捷键习惯。

## Solution

本轮按两个完整功能交付：[快捷键与 layout 切换](../herdr-app-keybindings/spec.md)、[社区 GitGraph 适配](../herdr-app-gitgraph/spec.md)。每项使用独立执行 session、分支与 worktree，包含必要的核实、实现、验证和配置维护。独立代码编辑器仍为后续方向，不并入本轮实施。具体功能规范只在各自规格维护，交付分解见[计划](plan.md)。未决问题按[决策地图](map.md)串行理清：先快捷键，再 GitGraph。

## User Stories

1. 作为在 WT 与 Herdr 间切换的用户，我希望同义终端操作尽量使用一致按键，以减少习惯冲突。
2. 作为 zsh 用户，我希望保留 Alt+L 等已有绑定，以继续使用 shell 功能。
3. 作为多场景开发者，我希望能切到指定 layout，以快速进入合适的工作视图。
4. 作为 shell 与 Agent 协作的用户，我希望左右双栏可以互换，以适应当前任务；通常左 shell、右 Agent。
5. 作为 Git 查看者，我希望复用社区 GitGraph 的已有能力，以在 Herdr 查看历史和变化；实际 Git 操作继续交给 CLI 或 Agent。
6. 作为文件工作者，我希望未来拥有独立且具备语法高亮的代码编辑器 pane，以查看、编辑和保存代码；本轮不启动该调研。
7. 作为需要专注查看的用户，我希望沿用 pane zoom，以在并排工作和聚焦查看之间切换。
8. 作为配置维护者，我希望按批次确认具体绑定，并用 chezmoi 管理非敏感配置，以便手动审查和恢复。

## Implementation Decisions

### Requirements map

| 编号 | 分类 | 用户需求 | 当前明确程度 |
|---|---|---|---|
| K-01 | 快捷键补充 | 本轮不新增绑定 | Ctrl+T 与 Codex TUI 冲突，用户撤回候选 |
| K-02 | 快捷键调整 | 保留 Ctrl+Shift+T 新建 tab，全部现有绑定保持 | 本轮无需配置变更 |
| K-03 | Layout 切换 | 保留循环和命令面板入口；新增直达键等待实际布局落地后再选 | 2026-11-09 明确暂缓，F1 / F2 候选不采用 |
| K-04 | 配置维护 | 用户可能亲自编辑快捷键配置文件，需要便于手动修改与审查 | 已表达维护偏好 |
| W-01 | 终端与 Agent | Shell 与 Agent 左右双栏；通常左 Shell、右 Agent，也允许反过来 | 双栏角色明确，位置不是固定约束 |
| W-02 | Git 工作 | 以现有社区 GitGraph mod 为基础适配，主要用于查看；实际 Git 操作由命令行或 Agent 完成 | 复用方向与查看优先已确定，固定版本已部署，WSL 图与刷新实机通过；详情 / diff 等交互待验收 |
| W-03 | 文件工作 | 不复用现有 Files 组件，使用独立代码编辑器 pane 查看、编辑文件，具备语法高亮 | 需求方向明确，编辑器候选及嵌入可行性待核实 |
| W-04 | 工作视图切换 | 按工作负载切换合适的 layout，逐步减少跨 App 切换，使布局符合个人操作习惯 | 总体方向明确，组合方式待设计 |

### Decisions

- 用户目标先面向 Windows Herdr App，后续平台差异可用 chezmoi 模板表达；部署规则见 Further Notes，本轮功能验收仍只覆盖 Windows App / WSL 项目。
- 配置可以覆盖的需求归实际平台的 chezmoi；需要 App/Core 源码的需求在 herdr_custom 项目另立工作，不混入本轮两票。
- 快捷键以用户现有 WT 习惯处理终端同义 / 冲突动作，优先解绑冗余映射；Herdr 原生功能倾向保留，兼顾 zsh。
- GitGraph 按固定社区版本实际能力决定范围，不建立一个人为功能菜单，也不将“主要查看”误写成删除上游写操作。
- shell / Agent 左右位置不是固定约束；Git 区域如何组合由基本接入结果决定，不预设第三栏或一个新 layout。
- 切换时的状态、焦点和滚动位置恢复策略后续结合实际表现确定，不默认为已确认需求。
- 用户不 review 规格与 WBS。Agent 自行核实技术事实、维护规格和验收；只有实际按键习惯、体验取舍或范围扩大才集中询问。
- 一个完整功能对应一个执行 session 和分支，不把单个文件、某一层或每条按键拆成独立交付。

## Testing Decisions

- 测试边界是用户可观察行为：按键实际触发指定动作，GitGraph 在正确 machine / repo 展示已有 Git 信息；配置解析、源码阅读或 headless check 不能代替实际 UI 验收。
- 两个交付规格分别维护 K-A、G-A 完成条件；工单逐项给证据，不将未实测内容标为通过。
- chezmoi 的 source / 渲染 / target 与管理清单验证只能在当前授权边界内进行；隔离 fixture 的结果不等于真实 App 或 HOME 验收。
- Windows 部署前提已解除；快捷键原改键方案因 Codex TUI 冲突撤回，实施票已取消，GitGraph 已实现并部署，实施票为 ready-for-human（余下 GUI 交互验收）。决策完成、实施取消与实际功能验收分别记录。
- 既有 Campbell 配置、调研证据和恢复基线应保留；本次格式迁移不改动它们。

## Out of Scope

- 本轮不做独立 Editor、语法高亮组件选型、语言服务、调试或 VS Code 扩展兼容。
- 不复用当前 Files 组件作为代码编辑器；纯文本预览不满足该后续目标。
- 不把四向分屏、原生 WSL Machine、App/Core 改造、完整 Git GUI、插件管理器或多平台部署并入本轮。
- 不以规格、迁移或 rebase 作为 apply、push 或 merge 的授权。

## Further Notes

### Deployment boundary

2026-11-09 用户决定全面放开 Windows apply，替代此前的整个平台禁令及 Herdr 专属例外方案。规则见 [Windows apply 规格](../windows-apply/spec.md)与 [FORCE_CONSTRAIN.md](../../FORCE_CONSTRAIN.md)。现有 Herdr 配置在 Windows 恢复管理，Linux / WSL 继续排除；后续新增 mod / layout 按实际文件纳入。apply 前审查 diff，明确 source、平台和目标 HOME；状态、认证和缓存仍不属于配置管理范围。

此次边界变更没有执行真实 HOME apply，也没有代替具体按键选择、运行验证或其他功能交付。

### References and provenance

- [本地 tracker](../../docs/agents/issue-tracker.md)、[状态规则](../../docs/agents/triage-labels.md)。
- [Editor 可行性研究](../../docs/references/2026-11-08-herdr-editor-pane-feasibility.md)及[GitGraph 固定源码能力](../../docs/references/2026-11-08-herdr-gitgraph-upstream-capabilities.md)保留其验证边界。
- 需求来自 2026-11-07 至 2026-11-08 对话及截图，后续修正包括不复用 Files、Editor 调研暂缓，以及 Agent 维护规格。
- 旧正文、路径与本次格式转换的对照见[迁移记录](history/2026-11-09-matt-format-migration.md)，不另留一份当前需求正文。
