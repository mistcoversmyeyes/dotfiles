# 02: 无可见 HWND 的精确 WezTerm PID 可永久阻止重启

Status: needs-triage
Type: task
Legacy ID: TD-2026-08-21-01
Blocked by: None
Source: `docs/exec-plans/tech-debt-tracker.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

> 由未解决技术债迁入；历史现场尚未重新验证，依赖关系需在分诊时复核，None 表示原记录未登记阻塞票。

## 原始记录

- **范围：** `herdr-open` 已启动或枚举到唯一、身份精确匹配的 `wezterm-gui.exe` PID，但该进程在 HWND registration deadline 后仍存活且始终没有可见的匹配 HWND。
- **风险与证据：** controller 会持续把该状态判为 `launching` 并禁止新 GUI；后续调用可反复超时，形成永久 veto。该路径由当前状态机可达，但最终只读快照中没有匹配 GUI PID，未观察到 active leaked GUI。它不同于有明确 `herdr session stop/delete` 生命周期的 Herdr named-session 设计性持久化。
- **当前人工恢复边界：** 用户需在 Windows 侧核对可执行文件路径、完整 argv/目录身份、PID 与确实不存在的匹配可见 HWND，再手动关闭该精确 WezTerm 进程；launcher 不自动 kill，也不得用停止或删除 Herdr named session 代替 GUI 恢复。
- **建议解决：** 为 launcher-owned startup 增加有界 lease/generation；超期后重新验证 executable、完整 argv、creation time 和无匹配 HWND，再提供安全自动恢复，或返回带精确人工处理指引的 `stale_launch`。
- **关闭条件：** 自动化连续执行两次针对同一永久存活、无 HWND PID 的事务，第二次能以已规定的安全 recovery 或 `stale_launch` 结果退出而不再永久返回 `launching`；同时验证不会终止身份不完全匹配的进程，并完成一次人工恢复验收。

## Comments

- 2026-11-08：迁移记录和原编号，保留原关闭条件与授权边界；待重新分诊。
