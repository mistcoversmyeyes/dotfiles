# Git URL aliases and CNB snapshot backup Implementation Plan

Record status: Completed with per-repository pauses preserved

Source: `docs/exec-plans/completed/2026-10-24-git-url-aliases-cnb-backup.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> **历史执行记录：** 以下步骤、技能要求、命令及验证结果记录原工作流，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../../dev-tools-optimize/migration.md)。

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 部署全局 Git URL 别名，并将合格仓库的 GitHub 远端分支快照安全备份到 CNB。

**Architecture:** 全局 insteadOf 固定 github:/cnb:，work: 当前映射 CNB。仓库 origin 使用 work:owner/repo；一次性迁移脚本只推选定 SHA，不作为日常 Git 包装器。按仓库隔离失败，敏感命中先跳过。

**Tech Stack:** Git 2.55、Python 3 标准库、Gitleaks 8.30.1、chezmoi、CNB HTTPS/OpenAPI。

**Spec:** [当次执行规格快照](../../../docs/references/2026-10-24-github-cnb-initial-backup-spec.md)（执行时用户已批准）。[现行规格](../spec.md)后续已收束为主仓别名切换设计；本完成计划与结果报告保留首次备份边界和实际旧路径，不表示新镜像层级已经实施。

## Global Constraints

- Linux Server / WSL；不 apply Windows，不全量 apply HOME。
- 本 session 实际推送只允许 CNB；禁止向 GitHub 推送，首次上传显式使用 cnb 单端。
- 只上传匹配 GitHub remote 的远端分支快照；不上传本地分支、符号 HEAD、标签。
- 新建 CNB 仓库私有；已有公开仓库按用户补充批准保持公开；非快进、缺快照、不完整历史、权限及名称冲突均暂停对应项。
- 命中敏感内容先跳过整个仓库；不自动清洗，不输出秘密原值；其他仓库继续。
- 保留 worktree 文件、暂存区、本地分支提交；只按规格迁移 remote／跟踪配置。
- `origin` 工作入口；固定平台 remote 为 github、cnb，其他来源 upstream、codeup。
- 所有文档及代码提交仅在 feat/dotfiles-cnb-backup；不改 `integrate/systemetic-dev-tools-optimize` 分支，不自动合入。

## Review Focus

- 本地 main 比 GitHub 快照领先：只传快照 SHA，不能误传本地额外提交。
- 上游 origin、个人 fork 另名：重命名后保留上游身份和脏索引，个人工作分支跟踪 origin。
- 疑似秘密、未知目标和不完整历史：不能先创建／推送再扫描，也不能把异常仓库当完成。
- URL 别名未覆盖、命名空间冲突、双推遗留设置：有效推送目标必须严格限制为一个 CNB URL。
- 中断、非快进和既有标签：重跑不覆盖远端历史，不发送或删除标签，按分支记录结果。

## Files and Evidence

- `dot_config/git/url-aliases.gitconfig`：唯一全局别名映射。
- `dot_gitconfig`：引入该文件，不改其他设置。
- `scripts/cnb_snapshot_backup.py`：本次批量检查／迁移脚本，不安装为 Git 包装器。
- `tests/test_cnb_snapshot_backup.py`：真实临时 Git 仓库验证上传边界和配置迁移。
- `ARCHITECTURE.md`、`KEY_INFO_REMINDER.md`、spec index：配置职责和维护入口。
- 私有证据：common gitdir 下 `recovery/cnb-batch-20261024/`，包括原始配置、源 SHA、脱敏扫描结果、每仓库结果及工具版本。
- 最终报告：`docs/generated/2026-10-24-github-cnb-batch-result.md`；敏感仓库单独表格。

### Task 1: Managed aliases and selective deployment

**Interfaces:** 提供可被 Git include 的别名文件；Task 2/3 使用 Git 原生 get-url 核查实际端点。

- [x] 创建规格中精确的 github:/cnb:/work: 映射，include 到 dot_gitconfig。
- [x] 更新架构与维护说明。直接运行 Git 解析实际配置，验证两种 owner、固定平台和 raw GitHub 不变；不为纯配置编写字符串断言测试。
- [x] 对比 live/source，保存两目标文件原内容与模式；只 apply `~/.gitconfig` 和映射文件，不覆盖其他 HOME 配置。
- [x] 核查 Git global include 和实际解析；记录回滚路径，原子提交。

### Task 2: Check, scan, push and migration boundaries

**Interfaces:** `github_identity(url: str) -> tuple[str,str] | None`；`inspect_repository(path: str) -> dict`；`scan_history(entry: dict, scanner: str, evidence: Path) -> dict`；`push_snapshots(path: str, destination: str, heads: dict[str,str]) -> dict`；`configure_remotes(entry: dict, cnb_heads: dict[str,str], evidence: Path) -> dict`。

- [x] 先写真实临时仓库测试：拒绝伪装 GitHub 主机；从指定源跟踪引用取 SHA，排除符号 HEAD／本地领先提交／tags／无快照。
- [x] 先运行测试得到 RED，再实现身份和快照读取。记录完整性、活动 hooks、命名冲突等暂停条件。
- [x] 先写 RED 测试：用本地 bare 端点验证仅指定快照到同名分支、零标签，非快进失败保留远端；实现最小 push helper。真实运行前由上层校验 URL 必须为计划中的 HTTPS CNB 目标。
- [x] 先写 RED 测试：原 upstream origin 与个人来源另名、脏文件及索引；实现 remote 迁移，核查别名解析、工作分支 upstream 和原上游关系。
- [x] 先写 RED 测试：扫描报告不能保留 Secret／Match 原值；实现脱敏结果和可恢复的逐仓库证据。
- [x] 下载官方 Gitleaks 8.30.1 Linux x64 包并验证 checksum，仅放私有证据工具目录；不系统安装。正反样本验证扫描器和报告脱敏。
- [x] 遍历所选 SHA 的可达对象，检查缺失对象；用 Gitleaks 扫描 Git 历史与提交元数据，补充完整 blob 扫描以覆盖合并／历史边界。大对象分批处理，命中即可判该仓库敏感并停止；零命中结论必须基于完整扫描。
- [x] 不执行未经审查的项目代码或 pre-push hook；存在活动 hook／无法完成 LFS 对象验证时暂停该仓库，不绕过并声称完整。
- [x] 用 CNB API 创建前检查目标身份／私有性，推送前核查所有已有分支是否允许新增／快进；实现成功后配置迁移与 SHA 复核，失败记录明确阶段。
- [x] 全部 Python 迁移测试通过，提交实现。请求一次独立整体验证，修复重要问题后才能进行 Task 3 的实际上传。

### Task 3: Approved batch execution

**Interfaces:** 消费 Task 1 的实际映射、Task 2 的 runner、私有 58 项 audit；生成每仓库 result JSON。

- [x] 重新核对全部候选身份、源快照与 shared common dir；冻结本轮 SHA。缺快照／浅克隆先列待处理，dotfiles 按已完成抢救的特例仅迁移配置。
- [x] 逐仓库扫描；命中敏感或不完整历史先记录并跳过。未通过的仓库不修改配置、不创建目标、不上传。
- [x] 对通过项验证目标、创建私有仓库、精确推送到 cnb 单端；复查分支 SHA 后迁移 remote／跟踪关系。
- [x] 校验 worktree 文件状态和索引哈希不变；对中断／失败项记录当前远端状态，不强推回滚或自动删除。
- [x] 所有候选都有终态（完成／已存在一致／敏感暂停／异常待处理）；结果按阶段持久化，禁止仅打印内存状态。

### Task 4: Contribution verification and delivery

**Interfaces:** 消费所有逐仓库 result，仅生成脱敏汇总文档。

- [x] 尝试读取 CNB 邮箱绑定和真实贡献展示／官方 API；不修改账号，不重写作者／日期，不把仓库备份当作贡献恢复证据。
- [x] 汇总完成表、敏感表、其他待处理表、配置 diff 与逐项回滚方法；标明扫描范围和未完成部分。
- [x] 重跑实际配置解析、CNB SHA、零标签与本地不变验证；更新 spec/plan/backlog 的真实状态并提交报告，不向 GitHub 推送。
- [x] 最终保留 feature 分支／worktree，用户决定后续合入；私有审计证据保留，不清理其他 session 的工作状态。

## Execution authorization and self-review

用户已明确批准最终标准及“进入实施计划和批量执行”，在本 session 直接执行本计划；不再添加重复的计划审批门槛。常规配置／迁移细节以已批准 spec 为准；新的破坏性操作、敏感历史清洗和 GitHub 推送不在授权范围。

自审：四个任务覆盖规格中的全局别名、源筛选、秘密／完整性检查、精确备份、配置迁移、绿色砖块及报告；Review Focus 均有真实 Git fixture 或 live verification 对应。全局映射先于仓库别名迁移，源 SHA 在 remote 命名前固定，禁止将阶段顺序颠倒。

## Execution result — 2026-10-24

Completed the approved batch, with per-repository pauses preserved: 41 private repositories / 87 cached GitHub branch snapshots verified; dotfiles config-only migration / 7 pre-existing CNB heads preserved; 8 suspected-sensitive and 8 other exceptions paused before upload/config mutation. All 42 successful items independently reverified; no GitHub push, tags, force push, local-ahead upload or history rewrite.

Implementation: [snapshot backup script](../../../scripts/cnb_snapshot_backup.py); aliases: [managed URL mappings](../../../dot_config/git/url-aliases.gitconfig). Fresh review findings were reproduced and fixed; 19 tests pass. User override: existing public targets stay public. CNB official calendar/activity APIs show 186 commits on 2026-10-24, but old-date backfill is unverified; email lookup returns 403. Full tables and targeted rollback: [batch report](../../../docs/generated/2026-10-24-github-cnb-batch-result.md).
