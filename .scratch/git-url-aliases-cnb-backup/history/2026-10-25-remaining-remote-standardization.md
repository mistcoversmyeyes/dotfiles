# 剩余 remote 统一的续行记录

Record status: Completed for eligible scope; remaining blockers tracked

Source: `docs/exec-plans/completed/2026-10-25-remaining-remote-standardization.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> **历史执行记录：** 以下记录原续行范围与限制，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../../dev-tools-optimize/migration.md)。

关联规格：[主仓别名设计](../spec.md)。状态：本次可执行范围完成；原 12 项未全部迁移，剩余逐项明确记录。

## 任务与验收

1. 对照原冻结清单和 45 项已统一清单恢复 12 项范围；只读检查当前 origin/跟踪/浅克隆及 CNB 目标、refs。已完成。
2. 延用既有原生 normalizer，只改三个已验证 Git/LFS 镜像，保存全部源前后证据；其余九项配置不变。用户明确批准 Git 与默认 LFS 都随 work: 切换后执行。已完成。
3. 用全新读回核验三仓配置/refs/工作状态/端点及 CNB，独立审查本轮差异，更新逐仓状态与 backlog 并原子提交。已完成：27 项相关检查通过，新鲜复核与独立审查完成。验收见[结果报告](../../../docs/generated/2026-10-25-remaining-remote-standardization.md)。

不编写或安装新的日常 remote 管理工具，不更改既有备份扫描器，不把此次 remote 配置授权扩大为暂停敏感历史的上传授权；没有生产代码新增，复用已测试的 helper 并做原生回归与真实配置验收。

## 决策与限制

- DragonOS 当前已有 work: origin，保留该用户状态；CNB master 比冻结快照更新，不回退。其余个人分支未完成备份，不能宣称已就绪。
- CMU15-445Lab、vllm-omni 的 origin 指向上游，deb-downloader 无 origin；三个仓库不覆盖来源或强行新增 origin。
- 其余六项解除扫描暂停、浅历史、快照来源等条件前，保留配置；报告明确逐项下一步。
- 本次只维护当前 worktree/topic 的文档记录，不合入、不推送 dotfiles 分支。私有一次性执行证据放在 .git/recovery，不提交原始 config。
