# 原生实验：关闭 GitGraph 后恢复原 Shell

日期：2026-11-14。用户授权先做验证；本轮是一次性可行性实验，不是日常功能部署。

## 结论

**配置 / 个人 mod 组合可以实现 B 的基本双栏流程，不必先修改 Herdr App。** 在 Windows Herdr 0.1.15 连接 desktop-home-wsl 的一次性等分双栏中，真实 GitGraph 替代左侧显示、原 Shell park 后继续运行；正常关闭 GitGraph 的回调执行 keep、等待异步完成、swap 后，原终端和左右顺序恢复。

原生接口确实没有单步“pane 内容替换”，但不能据此推导组合路径不成立。原型恢复的是同一终端进程，同时建立了新的 pane / 客户端视图；不等于保留全部视图状态。

## 实测结果

| 检查 | 结果与边界 |
|---|---|
| 真实 GitGraph 显示一次性 WSL 仓库 | 截图显示 main 分支与 Disposable probe 提交；不是 HTML 模拟 |
| Shell 会话保留 | 同一 terminal 地址；Shell 自报 PID、进程变量、cwd 前后一致 |
| 右侧工作区域 | 由一次性 zsh 代替 Agent；原终端 PID、位置和尺寸不变，未用真实 Agent 输入作为验收 |
| 自动位置恢复 | 在 close 内等待 keep 完成再 swap，原左 / 右顺序恢复；最后一轮无需外部追加交换 |
| 终端尺寸 | 最后一轮两侧均为 94×48，恢复后相同；不代表任意非等分 / 嵌套布局 |
| 回调生命周期 | 最后一轮正常恢复代码记录约 65ms（不含最终日志写入及后续帧呈现），低于本机 250ms 清理预算；不是延迟上限承诺 |
| 整个 tab 关闭 | 旧写法曾误读删除前快照，触发错误恢复，断言失败；延后到宿主更新后再检查，最后一轮 tab/anchor 均不存在，未请求恢复 |
| 清理与配置保护 | 临时 mod、space 已移除，一次性终端结束；原 tab / pane / layout 焦点恢复，原有 43 个受管理目标哈希不变 |

## 失败证据与修正

run-1 仅 close → keep，进程保留但返回右侧；外部 swap 对照证明顺序可修复。run-2 把异步等待和 swap 放入 close 回调，恢复顺序成立；当时控制脚本无条件多做一次外部对照 swap，已修正为仅在需要时执行，不将该对照后的反转误判成回调结果。

run-3 正常恢复成立，但整 tab 关闭时回调仍读到旧 tab / anchor / source 快照，错误请求 keep，把该轮已停放的终端挂到了前一个实验 space。断言真实失败；随后仅清理本次创建的终端和 space，未侵入日常 space。这个失败不能省略，也说明仅“查一下 tab 是否存在”不够。

run-4 把恢复决定延后 20ms，使用新回调上下文。正常恢复和 tab 关闭保护本轮均通过：tab 关闭后 source 仍存活，但 tab / anchor 已不存在，因此不请求恢复。这一时间选择只证明本机该次实验有效，不能当成其他网络或负载下的同步保证。

## 产物与后续边界

- 实验源码和运行说明在 `prototype/herdr-gitgraph-on-demand@35cdb88`，路径 `.scratch/herdr-app-gitgraph/prototype/native-restore/`。可用 `git show prototype/herdr-gitgraph-on-demand:.scratch/herdr-app-gitgraph/prototype/native-restore/README.md` 阅读。
- 原始输出、截图、每轮实际 main.js（后续轮次）、trace 和清理记录保留在功能 worktree 的忽略目录 `.worktrees/gitgraph-validation/restore-probe/run-{1,2,3,4}/`，不作为配置部署。
- 未安装 `gg`，未改已有 GitGraph、快捷键、主题或 layout；未执行 App 退出、崩溃、慢 SSH、关闭与 keep 交错、非等分 / 嵌套布局、输入法预编辑、滚动 / 选择和未回车命令恢复验收。
- 后续可沿配置 / mod 路线完善，但必须处理恢复上下文和失败找回；当前原型不直接当作生产恢复机制。
