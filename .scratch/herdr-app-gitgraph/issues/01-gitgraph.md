# 01：社区 GitGraph 查看适配

Status: ready-for-human
Legacy ID: H-02
Blocked by: None

## What to build

将社区 GitGraph mod 以最小必要改动用于 Windows Herdr App / WSL 项目；功能范围按固定版本实际提供的查看能力确定，Git 实际操作继续由 CLI 或 Agent 完成。

## Acceptance criteria

- [ ] G-A01 至 G-A07 有结果，源码能力表和交付范围一致。
- [ ] 对纳入范围的上游查看能力逐项核对真实 UI，不能仅凭 check 通过宣称可用。
- [x] 当前项目 / machine 身份准确，可丢弃 WSL 仓库中的结果与 Git 输出一致。
- [x] CLI 改变仓库后，按上游支持的方式能更新查看结果。
- [x] Campbell、现有键位与布局未被上游示例覆盖；新增管理目标逐项枚举，没有 App 运行状态和缓存。
- [x] 来源版本与本地差异可追溯，更新和卸载步骤可用，实际限制如实记录。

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

- 2026-11-09：用户调用 implement gitgraph；从 9bd4a07 创建独立 feat/herdr-gitgraph worktree，领取实施。

- 2026-11-09：已在专用 worktree 完成原样固定 mod 与 git-campbell 布局、逐文件 Windows 部署和 verify；真实 WSL 图、refs、中文空格路径及 CLI 轮询刷新通过。详见 [实施记录](../history/2026-11-09-implementation.md) 和 [维护说明](../../../docs/references/herdr-gitgraph-maintenance.md)。
- G-A03 中详情、文件 diff、筛选和分页尚待真实交互核对，已请求用户试用；因此 ready-for-human，保留未通过的原验收项，不宣称整票 resolved。没有推送或合并。

- 2026-11-12：用户试用全布局 Dark Modern 后认为太灰，改为 GitGraph 图 / 列表 / 详情独立 Dark Modern，终端与侧栏保留 Campbell。新增主题、block 的 props.theme 及最小 graph.js 调色板适配，同步预览；键位不变，见 [主题增量](../history/2026-11-12-dark-modern.md)。本票仍 ready-for-human，未将主题通过等同于原查看能力全部验收。

- 2026-11-12：用户确认按个人版本二开，已接入宿主 pane.go 的方向焦点导航并定向部署。原生命令与焦点视觉检查通过，物理 Alt＋方向键待用户试用；原 G-A03 交互验收仍未完成，状态保持 ready-for-human。见 [导航记录](../history/2026-11-12-pane-navigation.md)。

- 2026-11-12：用户确认补齐提交 → 文件 → diff → 返回的键盘浏览。已实现方向键 / Enter / Esc、高亮和滚动；真实 Git 回归、原生渲染与定向 apply 校验通过，物理键盘手感待试用。见 [键盘浏览记录](../history/2026-11-12-keyboard-browsing.md)，不据此关闭原 G-A03 待验收项。

- 2026-11-12：修复用户反馈的失焦后蓝框延迟，使用原生 focus 样式代替 JS 渲染时采样。相同三次实机往返验证移出首帧截图无残留，4 项回归与原生 check 通过。见 [边框修复](../history/2026-11-12-focus-border.md)。

- 2026-11-14：用户进一步说明希望按需临时查看 GitGraph，不希望其长期挤占 tab 空间，调用 prototype 比较“工作区浮层”和“左侧临时切换”。原型在分支 `prototype/herdr-gitgraph-on-demand`、提交 `38e6dd5`，路径 `.scratch/herdr-app-gitgraph/prototype/{prototype.html,serve.py,README.md}`；可用 `git show prototype/herdr-gitgraph-on-demand:.scratch/herdr-app-gitgraph/prototype/README.md` 查看说明。当前 worktree 为 `C:/Users/26677/.local/share/chezmoi/.worktrees/herdr-gitgraph-prototype`，运行 `python3 .scratch/herdr-app-gitgraph/prototype/serve.py` 后访问 `http://localhost:8768/prototype.html?variant=A` 或 `?variant=B`。原型只使用内存中的示例数据，浏览器操作检查通过；用户尚未选定方案，未部署到 Herdr，也未把本次结果等同于原 G-A03 验收通过。

- 2026-11-14（原型选择）：用户选择 B，要求在原 Shell 区域临时查看 GitGraph，同时保留右侧 Agent 可操作性，关闭后恢复原 Shell 会话。选择记录在原型分支 `b56a999`；此前待选状态是历史记录。原型默认方案与 A/B 显式链接经浏览器检查正常，尚未实施原生 pane 内容切换，不据此关闭原待验收项。

- 2026-11-14（接口调查）：本机 0.1.15 的公开接口未提供按 pane 临时显示 mod 的能力；`terminal.show`、overlay、layout.set 和自定义 mod 内嵌原终端均不能直接完整满足 B。详见[报告](../../../docs/references/2026-11-14-herdr-temporary-pane-content.md)。新增宿主 pane 显示层是后续方案，未实施、未做原生 UI 验证，不扩大本票现有已完成验收的声明。

- 2026-11-14（关闭回调实验）：用户提出并授权验证 park / close / keep 组合。真实 GitGraph 与一次性 WSL Shell 的基本双栏恢复已验证，原 Shell PID / 变量 / cwd、左右顺序和尺寸保留，无需修改 App。整 tab 关闭曾复现旧快照误恢复，保留失败证据；延后判断版本最后一轮正常与关闭保护通过。见[实验与边界](../history/2026-11-14-native-restore-probe.md)，源码在原型分支 `35cdb88`。临时 mod / space 清理、测试终端结束、焦点恢复及原 43 项配置哈希检查通过；未接入日常配置，不据此关闭原待验收项。

- 2026-11-14（收尾要求）：用户要求根据最终验收效果，判断后续频繁使用 replace / resume pane 是否需要维护自用 Herdr App 分支。已补入增量收尾标准；现阶段保留配置路线试验与高频通用能力之间的区别，不提前宣称已决定源码实施。

- 2026-11-14（to-spec）：用户调用 to-spec；按需查看、日常入口、恢复可靠性和高频使用维护结论现归[独立规格](../../herdr-gitgraph-on-demand/spec.md)，状态 ready-for-agent。该增量收尾要求从本票验收清单转由新规格维护，未丢弃或标为完成；本票原 G-A01 至 G-A07 与 ready-for-human 状态不变。未自动拆票或部署。
