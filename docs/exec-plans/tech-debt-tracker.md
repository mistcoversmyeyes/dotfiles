# Tech Debt Tracker

## Active

### TD-2026-08-20-01 — WezTerm 路径的 direct Tab 快捷键编码不可靠

- **范围：** Windows WezTerm → ConPTY/WSL → Herdr 0.8.2 输入路径中的 `Ctrl+Tab` / `Ctrl+Shift+Tab`。
- **根因：** `wsl.exe --exec herdr` 不会把 WezTerm host-detection 环境传入 WSL，外部 WezTerm 配置也未启用 Kitty keyboard protocol；因此 modified Tab 使用 legacy 编码。其中 `Ctrl+Shift+Tab` 的 `CSI 1;5Z` 不被 Herdr 0.8.2 parser 接受，并在 action matching 前丢失。用户现场未区分两个 direct chord，故二者整体不能视为已验收。
- **影响与退路：** direct Tab 切换不可靠；现有 `prefix+n`（后一个 tab）和 `prefix+p`（前一个 tab）不依赖 modified Tab 编码，可可靠使用。
- **建议解决：** 获得外部 Windows 配置变更授权后验证 `enable_kitty_keyboard = true`；或等待/推动 Herdr 上游补全 parser 或 host detection。不得在未批准时静默改变快捷键契约。
- **关闭条件：** 在正式 `herdr-open` 新建的 WezTerm GUI 中，`Ctrl+Tab` 与 `Ctrl+Shift+Tab` 均能连续 10 次正确切换且不输出控制序列残片，并由用户明确确认；同时相关自动化配置检查通过。

### TD-2026-08-21-01 — 无可见 HWND 的精确 WezTerm PID 可永久阻止重启

- **范围：** `herdr-open` 已启动或枚举到唯一、身份精确匹配的 `wezterm-gui.exe` PID，但该进程在 HWND registration deadline 后仍存活且始终没有可见的匹配 HWND。
- **风险与证据：** controller 会持续把该状态判为 `launching` 并禁止新 GUI；后续调用可反复超时，形成永久 veto。该路径由当前状态机可达，但最终只读快照中没有匹配 GUI PID，未观察到 active leaked GUI。它不同于有明确 `herdr session stop/delete` 生命周期的 Herdr named-session 设计性持久化。
- **当前人工恢复边界：** 用户需在 Windows 侧核对可执行文件路径、完整 argv/目录身份、PID 与确实不存在的匹配可见 HWND，再手动关闭该精确 WezTerm 进程；launcher 不自动 kill，也不得用停止或删除 Herdr named session 代替 GUI 恢复。
- **建议解决：** 为 launcher-owned startup 增加有界 lease/generation；超期后重新验证 executable、完整 argv、creation time 和无匹配 HWND，再提供安全自动恢复，或返回带精确人工处理指引的 `stale_launch`。
- **关闭条件：** 自动化连续执行两次针对同一永久存活、无 HWND PID 的事务，第二次能以已规定的安全 recovery 或 `stale_launch` 结果退出而不再永久返回 `launching`；同时验证不会终止身份不完全匹配的进程，并完成一次人工恢复验收。

### TD-2026-08-21-02 — 锁等待预算短于合法 controller 临界区

- **范围：** 目录锁与全局 Windows interop 锁各等待 10 秒，而持锁 controller 事务依法可运行至 15 秒。
- **风险与证据：** 合法的 10–15 秒事务可使同目录或其他目录的并发调用提前 lock timeout；这是有界 false-timeout/starvation 风险，不是已证明的 deadlock 或 lock leak。锁顺序固定且未发现 cycle，正常现场 registration 约 1–2 秒，最终验收未观察到用户可见事件。
- **建议解决：** 使用单一 end-to-end deadline 并按剩余临界区预算计算锁等待，或让 lock acquisition deadline 以明确余量超过 controller 最大持锁时间；只有证明 query/start/registration 原子性不受影响后才缩小全局锁范围。
- **关闭条件：** 增加同目录与不同目录回归：首个 controller 持续超过 10 秒但少于 15 秒时，第二次调用得到明确规定的排队/超时结果而非意外 lock timeout；测试同时证明无 lock-order cycle、异常退出后锁可释放，并通过真实并发人工验收。

## Resolved

当前文档未记录已解决技术债。
