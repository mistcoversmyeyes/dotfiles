# H-01：快捷键与 layout 切换

状态：本地工作包，未开始执行。当前仓库尚未初始化 Matt tracker；在本仓库完成初始化前不发布为远端任务。

## 要交付的行为

在 Windows Herdr App 中使用经过批量确认的终端 / pane 绑定，并能用现有 layout.switch 命令直达常用布局；兼顾用户现有 WT 与 zsh 操作习惯，配置由 Windows chezmoi 维护。

## 输入与依赖

- [工作规格](../../specs/2026-11-08-herdr-keybindings-spec.md)
- [需求和已确认决定](../../specs/2026-11-07-herdr-workflow-requirements.md)
- [WBS](../../specs/2026-11-08-herdr-delivery-wbs.md)
- Blocked by：None。可以独立启动，不等待 GitGraph 或 Editor。
- 用户不 review 规格。技术核实由执行 Agent 完成；按键偏好仍按完整表格批量确认，不逐键打断。

## 执行归属与启动检查

一个独立 session、一个独立 worktree / topic branch，建议分支 feat/herdr-keybindings；从派发时确认的最新规划基线创建，不将文档中的旧 hash 当作固定 HEAD。你不是唯一维护者，不回退或覆盖其他人的改动。

先读取仓库及当前目录规则，检查 HEAD、工作区、App 版本、实际生效绑定、可访问的 WT 配置和现有 layout 名称。当前规划会话没有代为创建分支或部署配置。

## 工作范围

1. 将当前绑定、目标动作、候选绑定、作用域、WT / zsh 冲突与理由列成一批供用户决定。
2. 在本项内实现选定映射，优先沿用现有 layout.switch 具名命令；不凭空绑定未来 Git layout。
3. 验证实际动作和配置管理一致性，记录真人按键尚未覆盖的部分。
4. 更新绑定说明，完成本地原子提交及本项变更审查。

## 验收清单

- [ ] K-A01 至 K-A06 有逐项证据，未实测项目没有标成通过。
- [ ] Alt+L 不被新绑定抢占；pane swap、zoom、sidebar、picker 等现有接受项未被未经确认改变。
- [ ] 常用布局的指定切换在 App 与按键层面核对，不能只检查 JSON。
- [ ] Windows source / 目标一致，Linux / WSL 不新增部署目标；状态、认证及缓存没有进入配置管理。
- [ ] 文档、改动及可恢复基线完整，工作区状态可解释；没有推送或合入未获授权的分支。

## 范围边界

不安装 GitGraph、不做 Editor、不修改 App/Core、不重新设计 Campbell。状态恢复策略后续边验证边决定；发现能力缺口先报告具体表现，不借机扩大为另一项开发。对真实 HOME 的 apply 遵守已有授权范围，不伪造用户按键输入。
