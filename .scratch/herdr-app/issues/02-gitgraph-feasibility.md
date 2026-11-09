# 确认 GitGraph 在 Windows App / WSL 中的最小接入路径

Type: prototype
Status: open
Blocked by: 01-keybinding-decisions.md

## Question

固定社区版本的 GitGraph 能否在当前 Windows Herdr App 中读取正确 WSL machine / 项目的 Git 信息；最小验证揭示的必要适配与限制，是否足以支持后续完整交付？

先复用[固定版本源码能力报告](../../../docs/references/2026-11-08-herdr-gitgraph-upstream-capabilities.md)，不重复调查已有来源、许可和功能清单。使用 mattpocock-skills:prototype，与用户确定最小验证范围，以可丢弃仓库和可恢复入口提供可观察证据。验证重点是加载、项目 / machine 路由和已知 Git 信息；导入或 headless check 不能代替真实界面结果。

原型只用于回答接入是否可行及何处需要适配，不提前完成主题、快捷键或完整安装维护交付。沿上游自动跟随 active space.machine 的路径核实；固定 props.folder 在该版本强制本机，不能当成远端参数。可行前不要求用户选择 Git 区域的比例或具体 layout。

本票答案应列出可行 / 不可行 / 未验证的边界、证据、必要适配及后续可以具体讨论的入口方案。若缺口需要 App/Core 改造或超出最小适配，应返回明确范围取舍，不自动扩大实现。

## Context

- [所属地图](../map.md)
- [GitGraph 规格](../../herdr-app-gitgraph/spec.md)
- [完整功能交付：社区 GitGraph 查看适配](../../herdr-app-gitgraph/issues/01-gitgraph.md)
- 前置票仅表达用户要求的串行理清顺序，不是技术依赖。
- 本票 resolved 仅代表可行性问题有答案，不代表 G-A01 至 G-A07 已全部验收。

## Comments

- 2026-11-09：随串行决策地图创建，等待快捷键方案理清；尚未进行原型或运行验收。
