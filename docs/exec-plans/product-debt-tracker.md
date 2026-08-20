# Product Debt Tracker

## PD-2026-08-20-01 — Herdr 0.8.0 泄漏 OSC palette replies

- **状态：** 阻塞 Herdr/WezTerm 候选方案的产品验收；不阻塞 Win32 窗口生命周期的独立技术验证。
- **现场证据：** 2026-08-20，用户在诊断冷启动中看到 `255;rgb:eeee/eeee/eeee`；随后从同一 named session 重连时，截图再次显示多组 palette index 与 `rgb:` 回复残片进入 Herdr pane。
- **影响：** 窗口能够创建并连接正确 session，但启动首屏和 shell 输入区被控制序列回复污染，不能视为可正常日用的 TUI 体验。
- **责任边界：** 该问题属于 Herdr 0.8.0 与 WezTerm `20240203-110809-5046fc22` 的 OSC theme/palette 查询兼容性；`herdr-open` 不得过滤、吞掉或伪装这些字节来掩盖故障。
- **解除条件：** Herdr 升级或提供可验证的 Herdr 侧兼容配置后，连续三次冷启动和一次 detach/reconnect 均不再出现 palette index、`rgb:` 或截断 OSC 残片，再恢复产品验收。
