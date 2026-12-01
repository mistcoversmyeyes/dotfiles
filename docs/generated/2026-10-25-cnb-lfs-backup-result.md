# 三个 LFS 仓库的 CNB 备份结果

日期：2026-10-25。分支：`feat/github-hot-backup-config`。来源与约束见[规格](../../.scratch/cnb-lfs-snapshot-backup/spec.md)及[完成计划](../../.scratch/cnb-lfs-snapshot-backup/history/2026-10-25-cnb-lfs-snapshot-backup.md)。

## 实际结果

三个新建私有 CNB 仓库、10 个冻结 GitHub 快照分支、11 个历史 LFS 对象均已上传，并已从 CNB 用独立空缓存完整取回，重新校验 Git 历史和 LFS 大小/SHA-256。大文件合计 1,402,043,252 字节，约 1.31 GiB。

| 仓库 | CNB 镜像 | 分支 | LFS 对象 | 字节数 | 验收 |
|---|---|---:|---:|---:|---|
| CS149-Assignment1-Solution | [镜像](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/CS149-Assignment1-Solution) | 7 | 1 | 804002420 | Private；Git/LFS 恢复通过 |
| SCUT-ML | [镜像](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-ML) | 2 | 1 | 127460874 | Private；Git/LFS 恢复通过 |
| scut-bigdata-assgin1 | [镜像](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/scut-bigdata-assgin1) | 1 | 9 | 470579958 | Private；Git/LFS 恢复通过 |

## 冻结分支

只使用首次批次缓存的 GitHub 远端分支 SHA，执行前再次匹配。以下摘要对应私有清单内的完整 SHA；没有用本地领先分支替代，也没有改写提交。

| 仓库 | 分支 → SHA 摘要 |
|---|---|
| CS149-Assignment1-Solution | `main` → `a1ebbe5d9f77`；`prog1` → `07a5a30c3702`；`prog2` → `c66e6b3a7b4d`；`prog3` → `4e19548a3e19`；`prog4` → `dabf5cf11cf3`；`prog5` → `30e0acf051f5`；`prog6` → `6b3a1d231731` |
| SCUT-ML | `lab7` → `8af655b2bb9d`；`master` → `ceea54ac26d4` |
| scut-bigdata-assgin1 | `main` → `b90d990fc106` |

## 配置差异与工作状态

| 层级 | 本轮变化 |
|---|---|
| 三个源仓库 | 配置 diff 为空：remote、fetch/push URL、分支 upstream、LFS 设置、hook、Git 引用、索引和工作区保持原样 |
| 云端 | 在既定镜像命名空间新建三个 Private 仓库，上传精确分支与 LFS 对象；零标签 |
| 隔离副本 | 仅在私有目录设置显式 CNB Git/LFS 端点，隔离源配置；源 pre-push hook 和 clean filter 不执行 |
| 全局/HOME | 没有修改全局 Git 别名，没有 apply chezmoi，没有安装长期同步命令 |
| 日常 Git | 默认操作仍沿用源仓库原配置，不因此次备份自动双推或切换 CNB |

源状态比较覆盖三个工作树的全部文件/链接与模式，以及 Git 配置、HEAD、索引、引用、hook；前后摘要一致。没有执行会触发 LFS clean filter 的普通 source `git status`。

## 验证与审查

- Git 对象完整性：遍历每个冻结分支的全部可达历史；LFS 包含历史中已删除的文件版本。
- 独立恢复：全新 bare Git 仓库、空 LFS 缓存，无 alternates、无共享源缓存、无 GitHub 回退；从 CNB 拉取历史后重新枚举并比对清单，再逐个核对大文件大小与 SHA-256。
- 云端：上传后及恢复后核对精确分支 SHA、零标签、仓库 ID/路径、Owner、未冻结与 Private；另保存最新只读复核。
- 测试：8 项真实本地 Git/LFS fixture 及既有 19 项测试通过。fixture 覆盖历史 LFS、缺失/损坏、源 hook/clean filter 不运行、错误端点、源状态变化、真实接收端上传/恢复及删除接收对象后全新恢复失败。
- 独立审查：未发现 Critical；指出 clean-filter sentinel 与真实接收端缺对象 fixture 的证据缺口，已补齐。真实恢复结果由主执行者后续实测；审查者随后补核保存的恢复/最终源状态证据，确认与冻结清单及最新复核一致，未重复联网或重算大文件。
- 实际运行发现 `git lfs env` 会创建空缓存目录；初次恢复因此被过严的目录存在检查误拦。保留该次失败证据，以原生测试复现后修复为拒绝实际文件/链接或 alternates，8 项测试通过后用全新目录重试；没有重传分支或变更源仓库。

文档检查通过本轮新增链接与 `git diff --check`；backlog 中两处既有 managed-config 文档链接在本分支缺失，已记录于私有 `preexisting-doc-links.json`，本轮未修改无关链接。

## 扫描范围与证据边界

三个仓库均通过 Gitleaks 8.30.1 固定默认规则：选定历史 patch、全部可达 blob/commit、LFS 原始字节及其路径；没有复用其他仓库的秘密豁免。压缩归档未自动解包，二进制及编码内容受扫描器检测能力限制；零命中表示固定规则未命中，不作为秘密不存在的保证。此次验收证明当前备份可恢复，不证明平台未来持久性或权限不变。

## 证据、回退与清理

私有证据：`/home/yuming/.local/share/chezmoi/.git/recovery/cnb-lfs-backup-20261025/`。目录 0700、证据文件 0600；无令牌内容的可执行 askpass 桥接脚本曾用 0700，操作结束后删除。

| 记录 | 内容 |
|---|---|
| `authorization.json`、执行器版本 | 用户批准边界、上传/恢复执行器摘要；保留修复前版本，未部署为 HOME 工具 |
| `*/selected-source.json`、`inventory.json` | 原始冻结 SHA 与全部 Git/LFS 对象清单 |
| `*/scan.json` | 脱敏扫描结果和策略边界 |
| `*/source-state.before/prepared/after.json` | 源配置、引用、hook、索引和工作树不变证据 |
| `*/refs.*.json`、`metadata.*.json` | 云端分支、标签、身份及 Private 核查 |
| `*/download-inventory.json`、`recovery-isolation.json`、`recovery-lfs-check.json` | 独立恢复来源、隔离检查及逐对象核验范围 |
| `results.json`、`fresh-verification.json` | 逐仓终态与最新只读复核 |
| 测试日志、执行记录 | 原生测试 RED/GREEN、19 项测试及本次阶段日志 |

源配置未修改，无需本地配置回退。本轮不自动删除云端仓库、分支或 LFS；如需撤销上传，另行确认云端删除范围。传输/恢复临时副本用后清理，保留清单、日志与审计证据，源 LFS 缓存不动。

三个 LFS 暂停项本轮解除；此前其余 9 个待处理仓库不在本轮范围。包括 DragonOS 的源 remote 配置和历史上传状态均未修改。
