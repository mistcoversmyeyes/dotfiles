# 06: Git 主仓别名切换与 CNB 备份

Status: needs-triage
Type: task
Legacy ID: DEV-06
Blocked by: None
Source: `docs/exec-plans/dev-tools-backlog.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> 由系统开发工具体验优化 Backlog 迁入；本轮 51 项仓库统一与 3 项 LFS 备份已实施完成，保留 3 项剩余备份条件门槛、3 项来源例外说明以及按项目双推的后续评估，分诊时复核是否继续处理剩余门槛，None 表示原记录未登记阻塞票。

## 原始记录

- **范围：** 全局 insteadOf 负责主仓切换；GitHub 镜像保留 owner/repo，CNB 原生项目单独存放；双推留待逐项目配置。
- **原状态：** 本轮实施完成；51 项统一三个 remote（含 3 项 LFS）；原剩余 12 项中已完成 6 项，3 项仍需备份条件、3 项来源不适用三入口改写；合入状态以 Git 历史为准。

### DEV-06 当前设计范围

- 全局只维护固定 `github:`／`cnb:`／`cnb-mirror:` 和可切换 `work:`；仓库 origin 使用 `work:<owner>/<repo>.git`。
- 目标镜像路径为 `mistcoversmyeys/github.com/<owner>/<repo>`；CNB 原生项目使用该层级之外的路径与固定 `cnb:` 前缀。
- 当前不新增 pushurl、推送模式开关或后台同步；以后双推按项目配置，不属于全局别名设计。
- 42 项既有备份已迁入镜像 owner 层级；全局别名已部署，临时规则已清理。范围及契约见[spec](../../git-url-aliases-cnb-backup/spec.md)。
- 早期 both／默认双推设想已被上述设计替代；首次抢救事实见[抢救记录](../../../docs/generated/2026-10-24-dotfiles-cnb-rescue.md)。

### DEV-06 实施结果与整合记录（2026-10-27）

- 用户确认本轮实施完成，并明确批准将已发布的 DEV-06 历史重整、rebase 后合入 `integrate/systemetic-dev-tools-optimize`。整理前 topic 为 `feat/github-hot-backup-config` 的 `37945d7`；按“别名配置、备份实现与测试、规格及验收记录”归为三个原子提交，保留私有恢复 bundle；本次不 push 或 force-push。
- 本节与上文最终设计替代 2026-10-23 的默认双推草案。当前工作入口为 `origin=work:<owner>/<repo>.git`，固定平台入口为 `github` 与 `cnb-mirror`；不新增自动双推、后台同步或日常 Git 包装器。Submodule 保持单一克隆来源，失效时手动修改；凭据沿用独立认证机制，不写入 URL 或版本库。
- 按实现分支截至 2026-10-26 的结果记录：累计 51 个符合条件的仓库统一 remote；三个 LFS 仓库完成独立空缓存恢复验收。备份按冻结的 GitHub 远端分支快照执行，不等同于全部本地分支／标签均已上传。本次整理只运行隔离测试和离线配置验证，不重新执行云端备份或 HOME apply。
- 遗留项保留：`harness-forge` 缺失浅边界父提交；`SCUT-MicroserverAndContainer-Resource`、`SICP-Lisp-ZhCN` 待恢复可信远端快照；`CMU15-445Lab`、`vllm-omni`、`deb-downloader` 因来源／上游关系不套用本轮个人 origin 统一规则，不能记为全部备份完成。
- 交付包含[规格](../../git-url-aliases-cnb-backup/spec.md)、[首次备份完成计划](../../git-url-aliases-cnb-backup/history/2026-10-24-git-url-aliases-cnb-backup.md)、[LFS 完成计划](../../cnb-lfs-snapshot-backup/history/2026-10-25-cnb-lfs-snapshot-backup.md)与[最新收尾报告](../../../docs/generated/2026-10-26-three-repository-backup-result.md)；下文批次记录按日期保留历史事实。

### DEV-06 批次执行与最新工作入口（2026-10-24）

以下记录首次批次执行事实：当时固定 github:/cnb:，origin 使用 work:owner/repo，经 owner 特例映射至扁平 CNB 目录；单端 CNB。已有 both 兼容入口保留，不作为默认路由。后续已按上文设计完成 42 项仓库转移与别名切换，见[迁移报告](../../../docs/generated/2026-10-24-cnb-mirror-migration-result.md)。

58 项检查完毕：41 个仓库的新建私有 CNB 备份（87 个 GitHub 远端快照分支）与 dotfiles 仅配置迁移完成；8 个疑似敏感、3 个 LFS、3 个无快照、1 个浅克隆、1 个既有 CNB 命名空间冲突暂停。本 session 没有向 GitHub 推送，没有上传标签/本地领先分支。已有公开仓库按用户补充指示保持公开。

首次备份遗留上述暂停项和贡献旧日期回填验证，独立于主仓切换设计；邮箱读取权限 403，未改账号。完整名单、扫描边界、配置 diff 和回滚见[批次报告](../../../docs/generated/2026-10-24-github-cnb-batch-result.md)。本 topic 已由用户改名为 feat/github-hot-backup-config，未自动合入其他分支。

DragonOS 已由用户手动修正至 github.com/mistcoversmyeyes/DragonOS，不计入自动迁移 42 项；其本地 origin 与敏感历史上传暂停状态保留。

后续状态：四个疑似敏感仓库已由用户批准私有原样备份，见[复核与结果](../../../docs/generated/2026-10-24-cnb-private-backup-review.md)；45 个符合原 GitHub-origin 条件的就绪仓库已统一为 origin/github/cnb-mirror，见[统一报告](../../../docs/generated/2026-10-24-git-remote-standardization.md)。原 Codeup 来源的 MCPRewrite 本轮跳过，其他 12 个未完成备份仓库保持原配置。

2026-10-25：三个 LFS 暂停项已完成 CNB 私有备份与独立空缓存恢复，10 个分支、11 个 LFS 对象通过；本轮按用户要求保留源 remote/LFS/分支配置，未纳入三个 remote 的统一。其余 9 项待处理，见[结果报告](../../../docs/generated/2026-10-25-cnb-lfs-backup-result.md)。

2026-10-25 remote 续行：原 12 项已逐项复核，三个 LFS 仓库在用户明确批准默认 LFS 随 work: 切换后补齐三个 remote；累计统一 48 项。另 6 项备份门槛待解除，CMU15-445Lab / deb-downloader / vllm-omni 三项因 origin 来源关系不适用，不应继续作为“漏改 origin”处理。DragonOS 已自行采用 work:，但尚缺 16 个冻结个人分支；master 在 CNB 已向前演进。本轮未上传、未改其他九项配置，见[逐仓核查与剩余动作](../../../docs/generated/2026-10-25-remaining-remote-standardization.md)。

2026-10-26：按用户具体确认，DragonOS 保持公开补齐 16 个冻结个人分支，CubeSandbox/orca 新建私有镜像并备份；三项均独立恢复、补齐三个 remote，累计 51 项。剩余实际门槛为 harness-forge 两个祖先对象缺失，以及 MicroserverAndContainer-Resource / SICP-Lisp-ZhCN 缺可信远端快照；其他三项仍按来源关系排除。见[备份与收尾报告](../../../docs/generated/2026-10-26-three-repository-backup-result.md)。

## Comments

- 2026-11-27：自 `docs/exec-plans/dev-tools-backlog.md` 迁入，保留原编号 `DEV-06`、全部批次历史事实与 3 项剩余备份门槛；默认标为 `needs-triage`。
