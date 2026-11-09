# 确定常用布局入口与完整快捷键方案

Type: grilling
Status: resolved
Blocked by: None

## Question

本轮常用 layout 应如何快速切换，各目标使用什么绑定；当前终端 / pane / Herdr 原生绑定哪些保留、替换或解绑，才能兼顾现有 WT 与 zsh 习惯？

以[快捷键规格](../../herdr-app-keybindings/spec.md)中的已确认原则为起点，读取最新生效配置、现有布局和安装版命令能力，形成一张涵盖当前绑定、候选行为、作用域与冲突的完整表格，再与用户按动作组集中确认。具体键位未获确认前不修改正式配置，不重复询问已确定的 Alt+L、pane swap、zoom 等基线原则。

本票答案应明确：常用目标与切换方式、完整绑定表的决定、仍需在实施时验证的行为，以及任何需要另立范围的真实能力缺口。更新原规格的决定状态，保留原验收标准；不将讨论通过记为按键实测通过。

## Context

- [所属地图](../map.md)
- [完整功能交付：快捷键与 layout 切换](../../herdr-app-keybindings/issues/01-keybindings.md)
- 使用 mattpocock-skills:grilling 与 mattpocock-skills:domain-modeling；沿用仓库 single-context 规则。

## Comments

- 2026-11-09：随串行决策地图创建，尚未领取或解决；没有修改实际配置。

- 2026-11-09：当前协调会话领取本票，开始核对最新环境并组织批量绑定讨论；尚未确定候选键或修改正式配置。

- 2026-11-09：核对 source / live 绑定一致与现有布局，形成[完整讨论表](../../herdr-app-keybindings/bindings.md)。候选直达键与保留循环尚待用户确认，未执行 apply 或按键验收。

## Answer

2026-11-09 用户对完整表给出明确选择：新建 tab 改为 Ctrl+T，旧 Ctrl+Shift+T 解绑；Ctrl+Shift+F1 / F2 难按，不采用，布局直达键等待实际布局落地后再选；其余绑定保留，包括现有循环与命令面板入口。

全部键位决定见[完整绑定表](../../herdr-app-keybindings/bindings.md)。Ctrl+T 的静态冲突核实和接管 shell 默认字符交换的影响已记录；未实机验证。按新决定更新规格与实施票，原要求至少两个布局直达验证的条件明确延期，不计为通过。

本票仅完成方案决策。正式 keys.json、App 状态与布局均未改动，实施工单仍待独立交付。下一项为地图中的 GitGraph 最小接入路径；不在本次决策收尾时启动原型。
