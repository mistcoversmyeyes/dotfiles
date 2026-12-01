# 09: VS Code 配置同步的账号独立替代方案

Status: needs-triage
Type: task
Legacy ID: DEV-09
Blocked by: None
Source: `docs/exec-plans/dev-tools-backlog.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> 由系统开发工具体验优化 Backlog 迁入；重要待办，本轮仅登记，覆盖能力与同步机制待核查后分诊，None 表示原记录未登记阻塞票。

## 原始记录

- **范围：** 面向 GitHub 账号受限、公司机器可能无法登录 Microsoft 账号的情景，管理 Settings Sync 当前覆盖的九类内容，尽可能还原现有同步体验；覆盖能力、同步机制及与 chezmoi 的分工待核查。
- **原状态：** 重要待办；本轮仅登记。

### DEV-09 使用背景与体验目标（2026-11-02）

- 用户背景：GitHub 账号被封引发对 Settings Sync 稳定性的担忧；目前已使用 Microsoft 账号登录同步，但公司电脑可能无法登录该账号。此处记录风险与使用条件，不认定当前 Microsoft 同步已发生故障。
- 目标：提供不以登录 GitHub／Microsoft 账号为前提的配置管理方式，尽可能保留现有 Settings Sync 的跨机器恢复与日常同步体验，而非只做一次性导出备份。
- 以用户截图中的九类内容作为逐项核查清单：设置、键盘快捷方式、代码片段、任务、MCP 服务器、UI 状态、扩展、个人资料（Profiles）、提示和指令。各项可迁移程度、自动化程度与体验差异需明确，不预先承诺完全等价。
- 后续需核查现有配置来源及 Windows／WSL、不同 Profile 和机器专属设置的作用范围，讨论同步触发、变更冲突、恢复及与仍在使用的 Settings Sync 共存或切换的方式；尚未选择插件、服务或实现方案。
- 敏感值与认证状态遵循既有管理边界；MCP 等配置需区分可同步定义与秘密。UI 状态的可迁移范围单独研究，不将整份运行时数据库直接纳入 chezmoi；当前 Windows 禁止 apply 的约束保持不变。
- 与 DEV-08 的整机开发环境恢复关联，但独立追踪 VS Code 日常同步体验；与 DEV-01 的文件格式编辑能力优化区分。本轮只登记需求，不修改 VS Code 配置、同步开关或登录状态。

## Comments

- 2026-11-27：自 `docs/exec-plans/dev-tools-backlog.md` 迁入，保留原编号 `DEV-09` 与 2026-11-02 背景和九类核查清单；默认标为 `needs-triage`。
