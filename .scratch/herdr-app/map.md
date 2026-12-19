# Herdr 快捷键与 GitGraph 决策地图

独立部署记录见 [Windows Herdr 通过 wsl.exe 连接 Ubuntu](history/2026-12-17-wsl-machine.md)。

## Destination

理清「快捷键与 layout 切换」「社区 GitGraph 适配」中影响实施的关键未决问题，使两个功能能各由一个独立 session / 分支完成交付。沿用现有规格，不在地图中重复需求正文。

## Notes

- 本地图保留规划与决策记录；用户后来显式调用 implement gitgraph，实际实施和部署证据见 H-02；功能实现和完成条件分别见[快捷键规格](../herdr-app-keybindings/spec.md)、[GitGraph 规格](../herdr-app-gitgraph/spec.md)。
- 用户于 2026-11-09 选择串行理清：先快捷键，再 GitGraph。子票的阻塞关系表达此次讨论顺序，不表示两个功能存在技术依赖。
- 子票成员固定为下列链接，按[本地 tracker](../../docs/agents/issue-tracker.md)读取 Type、Status 与 Blocked by 选择 frontier；不扫描相邻实现工单。
  - [确定常用布局入口与完整快捷键方案](issues/01-keybinding-decisions.md)
  - [确认 GitGraph 在 Windows App / WSL 中的最小接入路径](issues/02-gitgraph-feasibility.md)
- 每次最多解决一个非 research 决策票；领取前保存 claimed，回答写入子票的 Answer，地图只追加结论摘要与链接。
- 按 Type 使用 mattpocock-skills 的 grilling / domain-modeling 或 prototype；外部事实确有新缺口时才新增 research。既有调研先复用，保持源码证据与实机验收的区别。
- 用户不 review 规格或 WBS；只讨论真实使用偏好、必要取舍及范围变化。键位按完整表格批量确认，不逐键发问；技术事实由 Agent 查明。
- 决策票是探索记录，不新增功能交付 session / 分支，也不取代原来的实现工单。后续完整功能交付仍各一个 session、一个分支。
- 现有 Windows apply 开放规则保持有效；建图阶段未执行 apply 或安装。后续用户显式调用 implement，GitGraph 已逐项部署；无推送。

## Decisions so far

- [确定常用布局入口与完整快捷键方案](issues/01-keybinding-decisions.md#answer)：Ctrl+T 留给 Codex TUI，全部现有绑定保留，本轮无需配置变更；布局直达键等实际布局落地后再定。

- [GitGraph 最小接入](issues/02-gitgraph-feasibility.md#answer)：固定上游基本图可加载，真实 Windows App / WSL 图与 CLI 刷新可用；已提供 git-campbell，余下完整 GUI 交互按实施工单验收。

## Not yet specified

- GitGraph 基本接入可行后，依据实际界面与限制讨论适合用户的查看入口与空间分配。用户已决定所有新增布局直达键等待实际布局落地后再选；有实际目标后再将具体映射问题形成决策票。
- 布局切换中的现场保留、焦点和滚动位置是否影响日常使用，目前缺乏实际表现。先在对应核实中记录；出现影响目标的具体行为后，再明确需要作出的取舍。

## Out of scope

- 独立 Editor 及其调研继续暂缓，不作为上述两个功能的前置条件。
- 四向分屏、原生 WSL Machine、Herdr App/Core 改造、完整 Git GUI、插件市场和多平台一次部署。
- 建图阶段不安装完整扩展；后续用户已另行启动完整实施。正式键位仍未修改。
