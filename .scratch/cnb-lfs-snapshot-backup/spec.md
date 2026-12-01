# 三个 LFS 仓库的 CNB 单端备份

Spec status: Current

Source: `docs/specs/2026-10-25-cnb-lfs-snapshot-backup-design.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

日期：2026-10-25。分支：`feat/github-hot-backup-config`。状态：Implemented；三个仓库的 Git/LFS 均已私有备份并完成独立恢复。[结果](../../docs/generated/2026-10-25-cnb-lfs-backup-result.md)；[完成计划](history/2026-10-25-cnb-lfs-snapshot-backup.md)。

## 目的与边界

将此前因 LFS 暂停的三个仓库备份到 CNB，使其 GitHub 分支快照及历史大文件可独立恢复。用户已选择保留原生 LFS，并确认本轮只向 CNB 上传，不切换本地日常托管地址。

本规格是一次性备份任务，独立于[全局主仓别名配置](../git-url-aliases-cnb-backup/spec.md)；不扩展全局配置职责，不安装日常同步工具。

## 来源与已核查现状

来源为首次批次 `recovery/cnb-batch-20261024/repos/*/selected-source.json` 中冻结的 GitHub 远端分支 SHA。2026-10-25 再次核对，三个仓库的对应 origin 跟踪引用仍与冻结记录一致。备份包含这些 SHA 的全部可达历史，不使用本地领先分支替代。

| GitHub 仓库（owner 均为 mistcoversmyeyes） | 分支 | 唯一 LFS 对象 | 总字节数 |
|---|---|---:|---:|
| scut-bigdata-assgin1 | main | 9 | 470579958 |
| SCUT-ML | lab7、master | 1 | 127460874 |
| CS149-Assignment1-Solution | main、prog1 至 prog6 | 1 | 804002420 |

三个仓库全部 11 个历史 LFS 对象均在本机缓存中，大小和 SHA-256 已逐个校验通过。当前均无工作区 `.lfsconfig`，均存在含 `git lfs pre-push` 的活动 hook；这不表示 hook 中其他内容已审查，也不表示历史和 LFS 内容的秘密扫描已经通过。

CNB 目标为 `https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/<repo>`，新建仓库统一私有。CNB 官方[定价文档](https://docs.cnb.cool/zh/saas/pricing.html)列明 LFS 计入对象存储；三个仓库合计约 1.31 GiB。实际权限、额度和传输能力由执行验收确认，不用文档支持替代实际下载测试。

## 方案取舍

- **已选：保留 LFS、从本机缓存上传 CNB。** 保持 Git 提交 SHA 和指针不变，可完整保留历史；需要分别验证 Git 引用和 LFS 内容。
- 只上传 Git 指针：无法独立恢复大文件，不满足备份目的。
- 转换为普通 Git 文件：需要改写历史，违背原样备份边界。

原始大文件已完整存在本机，本轮不从 GitHub 获取，也不向 GitHub 写入。

## 上传与本地保留契约

- 仅上传以上 10 个分支快照及历史引用的 11 个 LFS 对象；不上传标签、其他本地分支或其他缓存对象。
- 保留源仓库全部 remote、fetch/push URL、分支 upstream、LFS 配置、hook、Git 引用、索引和工作区文件；不新增临时 CNB remote，不执行全局 chezmoi apply。
- 实现选择：使用私有隔离 bare 仓库完成上传，以明确的 CNB HTTPS 地址和本次命令配置确定目标；读取源 Git 对象与 LFS 缓存，不修改源仓库。凭据沿用现有认证机制，不写入 URL 或版本化文档。
- 隔离仓库只引入冻结 SHA，不复制源仓库 Git 配置和 hook；审查有效 Git/LFS 端点，两个端点均必须属于本次 CNB 目标。禁止把默认 origin 或源仓库 LFS 地址当作上传端点。
- 先完成 Git 对象完整性、历史内容与 LFS 原始对象的秘密扫描，再创建或上传目标。遵循既有扫描策略，记录扫描范围和归档/二进制内容的可见性限制；发现疑似秘密则暂停对应仓库，脱敏汇报，不自动清洗或继承其他仓库的豁免。
- 先显式上传选定 LFS 对象，再精确推送冻结分支 SHA；不执行源仓库 hook，不关闭源仓库安全设置，不使用强推、mirror push、自动标签或删除操作。
- 创建前及上传前核对目标身份、私有性、现有分支和标签；名称冲突、非快进或额外内容需要停下复核。LFS 上传与 Git 分支发布分开记录，不承诺事务原子性。

## 验收与失败处理

1. 上传前冻结清单与源状态，复验 11 个对象的哈希/大小和所选 Git 历史完整性。只读检查不得调用可能触发 LFS clean filter 写缓存的普通 status；源配置、引用、索引、hook、工作区通过读取和摘要比对保护。
2. 逐仓创建或核实私有目标；成功上传对应 LFS 对象和精确分支，复查远端 SHA 与标签范围。
3. 使用全新的空 Git/LFS 缓存，仅从 CNB 取回这 10 个分支和完整历史；禁止共享源缓存、Git alternates 或 GitHub 回退，遍历历史重新生成 LFS 清单并校验全部 11 个对象的大小/SHA-256。
4. 再核对三个源仓库的配置、引用、hook、索引和工作区均未改变；备份完成不改变以后默认 push 的行为。
5. 每仓库单独记录成功、暂停或失败阶段。发生失败时保留已上传状态供重试，不自动删除云端仓库、对象或分支，不将部分完成算成完整备份。

私有证据存放于 common gitdir 的新建 recovery 子目录，目录 0700、文件 0600；保留冻结 SHA、LFS 清单、脱敏扫描结果、端点检查、云端引用、下载校验和源状态摘要。版本化结果报告只含脱敏汇总。隔离测试副本用完清理，保护真实仓库和证据。

## 留给实施者

隔离仓库布局、原生 Git/LFS 命令组合、复用现有扫描器的方式、重试参数及证据文件名属于实现选择；不扩大仓库/分支范围，不修改源配置，不引入长期维护工具。规格获批后编写实施计划，再进行上传；本文件的现状表不是上传完成报告。
