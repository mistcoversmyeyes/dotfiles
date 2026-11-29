# Herdr GitGraph 按需查看与 Shell 恢复

Spec status: Deprecated
Updated: 2026-11-14

Shell 替换与恢复方案已停止，本文保留原设计和验证边界。当前 `gg` 行为见[固定浮窗规格](spec.md)，后续开发见[GitGraph 浏览视图规格](../herdr-gitgraph-tab/spec.md)。

## Problem Statement

用户的日常工作现场是 Shell 与 Agent 并排：通常左 Shell、右 Agent，也会交换左右。在 Shell 中运行 `git log --graph --all` 可以临时查看历史，但可读性不及 GUI。现有 GitGraph 集成长期占据 layout 的固定区域，不参与 tab 内完整的 pane 操作；单纯增加第三个 pane 也会压缩工作空间。

用户希望按需借用 Shell 所占区域查看 GUI 提交图，查看时继续与旁边的 Agent 对话，结束后回到原 Shell。浏览器原型比较工作区浮层与原区域临时切换后，用户明确选择后者，即方案 B。后续还可能频繁在其他工具中使用相同的 replace / resume 交互，需要在交付收尾判断配置方案能否长期承担这一职责。

目前已完成一次性可行性实验，尚未安装日常启动命令、替换现有配置或验收完整异常恢复。原型跑通不等于用户现在已有可用入口。

## Solution

交付 Windows Herdr App 连接 WSL 项目的 GitGraph 按需查看流程：用户从当前 Shell 发起查看，GitGraph 临时使用该 Shell 的工作区域，邻近 Agent 保持运行和可操作；用户返回或正常关闭 GitGraph 后，恢复同一个 Shell 会话及受支持布局。

优先沿已验证的配置 / 个人 mod 组合路线完成日常可用交付。启动、显示、恢复、失败找回和维护说明一起交付，不能只提供一次性实验脚本或让用户反复输入底层 App 命令。首轮以同一 tab 中并排的 Shell / Agent 双栏为明确支持范围，位置按调用者识别，不硬编码为左侧；等分与非等分比例分别验收。其他结构必须在进入临时替换前判断并说明支持边界，不能破坏现有工作现场。

最终交付包含高频 replace / resume 的维护结论：继续维护配置组合，还是在自用 Herdr App 分支实现宿主通用能力。结论依据验收证据，不预设本轮必须改源码或必须避免改源码。

## User Stories

1. As a developer using Herdr on Windows, I want to open GitGraph from my current WSL Shell, so that I can inspect history without switching applications.
2. As a developer inspecting a repository, I want the graph to use the calling Shell's machine and directory, so that I do not inspect a different project by accident.
3. As a developer working with an Agent, I want GitGraph to temporarily use the Shell region, so that the Agent region keeps its available space.
4. As a developer arranging my workspace, I want the calling Shell to be identified independently of left or right placement, so that swapping the two columns does not break the workflow.
5. As a developer discussing a change, I want the neighboring Agent to remain interactive while the graph is open, so that I can inspect and discuss commits together.
6. As a Git history reader, I want to keep the existing commit, file and diff browsing behavior, so that temporary viewing does not remove capabilities I already use.
7. As a keyboard user, I want the graph to receive focus when opened and the Shell to receive focus when resumed, so that I can continue without searching for the active region.
8. As a keyboard user, I want to retain the established directional navigation and inner Escape behavior, so that viewing and returning fit my current habits.
9. As a Shell user, I want to return to the same terminal process, variables and working directory, so that the viewing operation does not restart my session.
10. As a workspace user, I want the original column order and proportions restored, so that a temporary inspection does not rearrange my work.
11. As a frequent viewer, I want repeated open and return operations to avoid duplicate viewers or duplicate Shell panes, so that the workspace stays predictable.
12. As a user closing a viewer, I want normal return and supported pane-close actions to restore my Shell, so that I do not need a separate repair command after every inspection.
13. As a user closing an entire tab, I want that action to remain a closure, so that cleanup does not recreate terminals in another tab or space.
14. As a user navigating between projects, I want restoration tied to the original context, so that a focus change does not redirect it to an unrelated workspace.
15. As a user encountering a failed open, I want my original Shell left available, so that a loading error cannot strand my session.
16. As a user encountering a failed return, I want a clear way to recover the original running terminal, so that I do not have to start a replacement Shell.
17. As a user reopening or quitting the App, I want the limits of automatic recovery explained and verified, so that I know which state can actually be recovered.
18. As a reader using independent colors, I want GitGraph to retain Dark Modern and terminals to retain Campbell, so that the temporary view remains comfortable to read.
19. As a user sharing a keyboard with terminal applications, I want existing global shortcuts preserved, so that GitGraph does not intercept Codex or zsh bindings.
20. As a configuration owner, I want reviewed personal files managed through Windows chezmoi, so that I can reproduce the feature without tracking live sessions or authentication.
21. As a user adopting the feature, I want an exact everyday opening and return procedure, so that the delivered behavior is accessible without experiment instructions.
22. As a maintainer upgrading Herdr, I want compatibility and uninstall steps with preserved source provenance, so that the feature remains maintainable.
23. As a user expecting frequent replace and resume operations, I want a recommendation grounded in state preservation, failure behavior and maintenance cost, so that I can decide whether a custom App branch is worthwhile.

