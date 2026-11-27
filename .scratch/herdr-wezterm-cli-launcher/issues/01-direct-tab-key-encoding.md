# 01: WezTerm 路径的 direct Tab 快捷键编码不可靠

Status: needs-triage
Type: task
Legacy ID: TD-2026-08-20-01
Blocked by: None
Source: `docs/exec-plans/tech-debt-tracker.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

> 由未解决技术债迁入；历史现场尚未重新验证，依赖关系需在分诊时复核，None 表示原记录未登记阻塞票。

## 原始记录

- **范围：** Windows WezTerm → ConPTY/WSL → Herdr 0.8.2 输入路径中的 `Ctrl+Tab` / `Ctrl+Shift+Tab`。
- **根因：** `wsl.exe --exec herdr` 不会把 WezTerm host-detection 环境传入 WSL，外部 WezTerm 配置也未启用 Kitty keyboard protocol；因此 modified Tab 使用 legacy 编码。其中 `Ctrl+Shift+Tab` 的 `CSI 1;5Z` 不被 Herdr 0.8.2 parser 接受，并在 action matching 前丢失。用户现场未区分两个 direct chord，故二者整体不能视为已验收。
- **影响与退路：** direct Tab 切换不可靠；现有 `prefix+n`（后一个 tab）和 `prefix+p`（前一个 tab）不依赖 modified Tab 编码，可可靠使用。
- **建议解决：** 获得外部 Windows 配置变更授权后验证 `enable_kitty_keyboard = true`；或等待/推动 Herdr 上游补全 parser 或 host detection。不得在未批准时静默改变快捷键契约。
- **关闭条件：** 在正式 `herdr-open` 新建的 WezTerm GUI 中，`Ctrl+Tab` 与 `Ctrl+Shift+Tab` 均能连续 10 次正确切换且不输出控制序列残片，并由用户明确确认；同时相关自动化配置检查通过。

## Comments

- 2026-11-08：迁移记录和原编号，保留原关闭条件与授权边界；待重新分诊。
