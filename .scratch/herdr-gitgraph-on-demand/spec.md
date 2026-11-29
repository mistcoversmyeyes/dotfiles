# GitGraph 工作区固定浮窗

Spec status: Deprecated

后续行为见 [GitGraph 浏览视图规格](../herdr-gitgraph-tab/spec.md)。下文保留固定浮窗首次交付的设计。

在 Herdr WSL Shell 运行 `gg`（也可用 `herdr-gitgraph`），以调用 Shell 所在的仓库和 machine 打开固定居中的 GitGraph 对话框。尺寸沿用试用浮窗的 1000 × 700（Herdr 布局单位）。浮窗固定在工作区上方，显示期间接收键盘输入。底下的 Shell 和 Agent 保留各自的 pane 和会话。

在 Herdr 之外调用时，命令向标准错误输出提示并返回非零状态。在 Herdr 内的非 Git 目录运行时提示进入仓库。在浮窗已经打开时从 Shell 再调用，会重新打开调用者所在仓库的图。后续扩展见 [OD-04：按终端环境选择 gg 的提交图查看方式](issues/04-gg-terminal-routing.md)。

用 ↑↓ 和 Enter 浏览。Esc 从 diff 退回文件、提交列表，最后关闭。按 q、点右上角关闭或点遮罩可直接退出，继续使用原工作区。浮窗使用 Dark Modern 配色。

本次选择最初的方案 A。此前的 [Shell 替换规格](shell-replacement-spec.md) 与恢复工单保留为历史记录。
