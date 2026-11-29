# 04: Herdr 0.8.0 泄漏 OSC palette replies

Status: resolved
Type: task
Legacy ID: PD-2026-08-20-01
Blocked by: None
Source: `docs/exec-plans/product-debt-tracker.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

## 原始记录

- **状态：** 已解决（2026-08-20）；不再阻塞 Herdr/WezTerm 候选方案的产品验收。
- **现场证据：** 2026-08-20，用户在诊断冷启动中看到 `255;rgb:eeee/eeee/eeee`；随后从同一 named session 重连时，截图再次显示多组 palette index 与 `rgb:` 回复残片进入 Herdr pane。
- **影响：** 窗口能够创建并连接正确 session，但启动首屏和 shell 输入区被控制序列回复污染，不能视为可正常日用的 TUI 体验。
- **责任边界：** 该问题属于 Herdr 0.8.0 与 WezTerm `20240203-110809-5046fc22` 的 OSC theme/palette 查询兼容性；`herdr-open` 不得过滤、吞掉或伪装这些字节来掩盖故障。
- **解决记录：** 使用官方 stable updater 将 Herdr 0.8.0 升级到 0.8.2；0.8.2 server 以 protocol 20 正常恢复原 named session。升级后的真实窗口与 pane read 未再出现 palette index、`rgb:` 或截断 OSC 残片，用户随后独立测试并确认显示没有问题。最低版本和禁止 launcher/zsh 时序规避的约束已写入当前设计规格。

## Comments

- 2026-11-08：沿用原记录中 2026-08-20 已解决的结论；本次迁移未重复运行现场验收。
