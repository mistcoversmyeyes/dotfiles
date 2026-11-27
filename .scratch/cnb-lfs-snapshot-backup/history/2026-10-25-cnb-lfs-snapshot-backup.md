# CNB LFS Snapshot Backup Implementation Plan

Record status: Completed

Source: `docs/exec-plans/completed/2026-10-25-cnb-lfs-snapshot-backup.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> **历史执行记录：** 以下步骤、技能要求、命令及验证结果记录原工作流，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../../dev-tools-optimize/migration.md)。

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 将三个仓库的 10 个冻结 GitHub 分支及 11 个历史 LFS 对象完整备份到 CNB，不修改源仓库配置和工作状态。

**Architecture:** 使用一次性私有执行器和隔离 bare 仓库，先检查/扫描，再上传 LFS 与精确 Git 分支，最后用独立空缓存从 CNB 恢复验收。复用已有 CNB 认证/API 和扫描器；不扩展日常维护工具。

**Tech Stack:** Python 3 标准库、原生 Git、Git LFS 3.0.2、已有 Gitleaks 8.30.1、CNB HTTPS/OpenAPI。

**Spec:** [已批准规格](../spec.md)。

## Global Constraints

- Linux/WSL；仅 CNB，禁止 GitHub 写入，不使用 GitHub 下载作为验收回退。
- 固定范围：scut-bigdata-assgin1/main；SCUT-ML/lab7、master；CS149-Assignment1-Solution/main、prog1 至 prog6。SHA 只读取自首次批次 selected-source.json。
- 目标 `mistcoversmyeys/github.com/mistcoversmyeyes/<repo>`；新建私有；不传标签、额外本地分支、非选定 LFS 对象。
- 不改变源 remote、LFS 配置、hook、引用、索引和工作区；不执行源 hook，不安装长期工具，不改历史或强推。
- 秘密扫描命中则暂停对应仓库，不自动豁免；部分上传不标记完成，不自动删除远端内容。
- 私有证据目录 `COMMON_GIT_DIR/recovery/cnb-lfs-backup-20261025`（下称 ROOT）：0700；文件 0600。执行器与测试存 ROOT，不纳入 HOME 或版本库。

## Review Focus

- 错误或继承的 LFS 端点会将凭据/大文件送往错误平台：核对有效端点并隔离源配置。
- 只有最新树的大文件齐全，而旧提交缺对象：全历史指针枚举、去重、大小/SHA-256 校验。
- 源缓存污染恢复验收：接收端无 alternates、无共享缓存；删掉上传测试中的接收对象后应发现缺失。
- Git status 隐式执行 clean filter 或 hook：源状态走只读文件/引用摘要；真实 fixture 记录执行标记。
- 目标非空、并发改写或敏感命中：写入前再次核实目标和源状态，逐仓停止并记录阶段。

## Task 1: Isolated transfer guard and native fixtures

**Files:** ROOT/executor.py、ROOT/test_executor.py；复用 `scripts/cnb_snapshot_backup.py` 的 CNB、scanner_command、脱敏 JSON 工具，不修改旧工具。
**Interfaces:** `inventory(repo: Path, heads: dict[str,str]) -> dict` 返回完整 Git 对象与 LFS oid/size/path 清单；`verify_media(media: Path, objects: dict) -> dict`；`source_state(entry: dict) -> dict`；`assert_endpoint(repo: Path, target: str) -> None`。执行器命令分为 `prepare`、`upload`、`verify`，不默认执行网络写入。

- [x] 在真实临时 Git/LFS fixture 中先写失败用例：历史已删除文件的 LFS 对象仍须枚举；缺对象/坏哈希拒绝；源 origin 和 hook 不变；错误有效端点拒绝；空接收缓存无法通过恢复。
- [x] 运行 `python3 -B ROOT/test_executor.py -v`，确认针对尚未实现接口失败，再实现最小隔离和校验函数；重跑全部用例通过。fixture 只用本地接收端，不依赖 GitHub/CNB。
- [x] 复验既有 19 项测试：`python3 -B -m unittest discover -s tests -p test_cnb_snapshot_backup.py -v`。保留完整日志、执行器摘要和测试结果；不将其安装到 HOME。

## Task 2: Freeze, scan and qualify the three sources

**Interfaces:** 消费 Task 1；`prepare` 为各仓库产出 selected-source.json、source-state.before.json、inventory.json、scan.json 和阶段结果，全部通过者才进入 upload。

- [x] 将原批次三个 selected-source.json 原样冻结；核对 GitHub 身份、缓存 SHA、完整历史、原配置和有效 LFS 缓存位置。缺对象、浅克隆、grafts/replaces 或范围漂移即暂停。
- [x] 记录源配置/索引/hook 内容摘要、全部引用与每个有效 worktree 的文件/链接和模式摘要；不执行普通 status、源 filter 或 hook。
- [x] 建立独立 bare 上传副本，只从本地读取选定 SHA，不创建 alternates，不复制源配置；复制所需 LFS 缓存到私有副本，重新验证 11 个对象及约 1.31 GiB 原始内容。
- [x] 对选定历史的补丁、完整 commit/blob、LFS 原始对象运行已有脱敏扫描策略。记录二进制/压缩归档未解包的边界。命中先汇报该仓库具体规则、文件和提交位置，不打印秘密，不为它创建/上传目标。
- [x] `prepare` 返回每仓库明确终态，源状态摘要前后一致；合格清单与授权、日志存 ROOT，沿用本 session 直接执行方式。

## Task 3: Private CNB upload and independent recovery

**Interfaces:** `upload` 只消费 Task 2 合格冻结清单；`verify` 从 CNB 独立重建清单，返回逐 oid 校验结果。

- [x] 通过 CNB API 核实目标路径、Owner、未冻结及 Private；不存在才创建。已有额外分支/标签或不同 SHA 暂停，不覆盖。每个上传命令前确认有效 Git/LFS 地址均为精确 CNB 目标。
- [x] 指定 oid 使用 `git lfs push --object-id` 先上传本仓所需对象；随后 `git push --no-follow-tags --recurse-submodules=no <CNB URL> <SHA>:refs/heads/<branch>`，不加 force。不运行源 hook；在隔离副本中明确禁用继承 hook 并使用已显式验证的 LFS 上传流程。
- [x] 重新读取云端分支/标签/私有属性；记录已传 LFS、已发布 Git 分支以及失败阶段，防止将部分成功误记完成。
- [x] 为每仓建立全新 bare 下载副本和空 LFS 存储，仅从 CNB 精确 fetch 所选分支，再 `git lfs fetch --all <CNB remote> <explicit refs...>`；禁止源缓存、alternates、替代下载端点和 GitHub 回退。
- [x] 重新枚举下载历史并核对 10 个分支 SHA、11 个 LFS oid/大小/SHA-256 与冻结清单一致；复查所有源状态。满足全部条件才写 complete。

## Task 4: Evidence review and final report

**Files:** 新建 `docs/generated/2026-10-25-cnb-lfs-backup-result.md`；更新 spec/index，首次批次报告追加后续链接；完成计划迁到 completed。

- [x] 用新的 CNB 元数据/远端引用读取结果和已有完整恢复日志逐仓复核，列出成功/暂停/失败、真实扫描边界及所有源配置保留结果。
- [x] 整体独立审查本次执行器、测试、清单、日志和恢复证据；重要发现先修复并重新验证受影响范围。不扩大到整条历史分支的其他功能。
- [x] 文档链接和 `git diff --check` 通过后原子提交脱敏报告和状态变更；不推送 dotfiles 分支，不合入 main。只清理本任务隔离传输/恢复副本，保留证据和源缓存。

## Authorization and self-review

用户已批准规格，随后明确“我们继续处理本轮 LFS”；此前已经说明编写实施计划后继续执行。本计划采用本 session 直接执行，不增加重复的上传批准。方案不包含源 remote 统一，DragonOS 不属于本轮范围。

自审：Task 1 保护隔离与恢复检查；Task 2 覆盖完整性、扫描及源保留；Task 3 覆盖私有目标、精确上传、独立恢复及部分失败；Task 4 提供证据审查和可复查交付。Task 3 只消费 Task 2 合格项，扫描暂停优先于创建/上传。

## Execution result — 2026-10-25

Completed three private CNB backups: 10 frozen GitHub snapshot branches, 11 historical LFS objects / 1,402,043,252 bytes. All recovered independently from CNB and hash-verified; all source states unchanged. Native tests 8/8 and existing tests 19/19 pass. Independent review fixture gaps and empty-directory guard false rejection were reproduced and resolved; original failed evidence retained. [Result](../../../docs/generated/2026-10-25-cnb-lfs-backup-result.md). No source remote changes, GitHub pushes, tags, force pushes, merge or dotfiles branch push.