## Implementation Decisions

### Confirmed behavior and boundaries

- 当前方案为 B：临时使用调用 Shell 的区域，邻近 Agent 保持可操作；不交付长期占位的 layout 面板，不以整窗模态遮罩作为等效替代。
- 临时查看绑定到原 machine / space / tab / terminal 及目标区域的上下文，不依赖“此刻恰好聚焦的终端”猜测恢复目标。原终端与 pane 的身份必须区分：同一终端进程可以被重新挂到新的 pane。
- 起始支持范围是并排双栏，两侧都应能成为调用者；恢复双栏顺序和进入前比例。对尚不支持的嵌套布局，在改变会话之前明确拒绝或说明限制，不悄悄降级成新增常驻 pane 或浮窗。
- 提供日常启动与返回入口。Shell 中的短命令是已演示的入口方向，`gg` 是候选名称；实现前核实已有命令 / alias 冲突，不覆盖用户已有同名入口。命令名称属于交付说明的一部分，不能把原型中的 `gg` 当成已经安装。
- 命令面板新增预设不是本轮强制前提，不为入口问题先维护整套个人命令面板或编译自用 App。原有全局快捷键保持；不绑定 Ctrl+T，不重新引入 Alt+H/J/K/L。
- 沿用个人 GitGraph 的来源与许可、独立 Dark Modern 配色、已修复的文件路径处理和键盘浏览。终端 / 侧栏保持 Campbell。保留已有查看功能，不新增 Git 写操作，也不为本项删除上游已有动作。
- 原有普通分屏原则保留：默认创建 Shell，切开当前聚焦区域并把焦点移到新 pane；从 GitGraph 发起的 Shell 使用图所对应仓库的根目录。临时查看期间的结构变化需要单独验收；若超出本轮恢复范围，必须保护已有进程和用户新增 pane，不盲目恢复旧树或操作其他终端。

### Configuration-first lifecycle

- 实验已证明 park 原终端、显示 mod pane、关闭时 keep 原终端并调整位置的组合可以完成基本双栏流程。日常实现可以借鉴该组合，不能直接把实验代码当作产品恢复逻辑。
- 打开前记录必要上下文；只有 GitGraph 已正确创建且目标身份确认后，才能隐藏原 Shell。失败要保留原会话可达性，避免半完成转换。
- 返回必须重新确认原上下文仍有效，避免重复恢复、跨 machine 操作、把旧终端挂到新的活动 tab，或将用户主动关闭的 tab 重新创建。
- 原型已经复现回调读取旧快照的竞态。固定等待 20ms 后一次通过不是同步协议，也不能作为可靠性证明。异步完成、时限、重复调用和失败回滚需要明确处理；不能在生命周期结束后继续依赖已失效的上下文。
- 清理回调只有有限预算，崩溃时不保证执行。不得把它当作唯一恢复依据。正常返回应有完整闭环，超时 / 退出后若原终端仍存活，需要提供可理解且可操作的找回方式；已经结束的终端不得通过重开 Shell 冒充会话恢复。
- 保留或明确恢复原终端的运行 / keep 策略，不因停放动作静默改变长期保活行为。恢复元数据仅承担运行时职责，不将会话、terminal ID、缓存或运行状态纳入 chezmoi 管理。
- 重复启动应识别已有临时查看状态，避免同一原终端被多次 park、多个恢复任务相互覆盖或反复创建客户端 pane。
- 支持的返回动作必须覆盖明确的返回入口与既有 pane 关闭路径；保留图内提交 / 文件 / diff 的逐层返回语义，不把所有 Escape 都无条件解释为结束整个查看器。

