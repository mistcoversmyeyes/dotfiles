# Herdr 社区 GitGraph 适配

Spec status: Deprecated

本规格保留社区 mod 的来源、适配、验收与历史讨论。当前 `gg` 行为见[固定浮窗规格](../herdr-gitgraph-on-demand/spec.md)，后续开发见[GitGraph 浏览视图规格](../herdr-gitgraph-tab/spec.md)。

## Problem Statement

用户主要通过 VS Code Git Graph 查看 Git 提交、分支和变化，希望在 Herdr 内完成这类查看工作。实际 Git 操作仍主要交给命令行或 Agent，避免为此重建一套完整 Git GUI。

## Solution

以社区 [rabeeh-ta/herdr-git-graph](https://github.com/rabeeh-ta/herdr-git-graph) mod 为基础，交付能在当前 Windows Herdr App / WSL 项目环境使用的 Git 查看入口及必要适配。一个执行 session、一个独立 topic branch 负责从兼容性验证到查看体验、配置收录和验收的完整交付。用户于 2026-11-12 确认后续按个人定制版本二开，以当前仓库源码为准；保留上游来源和许可，升级可选，不要求将开发限制为最小补丁。

## User Stories

1. 作为 Git 查看者，我希望在 Herdr 内查看提交与分支关系，以减少切换到 VS Code。
2. 作为与 Agent 协作的开发者，我希望使用社区 mod 已有的详情和文件变化查看能力，以讨论代码而不重新开发 Git GUI。
3. 作为使用 CLI / Agent 操作 Git 的用户，我希望沿上游机制刷新视图，以看到新的仓库状态。
4. 作为多 machine 用户，我希望核实当前图对应正确的项目和 machine，以避免混淆 Windows 与 WSL 仓库。
5. 作为终端与 Agent 协作者，我希望将 GitGraph 放在适合任务的工作区域，以减少跨 App 切换；具体组合在兼容性验证后确定。
6. 作为按工作视图选择配色的用户，我希望 GitGraph 图 / 列表 / 详情独立使用 Dark Modern，终端与侧栏继续使用 Campbell，以适应不同阅读需求。
7. 作为多设备配置维护者，我希望保存扩展来源和固定版本，以便重建而不依赖本机缓存。

## Implementation Decisions

### Requirements

| 编号 | 要求 | 决定状态 |
|---|---|---|
| G-F01 | 复用社区 GitGraph，不重新实现提交图或先引入 Rust 源码修改。 | 用户已确认 |
| G-F02 | 以查看为主要目标；不新增暂存、提交、切分支、合并或 PR / MR 工作流。 | 用户方向已确认；不据此删除上游已有功能 |
| G-F03 | 以固定上游版本实际支持的查看能力决定本项范围；先形成源码能力表，再据此明确需兼容的图、详情、diff、状态等功能。上游未提供的查看能力不自动变成本地开发要求。 | 用户已确定：根据社区 mod 决定 |
| G-F04 | 首先验证当前 Windows App 能加载 mod，并能通过实际使用的 machine / folder 读取 WSL 项目；不得用仅 Windows 本地仓库的成功代替 WSL 验证。 | 项目环境要求；实际兼容性未验收 |
| G-F05 | 核实并沿用上游的刷新方式，记录 CLI / Agent 改变仓库后如何更新视图；不另加实时刷新框架。 | 由 Agent 依据源码确定 |
| G-F06 | 如需要定制入口、布局或主题，只做适配用户工作场景所需的改动。Git 区域与 Agent 的位置、比例及是否单独 layout 在本项内结合实际表现决定。 | 已确认场景；布局细节延后 |
| G-F07 | 不替换现有整套按键配置；不因安装上游示例而覆盖主题、布局或原有快捷键。 | 既有配置保护约束 |
| G-F08 | 管理实际需要的个人 mod 及可选自定义 layout，记录上游来源、固定 commit / release、许可、依赖和本地差异。 | Agent 负责交付维护 |

### Upstream baseline

来源提交：2f4fe0fc22e7cc726f3c1a2a654887c96227c37b，源码版本 0.3.2。基线由本轮实际克隆和源码核对建立，不代表 GitHub release 版本核验，也不代表 Windows / WSL 已通过运行验收。详见[固定版本能力清单](../../docs/references/2026-11-08-herdr-gitgraph-upstream-capabilities.md)。

| 上游实际能力 | 本项处理 |
|---|---|
| 提交图、local / remote / tag / HEAD refs、分支过滤和分页 | 沿用现有实现，验证目标 WSL 仓库结果 |
| 提交详情与文件统计 | 沿用现有实现，不另造详情 pane |
| 已提交文件 diff | 沿用已有 unified diff 及截断 / binary 提示；不增加任意两点比较器 |
| 未提交状态、文件列表与 tracked diff | 沿用已有能力；tracked diff 是相对 HEAD 的合并视角，不承诺分别查看 staged / unstaged |
| 未跟踪文件内容预览 | 源码有链路疑点，运行时核实并如实记录；不自动变成首轮必做修复 |
| 本地 watcher、远端约 15 秒轮询、手动 Refresh | 按上游实现验证 CLI / Agent 操作后的更新，不新增刷新框架 |
| Manygit 多仓库扫描与状态汇总 | 保留上游能力；初始接入不扩展为 Windows 本地扫描适配项目 |
| 现有 Git 写动作 | 不新增、不因用户主要查看而擅自删除；本项验收不用它们操作用户真实仓库 |

不要求用户批准上述功能菜单；这是上游事实清单与用户“复用、查看优先”目标的对应关系。优先确认基本接入，若其中存在影响主要查看路径的实际缺口，Agent 记录后决定最小修复或说明限制。

### Technical decisions

- 执行时以已固定 commit 为来源，复核安装说明、许可、依赖与访问需求。若升级上游版本，记录新 commit 及能力差异，不静默改成浮动最新版本。
- 网页读取失败后已通过 Git shallow clone 获取上游，完成源码能力清单。上游只声明测试 macOS Herdr 0.1.9–0.1.12，Windows / Linux 未测试；不能据源码核对宣称 Windows App / WSL 可用。
- 先验证现有 mod 在 Windows App / WSL 工作区的加载、路径与 Git 执行，再选择最小入口或适配。固定 props.folder 在本版本强制 on:null；远端路由应先使用上游自动跟随 active space.machine 的方式验证，不把 WSL 路径直接当 Windows 本地目录。未证明缺口前不修改 Herdr App/Core。
- 常见的左 shell / 右 Agent 不构成 Git 区域固定左右位置的限制；不预设必须永久占据第三栏或新建一个 layout。上游已有 theme() 语义颜色和 ANSI lanes。用户于 2026-11-12 试用全布局 Dark Modern 后认为太灰，改为 GitGraph 独立 Dark Modern，终端与侧栏保持 Campbell。以最小 `content.props.theme` 适配选择图的调色板，不移植 VS Code 插件 CSS 或重写标签样式。
- 若兼容性或能力缺口超过一个可交付项能承担的适配范围，保留证据，更新规格并另拆任务；不能只凭 headless check 宣称功能可用。
- 新增 mods / layout 的 chezmoi 管理范围必须逐项枚举，并同步管理文档；不扩大为递归收录整个 App home。
- 上游现有 Git 写操作保留与否不是本项新增需求。验收查看功能使用可丢弃仓库，不在用户真实仓库调用写操作。确认读到正确 machine / repo 不等于新增专用身份栏；保留上游已有显示即可。
- 切换状态、焦点和位置恢复没有已确认承诺，后续实际验证后再决定；若影响本项可用性，应在交付说明中形成明确结论。

## Testing Decisions

主要验证边界为“当前 machine / folder → mod 内可见的正确 Git 信息”。检查对象是展示结果及实际项目身份，不以导入成功代替 UI 功能通过。

| 编号 | 完成标准 | 验证方式 |
|---|---|---|
| G-A01 | 来源版本及运行依赖可追溯，安装版能加载 mod；错误可观察。 | 固定版本、记录依赖、执行 App check，并打开实际 pane |
| G-A02 | 在与用户使用方式一致的 WSL machine 中，能识别测试仓库并正确显示提交和分支关系。 | 在可丢弃仓库创建已知分支 / 提交，核对展示与 git 输出 |
| G-A03 | 固定上游版本的实际查看能力表与交付范围一致，纳入范围的能力在目标环境可用；不存在的上游功能未被虚构为本地承诺。 | Agent 对照源码能力表选择已知提交 / 文件，核对 UI 与 git；中文或含空格路径按环境覆盖 |
| G-A04 | CLI 改变测试仓库后，使用规定刷新方式能得到新结果。 | 通过 CLI 创建测试提交并刷新，不依赖 mod 写操作 |
| G-A05 | 最终入口可重开，GitGraph 与终端使用已确认的独立配色，其他布局 Campbell 配色和已有配置未被意外覆盖；布局和焦点相关限制记录清楚。 | 实际 UI 查看、配置差异及恢复验证 |
| G-A06 | 新增管理目标逐项列出，Windows 渲染及 verify 通过；缓存、App 状态、认证和上游内置文件未被收录。 | managed 清单、diff / verify 与 Git diff 审核 |
| G-A07 | 本地定制有来源对照，提供更新与卸载步骤；不把尚未验证能力标成完成。 | 审查维护说明和测试记录 |

GitGraph 的真实 GUI 验收覆盖机器 / 项目识别，以及固定上游版本中纳入交付的查看能力；图、详情和 diff 是否纳入，以源码能力表为准。已有能力不重写测试框架；如果本地适配增加路径转换或命令逻辑，则在该公开行为边界补有意义的回归测试。

## Out of Scope

完整 Git GUI 替代、PR / MR 服务接入、插件市场或通用插件管理器、独立 Editor、跨平台一次部署以及 Herdr App/Core 源码改造。非 Windows 平台差异可在后续通过 chezmoi 平台条件扩展，本项不提前部署。

## Further Notes

### Workflow and prerequisites

用户不 review 规格。Agent 自行核实社区实现并决定最小必要适配，不要求用户批准人为拟定的功能菜单；只有实际能力不能满足目标、必须扩大范围或存在个人体验取舍时，再向用户说明具体问题。

执行入口：[H-02 工作包](issues/01-gitgraph.md)。

Windows apply 已按用户决定开放，当前部署边界统一见[项目规格](../herdr-app/spec.md#further-notes)；具体改动按本项范围实施并先审查 diff。

### Sources

- [需求及用户决定](../herdr-app/spec.md)
- [Windows 配置管理边界](../herdr-app/history/2026-11-07-herdr-theme-windows-management.md)
- [社区 GitGraph 仓库](https://github.com/rabeeh-ta/herdr-git-graph)：复用来源。
- [固定 commit 源码能力报告](../../docs/references/2026-11-08-herdr-gitgraph-upstream-capabilities.md)：含逐项 immutable GitHub 源码行号链接、依赖、许可与兼容性证据。
- [交付 WBS](../herdr-app/plan.md)

实施中的必要适配：上游已提交文件列表使用非 NUL 输出，中文 / 控制字符路径会被 Git 转义，导致 diff 查询空白。实际复现后仅修改 git.js / graph.js 的记录分隔方式；补丁、回归与准确验收状态见 [实施记录](history/2026-11-09-implementation.md)。

2026-11-12 用户确认的主题增量及验证见 [Dark Modern 记录](history/2026-11-12-dark-modern.md)，Microsoft 固定来源见 [主题来源](dark-modern-source.json)。这不替代原 G-A03 的详情 / diff 等交互验收。

2026-11-12 用户批准沿用 Alt＋方向键在图与相邻终端之间切换焦点；不另加绑定，不改变普通方向键或 Escape 的现有行为。通过 mod focusable / nextCommand 接入宿主导航，见 [导航记录](history/2026-11-12-pane-navigation.md)。

用户随后确认焦点应支持实际键盘浏览：提交用 ↑↓ 选择、Enter 进入文件 / diff、Esc 逐层返回。新增高亮和滚动跟随，保留 Alt 等宿主组合键。只覆盖当前单仓库查看路径，Manygit 列表 / 分支选择器及 Git 写操作不扩展。见 [键盘浏览记录](history/2026-11-12-keyboard-browsing.md)。

### 2026-11-13：tab 内 mod pane 与普通分屏（历史讨论；当前以按需临时查看为准）

本节记录新增需求，不代表现有部署已迁移，也不关闭原交互验收项。当前部署仍把 GitGraph 放在 layout 固定区域。

已确认的目标：

- GitGraph 绑定到 tab，与终端共同组成该 tab 的 pane 布局；切换 tab 后显示各自的组合。
- GitGraph 应与终端共用方向焦点、上下左右交换位置、最大化和关闭等 pane 操作。
- 普通分屏始终创建默认 shell，即使当前焦点在 GitGraph；不复制 GitGraph，不在每次分屏时弹出类型选择。
- 分屏切开当前聚焦 pane 的区域，包括 GitGraph 占据的区域。
- 分屏完成后，焦点立即移到新创建的 pane。
- 从 GitGraph 分屏时，新 shell 从图当前显示的仓库根目录开始；从终端分屏时仍跟随该终端的当前目录。这是目标行为，原生接口是否满足尚待验证。
- GitGraph 由用户主动加入当前 tab；切换 layout 不自动创建 GitGraph。用户选择主动添加后指出当前找不到对应的新建入口，此入口需要纳入后续设计。

待澄清：

- GitGraph 加入 tab 的具体可见入口；不能把底层有 `pane.split` 当作已有专用命令。
- 用户要求先研究命令面板新增命令的约束，再决定入口设计；尚未确认选择命令面板或按钮。

技术事实与验证边界：安装版扩展指南提供 `pane.split {direction, mod, props}` 和 mod tab 入口，说明 mod pane 可随 tab 保存并支持分屏、zoom 和关闭。当前快捷键的普通 split 不传 mod，创建终端。现有 layout 固定区域不在 tab 的 pane 树中，不能据其 swap / zoom 限制判断原生 mod pane 的能力。原生 GitGraph pane 的真实 WSL 仓库识别、焦点、swap、zoom、分屏目录和 tab 切换仍需隔离验证；本节不宣称通过，也不预设必须修改 App/Core。

命令面板调研基线为本机实际安装的 0.1.15，而非本地旧源码版本。内置面板不提供 mod 贡献命令的公开接口；可另建个人命令面板 mod 并修改其快捷键入口，但这不替换原生 `app.palette` 的其他调用。修改内置面板文件不能作为持久方案，因为启动时会重建内部 frame 文件。详见[命令面板扩展约束](../../docs/references/2026-11-13-herdr-command-palette-extensibility.md)。源码路径分析不等于已完成 GUI 原型；用户尚未选择具体入口实现方案。

### 2026-11-14：按需临时查看（用户已选择 B）

用户补充实际工作流：日常保持左 Shell、右 Agent，需要看 Git 历史时在 Shell 运行 `git log --graph --all`；希望有更易读的 GUI，但不长期固定在 layout，也不增加长期占位的 pane。此前围绕“新建永久 GitGraph pane”讨论的入口与分屏，不作为当前已经决定的实施方案。

用户调用 prototype 比较两种候选：A 为工作区临时浮层，关闭后恢复原双栏；B 为左侧 Shell 区域临时切换到 GitGraph，右侧 Agent 继续可操作，返回后 Shell 会话仍在。两者都要求保留原工作现场。`gg` 是原型中的候选启动交互，尚未作为真实命令安装。

浏览器原型保存在独立分支 `prototype/herdr-gitgraph-on-demand`，提交 `38e6dd5`，文件路径 `.scratch/herdr-app-gitgraph/prototype/`。该分支从 `acea782` 分出，仅保留原型与说明，不合入正式配置。上下文和验证边界见 [H-02 工单](issues/01-gitgraph.md#comments)。原型使用示例数据，只回答交互选择，不证明 Herdr 支持某种原生实现；用户试用选择后再验证可行性。

用户试用后明确选择 **B**：GitGraph 临时使用原 Shell pane 的区域，右侧 Agent 保持可操作；关闭查看器后恢复原 Shell 会话，不新增长期占位的 pane，也不终止或重建原终端。原型分支后续提交 `b56a999` 保存该选择，并将无 URL 参数时的默认方案设为 B；A 保留作对照。选择确认的是交互方向，未把浏览器中的状态模拟等同于原生 Herdr 验证，也未选定真实 `gg` 命令的跨 WSL / Windows 启动实现。

原生接口调查见[临时 pane 内容边界](../../docs/references/2026-11-14-herdr-temporary-pane-content.md)。当前安装版仍为 0.1.15；`terminal.show` 仅临时显示另一个终端，现有 overlay 不提供 pane 锚定与尺寸跟随，`layout.set` 也不改 tab 的 pane 内容。尚未找到完整满足 B 的现成接口。后续最小宿主改造方向是在原 pane 矩形内临时显示 mod、保留原持久内容和 TerminalView，关闭恢复；该方向尚未实施，也未确定接口名称。宿主源码工作应在 Herdr 源码项目进行，配置和个人 mod 仍由 chezmoi 管理；不在本轮直接以 layout 绕过或部署近似浮窗代替 B。

用户随后提出关闭回调方案。已核实 mod 有 `async close(cx)`，可研究 `terminal.park` 保留原 Shell 进程、关闭 GitGraph 时 `terminal.keep` 挂回同一终端的组合；当前仅确认这些原语存在，异步顺序、位置比例和关闭上下文保护均未实机验证。下一步优先用一次性终端核实该组合，不将缺少原生替换接口直接等同于必须改 Rust。详见上述报告补充节。

用户授权的一次性原生验证已完成，见[实验记录](history/2026-11-14-native-restore-probe.md)。配置 / mod 组合在等分双栏中恢复了同一 Shell 进程、变量、cwd、左右顺序和尺寸，无需修改 App。实验发现 close 可读到删除前旧快照而误恢复；延后到宿主更新后判断的版本最后一轮通过正常恢复与整 tab 关闭保护，但还不能承诺异常退出、慢连接、多层或非等分布局以及完整视图状态。产物在原型分支 `35cdb88`，未作为日常配置安装；此前“必须新增宿主能力”不作为该目标的既定结论。

### 收尾评估：高频 replace / resume 是否值得维护自用 App 分支

用户要求最终收尾必须根据实际验收效果，针对后续频繁“临时替换 pane 内容、结束后恢复”的使用场景，明确建议是否维护自用 Herdr App 分支；不能只以一次原型正常流程跑通作为结论，也不在此直接创建源码分支或部署自用 App。

评估依据：会话与视图状态（进程、输入、滚动、选择、焦点、布局比例）的实际保留程度；关闭 pane / tab、切换 tab、慢连接与异常退出下的恢复行为；配置方案是否依赖固定等待和清理时限；扩展到多个 mod 后是否重复维护恢复流程。与这些成本对比自用 App 的构建、安装和跟进上游成本。

目前判断仅为初步建议：单一低频 GitGraph 可以继续试验配置组合；若 replace / resume 成为多个工具共用的高频基础交互，倾向用少量宿主改动提供统一生命周期与显示能力。最终结论需列明已验收事实、未验证边界及两条路线的维护代价，不把配置可行性直接等同于长期适合，也不把自用分支当作本轮已经决定实施的方案。
