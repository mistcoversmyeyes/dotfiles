# Herdr 接入 main 的验证记录

日期：2026-11-08。范围是 rebase 冲突解决和独立文档迁移；未运行 Herdr UI 验收、未安装 mod、未执行真实 HOME apply。

## 历史与内容保全

- feat/herdr-app-config 已 rebase 到 main 的 160c116，六个原提交均保留对应重放提交。
- main 的 AGENTS、ARCHITECTURE、FORCE_CONSTRAIN 及三份 docs/agents 规则保持原 blob；KEY_INFO 保留新工作入口并继续精简。
- 四份 Herdr 配置的 Git blob 与操作前逐项相同；配置目标从未被 apply。
- Editor / GitGraph 调研及探针证据保持原位。新 tracker 不复用错误的外部 CNB 面板。

## 独立迁移

- 七份旧规格和工作包迁入 .scratch；旧当前入口移除，原文可按迁移记录中的来源提交与旧路径追溯。
- H-01 / H-02 的验收清单逐项与 rebase 前比较，内容相同；规格中的 K-A / G-A 验收表亦保持。
- 两票记录 Legacy ID，功能依赖为 None；因 Windows 部署前提与现行禁令冲突，迁入 needs-info，未冒充 ready-for-agent。
- 总索引保留 main 的全部原行。迁移正文、索引和映射的 55 个本地导航链接存在，git diff --check 通过。

## 隔离部署边界

使用实际 .scratch、docs/agents、根规则和四份 Herdr source 配置构建临时 fixture；config、cache、persistent-state、destination 均在临时目录，不读取秘密或执行 apply。通过 override-data 并执行模板确认分别看到 linux / windows。

- Linux：只管理四份根维护文档及 runtime sentinel，共 5 个 fixture 文件；工作文档、docs/agents 与 Herdr 目录均被排除。
- Windows：managed 文件列表为空。
- 此结果验证源配置的部署排除，不代表任何真实 App 功能、平台兼容性或用户场景验收通过。

会话核验脚本及基线保存在 /tmp/herdr-rebase-main-20261108/；临时脚本不作为持久测试套件。
