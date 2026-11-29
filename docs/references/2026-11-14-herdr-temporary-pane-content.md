# Herdr 临时 pane 内容：方案 B 的接口边界

日期：2026-11-14。用户已选择 B：左侧 Shell 区域临时显示 GitGraph，右侧 Agent 保持可操作，关闭后恢复原 Shell 终端和输入现场。原型分支为 `prototype/herdr-gitgraph-on-demand@38e6dd5`；本报告只判断现有接口，不将原型选择解释为源码实施授权。

## 结论

**安装版 0.1.15 没有单步完成 B 的 pane 临时 mod 覆盖接口，但后续实机实验已经证明 park / close / keep / swap 组合可以完成基本等分双栏流程，不必先修改 App。** 该组合保留同一 Shell 进程，重建 pane 和客户端视图；完整视图状态与异常恢复尚未验收。见[实机实验与失败边界](../../.scratch/herdr-app-gitgraph/history/2026-11-14-native-restore-probe.md)。

若要求保留原 Shell 的同一 TerminalView 并原位绘制 mod，宿主显示层仍是一个可选改造方向，不需要重建整个 layout；该宿主方案未实施。[现有命令表](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/commands.rs#L30-L83)、[终端与 mod 分开渲染](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L4114-L4143)、[终端视图保留](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L1411-L1425)

## 已确认接口

| 候选通道 | 源码确认的行为 | 对 B 的结论 |
| --- | --- | --- |
| `terminal.show {terminal, pane}` | 只接受存在于 live 集合的终端地址；替身有自己的 pane 时，跳转到其 pane；无自有 pane 时才放入 `swapped`；省略 terminal 清除替身 | 这是终端替身机制，不接受 mod/props，不能直接放 GitGraph |
| `openOverlay({kind:"dialog"})` | 整窗遮罩并占用键盘；`modal:false` 仅允许点外侧关闭，仍是 dialog | 不能保持右侧 Agent 独立操作 |
| `openOverlay({kind:"popup"})` | 保持弹出层键盘上下文；全窗外侧点击用于关闭 | 不是持续的 pane 局部内容 |
| `openOverlay({kind:"window"})` | 无整窗遮罩；打开时本身不抢键盘，mod 可自行聚焦；窗口之外可继续交互 | 可做浮动图窗口，但没有 pane 锚定、裁剪和随 pane 调整尺寸的接口，不能据此声称已经实现 B |
| `layout.set` | 替换/写回 `self.chrome` 与当前 layout 文件；内置 layout 只准更改支持的 click/look 字段 | 不是替换活动 tab 的 `root` 或某个内部 pane 内容的命令 |
| `pane.split {mod, props}` | 新建旁边的 mod pane | 可显示 GitGraph，但会改变分屏结构，不是 B 的原区域替换 |

依据：[terminal.show 完整分支](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L3166-L3186)、[OverlayKind 键盘语义](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L290-L304)、[dialog/popup 整窗绘制](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L4335-L4402)、[layout.set](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L3255-L3289)、[split mod 分支](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L3010-L3021)。

### overlay 能覆盖左区，但不能原生绑定左 pane

实装 [OverlaySpec](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:339) 只有 pointer / `{x,y}` 定位以及 px / 全窗口比例的宽高，没有 `pane`、节点锚点或目标边界字段；宿主按 viewport 计算宽高。实装 [PaneInfo](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:185) 也不暴露 pane bounds。内部确实采集 pane bounds 用于导航等行为，但不是 mod API。[overlay 坐标解析](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L3598-L3614)、[按 viewport 计算尺寸](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L4348-L4368)、[内部边界记录](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L4051-L4053)

固定坐标 window 可用于进一步试验“左侧浮动覆盖、右侧可点”的交互，但窗口缩放、分屏拖动、换 tab、zoom、边栏变化都缺少原生绑定保证。它是近似浮窗方案，不是已支持的 pane 临时内容机制。`modal:false` 也不是让 dialog 变成这种非模态浮窗的开关；应区分 `kind:"window"` 与 dialog 的 modal 属性。[实装 API 说明](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:347)

### 自定义 mod 不能直接把原 terminal 当子 View 再切成自己

安装版说明中的“在 block 中显示 live terminal”，对应 layout / overlay 的 `{terminal:"t7"}` 内容块；终端视图由宿主 `render_block` 分支绘制，mod 则走 `render_slot`。本次检查 `herdr.d.ts` 与 `gpui-kit.d.ts`，未发现把现有终端实体嵌入任意 mod render 的公开组件/函数。不能仅据“支持 terminal block”推导出“个人 mod 可接管原 pane 并在终端与图之间切换”。[内容类型](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/layout.rs#L9-L31)、[宿主绘制](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L4114-L4143)、[overlay 的 layout 内容接口](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:343)

个人 layout 技术上可编排终端块与 mod/stack，但这会把内容编排转移到 chrome，并引入与现有 tab pane、聚焦和布局同步的适配，不是一个局部临时替换接口。本报告不推荐为了避免宿主修改而展开此方向。[layout 与 tab 内容边界](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/layout.rs#L12-L30)、[chrome 与 tab 分开收集显示内容](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L1180-L1217)

## 可选的宿主方案（未实施）

建议讨论一个**按 pane ID 保存临时 mod 内容的窗口本地显示层**，可借鉴 `terminal.show` 的覆盖映射，但不修改原 pane 的持久 Content，不 park/kill 原终端，也不新建 Shell。显示时在该 pane 原矩形内绘制 mod；关闭时清除映射，继续绘制原 TerminalView。右侧 pane 仍按原路径绘制和处理输入。接口名称尚未设计，不能把它写成现有 `pane.show` 等已支持命令。

现有 `sync` 会保持各 tab 的终端附着，并在相同 slot/address 时复用现有 Term；这支持“隐藏显示而保留终端实体”的实现方向。但保留进程不等于已经证明选择区、滚动、输入法预编辑、焦点等完整输入现场都能恢复，因此后续需以这些状态验收。应同时定义切 tab/zoom、pane 被关闭或终端退出时的临时层清理规则。[保留机制](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L1391-L1425)、[当前替身清理](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L1393-L1398)

初始只读调查未找到直接完整满足 B 的单步通道。后续由用户提出的关闭回调组合路径已做实机验证，见下一节及其后续记录；浮动 window 和单独新增 split 不是全部配置路径。

### 补充：关闭回调与停放 / 重新挂回终端的组合路径（待验证）

用户进一步提出“关闭 GitGraph 时通过回调恢复 Shell”。安装版明确提供导出 View 的 `async close(cx)`：pane、tab、layout slot、overlay 删除或 App 退出时调用；隐藏与切换到非活动 tab 不调用。清理预算为 250 ms，崩溃或强制终止不保证执行；App 退出时多数普通命令也不保证执行。因此不能将关闭回调当作所有删除场景都可靠执行的事务。[安装版关闭约定](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:910)、[API 注释](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:393)

另一条需验证的配置 / mod 路径是：记住原 terminal 地址和 tab / 相邻 pane，创建 GitGraph pane，再用 `terminal.park` 移除 Shell pane但让同一 Shell 进程继续运行；正常关闭 GitGraph 时用 `terminal.keep` 重新为原 terminal 建立 pane，并尝试恢复位置与比例。`keep` 创建的是新 pane ID，且依赖当前聚焦的目标；`park/keep` 都在后台完成，命令返回不等于结构已经改变。[keep / park](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L2577-L2630)、[完成后的 pane 修改](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L2652-L2675)

这条组合路径不要求先添加 Rust 命令，但尚未实机证明 B。它保留终端进程，不能据此承诺保留同一 TerminalView、滚动与选择状态；必须验证异步先后顺序、位置比例、切 tab / 整个 tab 关闭 / App 退出时防止错误恢复，以及中途失败时找回原 terminal。应先用一次性终端做最小实验，再决定能否采用；本报告关于缺少“原生原位替换接口”的结论不能被扩大成“所有配置组合都必然不可行”。

**后续结果：** 用户授权后已执行一次性原生实验，基本双栏恢复可行；同时复现旧快照导致的整 tab 关闭误恢复。延后判断的版本最后一轮正常路径与 tab 关闭保护通过，但没有普遍可靠性承诺。原型源码在 `prototype/herdr-gitgraph-on-demand@35cdb88`；原始失败与成功均保留，详见[实验记录](../../.scratch/herdr-app-gitgraph/history/2026-11-14-native-restore-probe.md)。上段“尚未实机证明”属于实验前判断。

## 证据与验证边界

根端本轮确认实装仍为 **herdr-app 0.1.15**。使用安装版 AGENTS.md、herdr.d.ts 和上一轮下载到 `/tmp` 的官方 v0.1.15 源码；固定提交为 `9950887361af3ba218b9ce7a347cb8ec7b66c71d`，不使用新 master 推测安装版能力。本轮也只读访问官方固定版本 API 声明。

初始只读调查仅判断代码路径与公开接口，没有调用 pane/overlay 修改命令、创建 mod 或编辑运行配置。后续实验按用户单独授权进行，见上述记录；原有日常配置未改，不将一次性实验等同于完整交互或异常恢复验收。
