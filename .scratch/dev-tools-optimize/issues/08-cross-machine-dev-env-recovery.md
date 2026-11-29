# 08: 跨机器命令行开发环境自动恢复

Status: needs-triage
Type: task
Legacy ID: DEV-08
Blocked by: None
Source: `docs/exec-plans/dev-tools-backlog.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> 由系统开发工具体验优化 Backlog 迁入；重要长期目标，尚未排期，分诊与设计前保留现有 Windows 禁止 apply 与 1Password 边界，None 表示原记录未登记阻塞票。

## 原始记录

- **范围：** 将 dotfiles 仓库发展为自包含、可迁移的命令行开发环境恢复入口：在全新 Windows／Linux 机器上，自动恢复所需软件依赖与配置，而不只同步 dotfiles。保留此前因 Windows 环境闭包过大而搁置的背景，具体平台分工和恢复范围待设计。
- **原状态：** 重要长期目标；尚未排期，本轮仅登记。

### DEV-08 长期目标与待澄清边界（2026-10-30）

- 用户目标：获取另一台全新 Windows／Linux 机器后，能够通过本仓库自动化还原自己的命令行开发环境；环境迁移能力是持续存在的需求。
- 历史背景：此前已尝试推进，但 Windows 命令行开发环境不仅涉及配置文件，还涉及相关软件的安装，依赖闭包过大，因此搁置；搁置不代表取消。
- 后续设计需盘点软件依赖与配置的对应关系、全新机器上的引导前提、凭据接入和恢复后的可用性验收，并确定分阶段交付范围。自包含的具体边界、Windows 原生环境与 WSL 的职责、包管理及安装方案均未选定。
- 当前部署仍仅支持 Linux Server／WSL，Windows（含 Git Bash）禁止 apply。本条登记不修改该约束；若未来方案需要扩展部署边界，应先形成并批准规格，再同步仓库约束和架构文档。
- 敏感配置仍以 1Password 为 source of truth，独立仓库及认证／运行状态沿用既有管理边界；本轮不安装软件、不修改真实机器配置。

## Comments

- 2026-11-27：自 `docs/exec-plans/dev-tools-backlog.md` 迁入，保留原编号 `DEV-08` 与 2026-10-30 边界说明；默认标为 `needs-triage`。
