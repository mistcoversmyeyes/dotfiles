# 01：社区 GitGraph 查看适配

Status: ready-for-agent
Legacy ID: H-02
Blocked by: None

## What to build

将社区 GitGraph mod 以最小必要改动用于 Windows Herdr App / WSL 项目；功能范围按固定版本实际提供的查看能力确定，Git 实际操作继续由 CLI 或 Agent 完成。

## Acceptance criteria

- [ ] G-A01 至 G-A07 有结果，源码能力表和交付范围一致。
- [ ] 对纳入范围的上游查看能力逐项核对真实 UI，不能仅凭 check 通过宣称可用。
- [ ] 当前项目 / machine 身份准确，可丢弃 WSL 仓库中的结果与 Git 输出一致。
- [ ] CLI 改变仓库后，按上游支持的方式能更新查看结果。
- [ ] Campbell、现有键位与布局未被上游示例覆盖；新增管理目标逐项枚举，没有 App 运行状态和缓存。
- [ ] 来源版本与本地差异可追溯，更新和卸载步骤可用，实际限制如实记录。

## Execution context

- [工作规格](../spec.md)
- [固定版本源码能力清单](../../../docs/references/2026-11-08-herdr-gitgraph-upstream-capabilities.md)：commit 2f4fe0fc22e7cc726f3c1a2a654887c96227c37b，源码版本 0.3.2。源码核实完成，运行兼容性尚未验收。
- [需求和已确认决定](../../herdr-app/spec.md)
- [WBS](../../herdr-app/plan.md)
- 功能上不依赖 H-01；执行就绪前提见[Open prerequisites](#open-prerequisites)。上游版本与 Windows / WSL 兼容性仍在本项内先验证再适配。
- 用户不 review 规格，不要求其批准预设的 Git 功能菜单。上游源码事实与功能边界由执行 Agent 查明。

一个独立 session、一个独立 worktree / topic branch，建议分支 feat/herdr-gitgraph；从派发时确认的最新规划基线创建。你不是唯一维护者，不覆盖其他人的工作，不未经协调改动快捷键交付项。

读取仓库规则、安装版 App 的扩展指南和固定上游版本的安装、许可及代码。核对实际 App 版本与 WSL machine / folder，确认真实工作区访问路径，不能把 Windows 本地仓库测试代替 WSL。

## Delivery notes

1. 复核已固定上游 commit 和能力表；升级时记录差异。上游已有图、refs、详情、已提交 diff、未提交状态 / tracked diff、刷新与主题 token，不重新发明功能菜单。
2. 在隔离环境 / 可丢弃仓库验证加载及 WSL Git 读取。重点核对自动跟随 active space.machine 的远端路径；本版本固定 props.folder 强制本机，不能将它当成远端参数。失败时保留证据，只做必要修复，不先重建 Git GUI。
3. 按现有 mod 的实际能力完成最小入口、主题或代码适配；缺失的功能不自动成为本地开发需求。
4. 逐项管理个人 mod 和需要的 layout，记录来源版本、许可、本地差异、更新与卸载方法，同步 Windows 管理范围。
5. 完成实际查看验证、配置一致性检查、本地提交和变更审查。

## Out of scope

不新增 Git 写操作或 PR / MR 流程，也不因“查看优先”擅自删除上游已有动作；不要在用户真实仓库调用 mod 写操作来做验证。不做独立 Editor、插件管理器、跨平台部署或 App/Core 改造。布局与状态保留的个人体验取舍在实际可用后集中确认；超出最小适配范围时重新界定任务。

## Open prerequisites

Windows 部署前提已解除：用户于 2026-11-09 明确全面放开 Windows apply，当前规则见[项目规格](../../herdr-app/spec.md#further-notes)。执行前核对 source、Windows 目标 HOME 与 diff；本项按自身范围实施并完成原有验收。

## Comments

- 2026-11-08：随旧分支接入 main 迁入本地 tracker，保留原范围与验收；原工作包编号记录为 Legacy ID。未实施、未关闭，未继承已撤回的外部 tracker 状态。
- 2026-11-09：按 Matt 本地工单结构转换，保留 Legacy ID、依赖、验收及未满足前提；未实施，未变更就绪状态。
- 2026-11-09：用户明确全面放开 Windows apply，移除部署阻塞并转为 ready-for-agent；本票尚未领取或实施，原验收清单保留。
