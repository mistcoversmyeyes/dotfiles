# 01：实现 Config 登记表定时维护

Status: wontfix
Type: task
Blocked by: None

2026-12-11，dotfiles 主仓迁移到 GitLab，维护者取消配置登记表自动扫描需求。02、03 已完成本地验证，04 随需求废止。

## 目标

按[规格](../spec.md)实现并验收 CNB 上的 Config 登记维护流程。工作范围和行为以规格为准。

## 验收

- 完成规格中的本地整轮验收，覆盖登记归类、ignore、失败保护，以及 PR 去重、替换和关闭。
- 完成 CNB 手动验收，记录分支与 PR 操作结果及邮件通知。通过后启用每周调度。