### Ownership and delivery

- 配置、个人 mod 和启动辅助逻辑归本仓库的 Windows chezmoi 管理；仅部署经审查的相关目标，不扩大为整个 App home。
- 宿主 Rust / 打包代码变更仍归 Herdr 源码项目。本规格先推进配置路线；若验收暴露无法接受的限制，记录具体证据与最小宿主缺口，不能默默扩大为 App 源码改造。
- 产品代码需要重新实现并验证，不直接合并带模拟 UI、控制条、一次性空间创建或测试终端清理操作的原型代码。原型分支保留为主证据。
- 不在用户正在使用的 Shell / Agent 上做破坏性实验；实际 Agent 可操作性的验收应采用隔离会话或用户试用，并与以一次性 zsh 代替右侧区域的实验区别记录。

## Testing Decisions

### Main seam

主边界是完整用户流程：**从真实调用 Shell 发起查看 → 正确仓库的 GitGraph 占用原区域 → 邻近工作区仍可使用 → 返回同一 Shell**。这是用户选择 B 并授权原生验证时已经确定的边界，后续测试继续在这条链路观察结果。

不以内部回调次数、固定定时器、恰好相同的 pane ID 或导入 / 编译通过作为功能验收。使用真实 App / core 命令、一次性 WSL 仓库和带独立已知值的终端，核对展示、进程标记、布局和恢复结果。测试接口尽量复用现有 App / core / mod 公开边界，不为每个内部步骤各建一层测试入口。

### Required delivery acceptance

| 编号 | 必须观察到的行为 |
|---|---|
| OD-A01 | 存在实际可运行的日常启动入口，并给出准确的打开 / 返回步骤；用户无需创建临时 mod 或复制底层参数才能使用 |
| OD-A02 | 根据调用 Shell 的 machine / cwd 展示正确 WSL 仓库；两个项目或 machine 上下文不得串用，非 Git 目录或不可达目标清晰失败且保留 Shell |
| OD-A03 | 临时查看占用原 Shell 区域，邻近 Agent 继续运行并可交互；不长期新增 pane，不强制切换到固定 GitGraph layout |
| OD-A04 | 在支持的左右 / 右左双栏、等分 / 非等分比例中，正常返回恢复原终端地址、Shell PID、变量、cwd、焦点和布局；邻近终端身份及内容不被替换 |
| OD-A05 | 重复打开 / 返回和重复触发关闭不会增加重复终端或恢复到错误 tab；无累积的临时 pane / mod 实例 |
| OD-A06 | 支持的返回入口和 pane 关闭动作完成恢复；关闭整个 tab / space 不会因恢复任务而重新建立它们或污染其他上下文 |
| OD-A07 | 创建 / 停放 / 恢复失败或连接延迟时，不杀死原 Shell、不无界等待、不宣称恢复成功；原终端若仍存活，存在可执行的找回步骤 |
| OD-A08 | Dark Modern / Campbell 分区、路径处理与现有键盘浏览不回退；全局绑定与认证 / 状态边界未被意外改变 |
| OD-A09 | Windows 管理目标经过明确枚举，定向 diff / apply / verify；只提交预期改动，原型 / 日志 / 实时恢复元数据不部署为配置 |
| OD-A10 | 收尾给出高频 replace / resume 是否值得维护自用 App 分支的明确建议，依据以下兼容性结果与维护成本，而不是只依据正常路径通过 |

### Compatibility and closeout assessment

