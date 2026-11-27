# CNB GitHub 镜像层级迁移 Implementation Plan

Record status: Completed

Source: `docs/exec-plans/completed/2026-10-24-cnb-github-mirror-namespace.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> **历史执行记录：** 以下步骤、技能要求、命令及验证结果记录原工作流，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../../dev-tools-optimize/migration.md)。

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 将首次备份成功的 42 个 CNB 仓库转入 github.com/owner 层级，部署用户选定的四个前缀与单端工作入口。

**Architecture:** 使用 CNB 原仓库转移，不重建仓库或重新上传历史。保留 origin 的 work:owner/repo；迁移期用仓库本地精确 URL 重写维持已迁移项的地址，最后统一切换全局 work: 并撤销临时规则。

**Tech Stack:** CNB CLI 1.18.3、Git、Python 标准库、chezmoi；不安装额外工具。

**Spec:** [Git URL 别名驱动的主仓切换](../spec.md)。分支：`feat/github-hot-backup-config`。

## Global Constraints

- 本 session 不向 GitHub 推送；本次不执行任何 Git push，不上传本地领先提交或标签，不改写历史。
- 仅转移既有 CNB 仓库，保留公开状态、所有分支/标签及默认分支；原 16 个暂停项和其他原生 CNB 项目不动。
- 不新增 pushurl、模式开关、常驻命令或备份服务；既有多目标配置只替换其中精确匹配的旧 CNB 地址，不增删目标。
- 只选择性部署 Git 别名文件；不全量 apply HOME，不改工作区文件、索引、本地分支、跟踪分支名或 .gitmodules。
- 用户明确批准迁移 42 项；DragonOS 后由用户手动修正路径，不纳入自动转移或本地配置修改。
- 临时证据/配置备份保存于 common Git directory 的 recovery/cnb-mirror-migration-20261024/，目录 0700、文件 0600；不记录 Token。

## Review Focus

- 分支刚改名或云端新增提交：重新读取现有远端引用，不拿首次备份的旧 SHA 覆盖当前数据。
- CNB 同名目标已存在、缺权限或转移失败：暂停对应项，绝不覆盖、删仓或重新推送。
- 迁移部分完成时其他仓库仍在旧位置：旧 owner 规则继续服务未迁移项，精确临时规则只覆盖已迁移项。
- 并发修改本地配置：写入前比对预期值，只清理本任务生成的规则，不整份覆盖最新配置。
- 用户已有 both 或其他旧 CNB URL：盘点所有相关本地配置入口，保留推送组合，验证旧地址没有残留；不依赖旧 URL 自动跳转。

## Files and Evidence

- Modify: `dot_config/git/url-aliases.gitconfig`；唯一受管全局映射，最终内容与 spec 一致。
- Update: spec、spec index、`KEY_INFO_REMINDER.md`、DEV-06 backlog；区分实际状态和目标。
- Create: `docs/generated/2026-10-24-cnb-mirror-migration-result.md`；逐仓结果与回滚信息。
- Private: `manifest.json`、每仓库 API/引用/配置/本地状态前后证据与阶段结果；执行辅助脚本只放本批私有目录或 /tmp，不新增日常工具。

### Task 1: 冻结实际清单与转移条件

**Interfaces:** 消费首次批次 results.json；产生 manifest.json，记录 common_dir、source owner/repo、old_path、new_path、全部远端引用和本地状态。

- [x] 读取确认 `mistcoversmyeys/github.com` 存在且 access_role=Owner。
- [x] 使用 CNB CLI 创建并读取核验其 `mistcoversmyeyes`、`LearningOS` 两个子组织。
- [x] 仅选首次结果 complete/config_only_complete 的 42 项：40 个个人来源、2 个 LearningOS；逐项重新核查实际旧仓和目标冲突。dotfiles 使用刚改名后的云端分支基线。
- [x] 盘点每个 common_dir 的全部 worktree、配置来源、origin/cnb/both 及其他旧 CNB 地址；保存配置、status、index hash、本地分支 SHA。发现无法确定身份的配置项则暂停，不猜测。
- [x] 读取 CLI transfer-repo 的实际参数，预检 Token 权限；只输出脱敏目标映射表。

### Task 2: 试迁与逐仓迁移

**Interfaces:** 消费 manifest.json，产生逐仓 stage/result 与新地址引用快照；不调用首次上传工具重新备份。

- [x] 在临时本地 Git 仓库验证精确 work:owner/repo.git 规则只影响对应仓库，未迁移 owner 仍指向旧路径；验证清理临时规则后 CNB/GitHub 两种全局模式均正确，固定入口不变。只做离线解析。
- [x] 先添加固定 cnb-mirror: 规则，保留旧 work: 规则；从清单选择一个低依赖仓库，用 CNB CLI 转移。迁移期间不对该仓库并发执行 Git 网络命令。
- [x] 通过新 URL 核对全部 heads/tags/SHA、默认分支、仓库标识（API 若提供）、可见性与权限不变；不依赖旧 URL 重定向。失败时记录实际位置，暂停扩批。
- [x] 为已验证迁移项安装仓库本地精确 work: 规则，origin 存储值不变；cnb 改为 cnb-mirror:owner/repo.git，其他旧 CNB 地址按原路由角色定向替换。比对 Git 实际 fetch/push 目标与本地状态。
- [x] 试迁通过后逐项重复；一项失败不改其他项，不把未迁移项纳入最终全局切换。每步写入持久化阶段结果，重跑从实际位置恢复。

### Task 3: 全局切换与交付

**Interfaces:** 消费所有逐仓成功结果，产生 spec 的最终全局别名文件与结果报告。

- [x] 42 项全部迁移并核对后，保存并预览全局映射差异；原子部署 spec 的 github:/cnb:/cnb-mirror:/work: 三组规则，删除旧 owner 特例。若有暂停项，保留兼容映射和明确部分完成状态，不宣称收尾。
- [x] 核对全局解析已满足全部成功项，再仅撤销本任务生成的仓库本地临时规则；重新验证 origin/cnb 及原生 CNB 项目、raw GitHub URL 和两种 owner 路径。
- [x] 复核全部远端引用/公开状态/权限和本地文件/索引/分支提交未变；报告短暂转移窗口、部分失败、配置变更及按实际位置回滚步骤。
- [x] 更新状态文档、归档本计划、提交结果；保留当前 topic/worktree，不自动合入或推送。

## Self-review and handoff

三项任务覆盖当前状态核验、原仓转移与全局映射，五类 Review Focus 分别落在清单预检、临时本地 Git 验证、试迁和收尾核验。配置切换不扩展为双推或备份服务。范围与转移顺序供用户复核；继续沿用本 session 主线程执行方式。

## Execution result

Completed: 42 repository IDs and 94 heads/default HEAD preserved, zero tags before/after; 41 Private and dotfiles Public unchanged. All 54 worktree status/index/local-head baselines matched before report commits; final config pairs differ only in intended CNB remote URL values. All temporary work rules removed; exact source aliases selectively applied. Eleven helper checks, 24 native Git URL checks and 19 original tool tests pass. No Git push. Root protection required an explicit additional user authorization, then was restored and compared identical. CLI target is destination group rather than full new repo path.

User manually moved DragonOS outside the 42; its corrected path is verified, but its local origin and sensitive-history pause are preserved. Full evidence, target list and rollback: [result](../../../docs/generated/2026-10-24-cnb-mirror-migration-result.md). Topic/worktree retained; no merge or publication.
