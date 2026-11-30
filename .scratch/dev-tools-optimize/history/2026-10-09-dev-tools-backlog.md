# 系统开发工具体验优化 Backlog

Record status: Migrated to per-ticket Markdown issues

Source: `docs/exec-plans/dev-tools-backlog.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> **历史记录快照：** 原总表已按 Matt skills 规则拆分为 [dev-tools-optimize/issues/](../migration.md#待办与已解决工单) 中一票一文件的本地工单。下文保留原正文供追溯；当前状态以各工单为准。

2026-10-09：按用户确认整理主线范围与状态。此表用于登记主题；具体格式覆盖、插件选型与实施步骤在对应主题展开时确定。

## 待推进

| ID | 主题 | 范围 | 状态 |
|----|------|------|------|
| DEV-01 | VS Code 系统开发常用文件格式编辑体验优化 | 合并原“系统开发常用文件格式的编辑支持”和“Makefile 编辑体验”；关注补全、说明、定义跳转、符号搜索及 snippets，并考虑插件开销 | Nix／CMake／DeviceTree／Kconfig 批次已验收并合入 `integrate/systemetic-dev-tools-optimize`；CUDA 基础编辑由用户确认完成；其他格式按需继续 |
| DEV-02 | Neovim 系统开发常用文件格式编辑体验优化 | 新建独立主题，关注系统开发常用文件格式的编辑支持；覆盖范围与具体配置待讨论 | 待推进 |
| DEV-03 | Agent runtime 配置与使用体验优化 | 首批考虑 Codex、Claude Code TUI；保留用户当前 CC Switch 管理优先级，后续明确与 chezmoi、独立 Skills 仓库的职责和配置写入边界；考虑配置复现、日常使用与开销优化，敏感值、认证及会话运行状态按仓库约束处理 | Backlog；用户暂不展开 |
| DEV-04 | Git CLI 配置与交互体验优化 | 2026-10-11 用户提出 Git CLI 配置需要调整；首个场景是希望分离 HEAD 时，`git checkout HEAD` 未进入 detached HEAD 的操作痛点。后续核查原生命令语义及现有配置／alias，再确定配置或操作入口的改法，具体范围待讨论 | Backlog |
| DEV-05 | Codex Memory 调优与记忆维护 | 2026-10-19 用户提出：调优 Memory，使 Codex 执行任务时更理解个人偏好、习惯与工作上下文。进阶需求：支持跨机器迁移复用、持续改进，并能识别和丢弃过时记忆；具体方案与验收标准待讨论 | Backlog |
| DEV-06 | Git 主仓别名切换与 CNB 备份 | 全局 insteadOf 负责主仓切换；GitHub 镜像保留 owner/repo，CNB 原生项目单独存放；双推留待逐项目配置 | 本轮实施完成；51 项统一三个 remote（含 3 项 LFS）；原剩余 12 项中已完成 6 项，3 项仍需备份条件、3 项来源不适用三入口改写；合入状态以 Git 历史为准 |
| DEV-07 | 新 CLI 的 Zsh 补全一键接入 | 2026-10-27 用户提出：为新 CLI 提供一键添加 completions 到 Zsh 配置的入口，并纳入 chezmoi 管理，减少手工接线。后续核查现有补全目录与加载顺序，再讨论补全获取／生成、更新与生效方式，同时评估 Shell 启动开销；命令形式与具体方案尚未确定 | Backlog；本轮仅登记 |
| DEV-08 | 跨机器命令行开发环境自动恢复 | 将 dotfiles 仓库发展为自包含、可迁移的命令行开发环境恢复入口：在全新 Windows／Linux 机器上，自动恢复所需软件依赖与配置，而不只同步 dotfiles。保留此前因 Windows 环境闭包过大而搁置的背景，具体平台分工和恢复范围待设计 | 重要长期目标；尚未排期，本轮仅登记 |
| DEV-09 | VS Code 配置同步的账号独立替代方案 | 面向 GitHub 账号受限、公司机器可能无法登录 Microsoft 账号的情景，管理 Settings Sync 当前覆盖的九类内容，尽可能还原现有同步体验；覆盖能力、同步机制及与 chezmoi 的分工待核查 | 重要待办；本轮仅登记 |

### DEV-01 已完成批次与整合记录（2026-11-05）

- Nix、CMake、DeviceTree、Kconfig 已完成真实 Default／WSL 验收；规格和实施计划随 `feat/vscode-system-editing` 合入 `integrate/systemetic-dev-tools-optimize`。见[规格](../../vscode-system-formats/spec.md)、[完成计划](../../vscode-system-formats/history/2026-10-17-vscode-system-formats.md)及[验收结果](../../../docs/generated/vscode-devicetree-client-acceptance.md)。
- CUDA 基础编辑插件由用户于 2026-10-27 确认已配置完成；本次合入只记录该确认，没有新增 CUDA 配置，也不处理工具链维护。GPU 调试与性能分析未纳入本轮实施范围。
- 本次使用普通 merge 保留四个已发布功能提交，不重写共享历史、不推送、不执行 HOME apply。此前验收报告中的“尚未合入”保留为当时快照，当前整合状态以本条和 Git 历史为准；更广泛的格式覆盖仍可按实际需求继续。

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

### DEV-08 长期目标与待澄清边界（2026-10-30）

- 用户目标：获取另一台全新 Windows／Linux 机器后，能够通过本仓库自动化还原自己的命令行开发环境；环境迁移能力是持续存在的需求。
- 历史背景：此前已尝试推进，但 Windows 命令行开发环境不仅涉及配置文件，还涉及相关软件的安装，依赖闭包过大，因此搁置；搁置不代表取消。
- 后续设计需盘点软件依赖与配置的对应关系、全新机器上的引导前提、凭据接入和恢复后的可用性验收，并确定分阶段交付范围。自包含的具体边界、Windows 原生环境与 WSL 的职责、包管理及安装方案均未选定。
- 当前部署仍仅支持 Linux Server／WSL，Windows（含 Git Bash）禁止 apply。本条登记不修改该约束；若未来方案需要扩展部署边界，应先形成并批准规格，再同步仓库约束和架构文档。
- 敏感配置仍以 1Password 为 source of truth，独立仓库及认证／运行状态沿用既有管理边界；本轮不安装软件、不修改真实机器配置。

### DEV-09 使用背景与体验目标（2026-11-02）

- 用户背景：GitHub 账号被封引发对 Settings Sync 稳定性的担忧；目前已使用 Microsoft 账号登录同步，但公司电脑可能无法登录该账号。此处记录风险与使用条件，不认定当前 Microsoft 同步已发生故障。
- 目标：提供不以登录 GitHub／Microsoft 账号为前提的配置管理方式，尽可能保留现有 Settings Sync 的跨机器恢复与日常同步体验，而非只做一次性导出备份。
- 以用户截图中的九类内容作为逐项核查清单：设置、键盘快捷方式、代码片段、任务、MCP 服务器、UI 状态、扩展、个人资料（Profiles）、提示和指令。各项可迁移程度、自动化程度与体验差异需明确，不预先承诺完全等价。
- 后续需核查现有配置来源及 Windows／WSL、不同 Profile 和机器专属设置的作用范围，讨论同步触发、变更冲突、恢复及与仍在使用的 Settings Sync 共存或切换的方式；尚未选择插件、服务或实现方案。
- 敏感值与认证状态遵循既有管理边界；MCP 等配置需区分可同步定义与秘密。UI 状态的可迁移范围单独研究，不将整份运行时数据库直接纳入 chezmoi；当前 Windows 禁止 apply 的约束保持不变。
- 与 DEV-08 的整机开发环境恢复关联，但独立追踪 VS Code 日常同步体验；与 DEV-01 的文件格式编辑能力优化区分。本轮只登记需求，不修改 VS Code 配置、同步开关或登录状态。

## 已解决

| 主题 | 收尾依据 |
|------|----------|
| Bash／Zsh／POSIX sh 编辑体验 | 用户确认已解决；已知解析限制保留，后续具体问题单独处理 |
| VS Code 插件启动优化 | 用户确认已解决；结束本轮专项优化，保留不维护本地侵入式插件补丁的约束 |
| 统一 `config <tool>` 配置编辑入口 | 用户确认已搞定；实现与验证记录见[规格](../../managed-config-command/spec.md)及[实施计划](../../managed-config-command/history/2026-10-09-managed-config-edit.md) |

“已解决”记录用户对体验主题的收尾决定；Git 合入状态以实际分支为准。Herdr／WezTerm 专项问题继续由[技术债清单](../../index.md#工单)追踪。

### DEV-06 批次执行与最新工作入口（2026-10-24）

以下记录首次批次执行事实：当时固定 github:/cnb:，origin 使用 work:owner/repo，经 owner 特例映射至扁平 CNB 目录；单端 CNB。已有 both 兼容入口保留，不作为默认路由。后续已按上文设计完成 42 项仓库转移与别名切换，见[迁移报告](../../../docs/generated/2026-10-24-cnb-mirror-migration-result.md)。

58 项检查完毕：41 个仓库的新建私有 CNB 备份（87 个 GitHub 远端快照分支）与 dotfiles 仅配置迁移完成；8 个疑似敏感、3 个 LFS、3 个无快照、1 个浅克隆、1 个既有 CNB 命名空间冲突暂停。本 session 没有向 GitHub 推送，没有上传标签/本地领先分支。已有公开仓库按用户补充指示保持公开。

首次备份遗留上述暂停项和贡献旧日期回填验证，独立于主仓切换设计；邮箱读取权限 403，未改账号。完整名单、扫描边界、配置 diff 和回滚见[批次报告](../../../docs/generated/2026-10-24-github-cnb-batch-result.md)。本 topic 已由用户改名为 feat/github-hot-backup-config，未自动合入其他分支。

DragonOS 已由用户手动修正至 github.com/mistcoversmyeyes/DragonOS，不计入自动迁移 42 项；其本地 origin 与敏感历史上传暂停状态保留。

后续状态：四个疑似敏感仓库已由用户批准私有原样备份，见[复核与结果](../../../docs/generated/2026-10-24-cnb-private-backup-review.md)；45 个符合原 GitHub-origin 条件的就绪仓库已统一为 origin/github/cnb-mirror，见[统一报告](../../../docs/generated/2026-10-24-git-remote-standardization.md)。原 Codeup 来源的 MCPRewrite 本轮跳过，其他 12 个未完成备份仓库保持原配置。

2026-10-25：三个 LFS 暂停项已完成 CNB 私有备份与独立空缓存恢复，10 个分支、11 个 LFS 对象通过；本轮按用户要求保留源 remote/LFS/分支配置，未纳入三个 remote 的统一。其余 9 项待处理，见[结果报告](../../../docs/generated/2026-10-25-cnb-lfs-backup-result.md)。

2026-10-25 remote 续行：原 12 项已逐项复核，三个 LFS 仓库在用户明确批准默认 LFS 随 work: 切换后补齐三个 remote；累计统一 48 项。另 6 项备份门槛待解除，CMU15-445Lab / deb-downloader / vllm-omni 三项因 origin 来源关系不适用，不应继续作为“漏改 origin”处理。DragonOS 已自行采用 work:，但尚缺 16 个冻结个人分支；master 在 CNB 已向前演进。本轮未上传、未改其他九项配置，见[逐仓核查与剩余动作](../../../docs/generated/2026-10-25-remaining-remote-standardization.md)。

2026-10-26：按用户具体确认，DragonOS 保持公开补齐 16 个冻结个人分支，CubeSandbox/orca 新建私有镜像并备份；三项均独立恢复、补齐三个 remote，累计 51 项。剩余实际门槛为 harness-forge 两个祖先对象缺失，以及 MicroserverAndContainer-Resource / SICP-Lisp-ZhCN 缺可信远端快照；其他三项仍按来源关系排除。见[备份与收尾报告](../../../docs/generated/2026-10-26-three-repository-backup-result.md)。