对切 tab、查看期间 swap / zoom / split、重排分屏、慢 SSH、关闭与 keep 交错、App 退出 / 重开、崩溃以及 shell 已退出的情况分别记录：自动支持、安全拒绝、可人工找回或仍有缺口。这些结果决定可公开承诺的范围；未测不能标为通过，禁止的跨上下文恢复不能以“已说明限制”代替修复。

输入中的命令、滚动位置、文本选择和输入法预编辑分开核实。保留进程是硬要求，保留同一客户端 TerminalView / 全部 UI 状态目前不是已经证明的能力；损失程度必须在交付和自用 App 分支建议中明确。无法安全满足必需验收时，不强行上线配置版本，应给出证据并说明需要的宿主能力。

### Prior art

- 原有真实 Git 仓库回归覆盖特殊文件路径和浏览行为，可复用其一次性仓库方法；对未改的 GitGraph 不重写整套测试。
- 浏览器原型用于确认空间安排与交互选择，不能替代 App 原生恢复验收。
- 原生 close / park / keep 实验提供正向流程、PID / 状态标记、布局检查和整 tab 关闭竞态的红色证据。保留其失败场景，以独立已知结果验证修复；不把实验的时序常量抄成测试预期。

## Out of Scope

- 现在就实现通用 pane 类型注册、宿主 replace / resume API、原生命令面板贡献机制或发行自用 App。
- Editor、其他 GUI 工具、插件市场、完整 Git GUI、PR / MR 或新增 Git 写操作。
- Linux / macOS App 同步部署、tmux、Windows / WSL 连接方案改造和 SSH wrapper 维护。
- 在首轮就承诺任意嵌套布局、所有改树过程或崩溃后的无损自动恢复；仍必须按本规格记录兼容性、保护原会话并提供明确支持范围。
- 合并 / 推送分支、清理历史 worktree、重写共享历史，以及吸收原 GitGraph 适配工单未完成的全部人工查看验收。

## Further Notes

### Status and scope ownership

本规格已根据现有讨论与原型选择整理，标为 ready-for-agent；无需再对同一需求做访谈或请用户 review 文档。技术事实由 Agent 核实，实现方式在既定目标与仓库边界内选择。需要个人体验取舍或扩大源码范围时，以具体效果 / 证据讨论。

本轮只发布规格，不自动拆票、实施、部署或把原型状态改为功能完成。后续实施仍遵循一个执行 session、一个独立 topic branch / worktree 完整交付的约定。

按需查看 / replace-resume 增量以本规格作为单一维护正文。旧 GitGraph 适配规格和工单继续保留既有交付、查看能力及历史证据，其未完成验收不因本规格发布而关闭，也不据此默认阻塞新的入口工作。

### Evidence and provenance

- [原 GitGraph 适配规格](../herdr-app-gitgraph/spec.md)与[原工单](../herdr-app-gitgraph/issues/01-gitgraph.md)：既有能力、来源、部署和历史需求。
- [命令面板扩展约束](../../docs/references/2026-11-13-herdr-command-palette-extensibility.md)：区分内置命令、mod 私有消息和可见面板条目；不把调用 API 当作已有用户入口。
- [临时 pane 内容接口调查](../../docs/references/2026-11-14-herdr-temporary-pane-content.md)：缺少单步替换不意味着配置组合必然不可行。
- [一次性原生实验](../herdr-app-gitgraph/history/2026-11-14-native-restore-probe.md)：Windows App 0.1.15，WSL 实测，成功与失败边界均保留。此版本是实验基线，实施前应核实实际安装版，不预先升级。
- 原型主证据保留在 `prototype/herdr-gitgraph-on-demand`：浏览器原型 `38e6dd5`，用户选择 B 的记录 `b56a999`，原生恢复实验 `35cdb88`。这些提交不是可直接投产的安装版本。

### Final maintenance recommendation

用户明确表示后续可能频繁使用 replace / resume。收尾需比较：状态损失、关闭 / 退出可靠性、布局适配、计时与恢复任务复杂度、多个 mod 重复实现的成本，以及自用 App 的构建 / 安装 / 跟进上游成本。

可行性实验后的初步倾向是：单一低频 GitGraph 可以先走配置路线，高频且跨多个工具的通用交互更可能值得少量宿主改动。该倾向不能代替最终验收结论，更不能被当作已决定维护、编译或部署自用 App 分支。
