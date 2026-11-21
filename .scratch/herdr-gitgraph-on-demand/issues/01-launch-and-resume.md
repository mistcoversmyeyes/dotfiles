# 01：实现启动与正常返回闭环

Status: wontfix
Blocked by: None
Spec: [GitGraph 按需查看与 Shell 恢复](../spec.md)

**What to build:** 提供可以从当前 WSL Shell 发起的真实启动入口。GitGraph 临时使用该 Shell 的区域，旁边工作终端保留；正常返回后恢复同一 Shell 会话和焦点。首个切片在隔离的并排等分双栏中完整演示，产物是后续可以完善和交付的实现，不是再次手动创建一次性 GitGraph 副本的操作说明。

## Acceptance criteria

- [ ] 从真实调用 Shell 执行一个明确的入口即可完成打开，不要求用户复制底层 App 参数；优先评估演示过的 `gg` 名称，但先检查命令 / alias 冲突，不覆盖已有同名入口。
- [ ] 明确识别调用者的 machine、space、tab、terminal 和 cwd；在一次性 WSL 仓库显示可核对的真实提交，不能用“此刻恰好聚焦的 pane”或第一个终端替代调用者身份。
- [ ] 在本票支持的左 Shell / 右工作终端等分双栏中，Graph 稳定显示时只临时使用原 Shell 区域，不强制切换固定 GitGraph layout，不长期增加第三栏，也不以整窗遮罩代替方案 B。
- [ ] 至少一个明确返回入口完成同一 Shell 的恢复：terminal 地址、Shell 自报 PID、已知进程变量、cwd、左右顺序和焦点可核对，原 keep 策略不被静默改变；旁边终端身份不变。
- [ ] 沿用现有 GitGraph 的 Dark Modern 配色、提交 / 文件 / diff 查看及已有路径修复，终端与原布局保持 Campbell；不新增 Git 写操作或重写全局快捷键。
- [ ] 使用公开 App / core / mod 边界完成隔离的端到端检查，并保存实际打开与返回步骤、已知值对照和结果；不以导入或编译成功替代运行验收。
- [ ] 代码以可维护的实现交付，保留来源与许可；原型的模拟 UI、测试 space 创建和实验清理逻辑不成为日常功能代码。

## Scope and verification

本票覆盖规格 OD-A01、OD-A02 / OD-A03 的正向隔离流程、OD-A04 的初始等分布局，以及 OD-A08 的相关回归；不把这些编号全部标为最终完成。错误关闭 / 失败恢复由 02 完善，右左与非等分双栏、真实 Agent 交互和正式部署由 03 完成。

本票允许在隔离会话中安装和验证必要的临时目标，但完成后不把已知尚未可靠处理的恢复路径接入日常 Shell。普通用户配置、认证和运行状态边界按规格执行；不修改 SSH wrapper，不修改 Herdr App / core 源码，不以原型提交直接冒充产品实现。

## Context

- 规格是需求的单一正文；先阅读其整个范围和验收条件。
- [原生实验记录](../../herdr-app-gitgraph/history/2026-11-14-native-restore-probe.md)包含同进程恢复、位置修复和失败证据。
- 原型主证据为 `prototype/herdr-gitgraph-on-demand@35cdb88`；其计时和生命周期逻辑仅作实验参考，不是最终恢复协议。
- 一个执行 session、一个独立 topic branch / worktree 完成本票。旧 GitGraph 适配票未完成的人工查看验收不自动阻塞本票；不得改写或关闭旧票。

## Comments

- 2026-11-15：用户已确认三票粒度与串行依赖，按 to-tickets 发布；尚未领取或实施。

原 Shell 替换路线已由[工作区固定浮窗](../spec.md)取代。
