> 历史快照：首次 CNB 批量备份执行时的规格，整理前来源为 `eace045`。仅用于追溯当次授权与旧命名空间；当前配置规范见[主仓切换设计](../specs/2026-10-24-github-cnb-repository-backup-design.md)。

# 全局 Git URL 前缀别名与 GitHub 快照备份 CNB 设计

状态：Implemented with exceptions。用户批准的批次已执行；41 个仓库完成备份、dotfiles 仅迁移配置，8 个疑似敏感与 8 个其他例外暂停。详见[执行结果](../generated/2026-10-24-github-cnb-batch-result.md)。
日期：2026-10-24。主题：DEV-06。分支：`feat/dotfiles-cnb-backup`。

## 目标与边界

GitHub 账号当前不可用。将本机保存的 GitHub 远端分支快照备份到 CNB，并以 Git 原生 URL 前缀别名统一管理平台地址。全局集中维护基址和命名空间映射，各仓库只保存别名加 owner/repo 路径。origin 使用 work: 工作别名，分支仍跟踪 origin；当前 work: 指向 CNB，以后集中替换映射即可转回 GitHub。github:、cnb: 固定表示各自平台。以后双推仍需明确配置两个 pushurl，不把一对一的 URL 重写当作一对多推送。

本 session 实际推送只允许 CNB。首次备份始终显式使用核查后的 cnb 单端目标，不用默认 `git push`、`git push origin` 或 `git push both` 执行备份，禁止向 GitHub 发起推送。未来双推仅记入设计，本轮不启用 GitHub 推送目标。本轮不安装后台同步、定时任务或仓库 hook，不迁移 Issue、PR、Release 附件及平台 fork 关系。

## 已确认的选择

- 发现范围为整个 `/home/yuming`，包含隐藏目录、嵌套仓库和 worktree；遍历不跟随目录符号链接，不扫描 Windows 用户目录。多个 worktree 按 Git common directory 去重。
- 候选仓库必须有同一个有效 remote URL 同时包含 `github` 和 `mistcoversmyeyes`，且解析后的主机确实是 `github.com`。检查 fetch 和 push URL。关键词也可出现在仓库名中，所以 LearningOS 的两个个人课程仓库保留。
- 首次上传来源仅为匹配 GitHub fetch remote 的本机远端跟踪分支。实际 remote 可以叫 `origin`、`fork`、`selfstudy` 或 `github`。
- 不上传本地分支。即使同名本地分支有额外提交，也仅使用远端快照的提交。不用本地分支补齐缺失快照。
- 不上传任何标签，不添加前后缀，不删除 CNB 已有标签，也不自动携带附注标签。
- 新仓库统一私有，目标为 `https://cnb.cool/mistcoversmyeys/<GitHub 仓库原名>`。组织名取现有个人组织，保留其实际拼写。
- 疑似敏感内容命中的整个仓库暂停处理；其他仓库继续，最终用表格汇总。不自动清洗历史，不验证密钥有效性，不输出原始秘密。
- `origin` 统一作为当前工作入口，其 URL 为 work:<GitHub owner>/<repo>.git；`github` 使用 github:<GitHub owner>/<repo>.git，`cnb` 使用 cnb:mistcoversmyeys/<repo>.git。work: 的 owner 是逻辑来源身份，通过全局映射转换为实际平台组织；路径不必与 CNB 组织同名。其他 GitHub 上游命名为 upstream，阿里云来源命名为 codeup。自己的工作分支跟踪 origin，不另用 pushDefault／pushRemote 维护平台切换模式。
- Submodule 克隆来源不变；父仓库备份不替代子模块备份。自身符合候选条件的子模块作为独立 Git 仓库检查。

## 方案与取舍

用户已选择以原生 insteadOf 前缀别名为核心的架构，集中维护 work: 的平台映射，替代逐仓库反复改写真实 URL。固定 origin 双推会在 GitHub 不可用时持续报错；额外用 pushDefault／pushRemote 切换模式增加路由层；多仓库工具或常驻包装程序对前缀替换并非必要。保留特殊仓库原 origin 名称的方案也不采用，以统一日常入口。

执行方式由实现方建议：一次性批处理，明确列出每个 GitHub 快照的提交 SHA 与 CNB 目标分支，然后调用原生 Git 推送。它能精确限制首次上传范围，不需要常驻程序。`--mirror` 会纳入不属于本轮的引用并可能删除目标引用，不能满足所选范围；平台从 GitHub 在线导入不能作为当前依赖。

这里的“CNB 追踪 GitHub”是本轮数据来源规则，不承诺配置 remote 后自动持续同步所有协作者的分支。以后日常 origin 双推只复制本次实际推送的分支。长期备份调度另行设计。

## 全局前缀别名架构

### 职责与存放位置

- 全局只保存平台基址和命名空间转换，不定义所有仓库共用的完整 remote URL。
- 仓库保存自身 remote 名称和别名路径；分支保存 origin/<branch> 跟踪关系。改平台只替换 work: 的映射。
- 实现方建议：在 chezmoi source 新增 `dot_config/git/url-aliases.gitconfig`，部署到 `~/.config/git/url-aliases.gitconfig`；由受管 `dot_gitconfig` 的 include.path 引入。非敏感映射由 chezmoi 管理，认证仍使用现有凭据机制。
- 默认只重写 work:、github:、cnb: 专用逻辑前缀，不全局改写原始 GitHub URL；固定平台入口不随 work: 切换。平台别名可在普通 Git clone 等命令中使用，用户不需要安装新 CLI。
- 本轮不创建交互式切换工具、额外状态文件、Git 包装器或守护进程。编辑受管映射文件并 apply 是本轮维护入口。

### 当前 CNB 模式

```gitconfig
[url "git@github.com:"]
    insteadOf = github:

[url "https://cnb.cool/"]
    insteadOf = cnb:

[url "https://cnb.cool/mistcoversmyeys/"]
    insteadOf = work:mistcoversmyeyes/
    insteadOf = work:LearningOS/
```

一个仓库的 URL 示例：

```text
origin = work:mistcoversmyeyes/DADK.git
github = github:mistcoversmyeyes/DADK.git
cnb    = cnb:mistcoversmyeys/DADK.git
```

LearningOS 仓库的 origin 保留 work:LearningOS/<repo>.git，解析后同样落到 CNB 现有个人组织，不要求 CNB 存在 LearningOS 组织。58 个候选按 owner 转换后，目标仓库名暂未发现冲突；实际执行前再次验证。一旦不同逻辑来源映射到相同 CNB 路径，暂停相关项，不自动改仓库名或合并历史。

这里只为已知源 owner 显式登记 work: 规则，不在 CNB 模式保留一个指向 GitHub 的通用 work: 兜底。新增 owner 时登记对应映射；迁移前解析结果必须是计划中的 CNB 目标，未覆盖项不能进入自动迁移。

### 未来 GitHub 模式

保留 github: 和 cnb: 固定规则，移除上述 work: 的 CNB 规则，增加：

```gitconfig
[url "git@github.com:"]
    insteadOf = work:
```

work: 后面的原始 owner/repo 此时直接对应 GitHub 路径。切换要替换整组 work: 规则；只追加短前缀会被旧的长前缀覆盖。Git 使用最长匹配前缀；不依赖规则顺序或同长度规则竞争。所有 work: 规则同时存在于一份文件，预览和验证后整体更新。

insteadOf 只做前缀重写，不递归解析 work: → cnb: → 实际地址，所有规则直接指向真实基址。本轮已经离线验证直接映射和非递归边界。它不创建组织／仓库、不自动同步内容，也不提供 fetch 故障切换。

### 部署与验证顺序

1. 先保存实际原始配置与源快照身份，检查现有全局／条件 include、URL 重写规则及相同逻辑前缀是否冲突。
2. 先在隔离 Git 配置中验证固定平台别名、两类 work: owner、模式切换和原始 GitHub URL 不受影响。`git config --get remote.origin.url` 用于查看存储值，`git remote get-url` 用于核对重写后的有效地址。
3. 实现并预览 chezmoi 两个受管 Git 文件的目标差异。只部署所需全局 include 和映射；与现有 HOME/source 存在不相关差异时先报告，不能从该 worktree 全量 apply HOME。
4. 映射生效并确认有效目标后，才迁移通过检查的仓库 remote 为别名。上传仍只使用解析核查后的 cnb 单端，不经 work: 或任何 GitHub 目标；不把别名写进项目 .gitmodules 或提交给其他协作者。
5. 验证 source-state 与 HOME 一致，固定 github: 仍解析为 GitHub，cnb: 与当前 work: 解析为既定 CNB 路径。恢复模式和配置时保持仓库 URL 与映射互相兼容。

## 只读盘点基线

最初遍历 525,796 个目录，发现 240 个候选位置，196 个可识别的独立 Git 仓库；21 个候选不能识别为有效仓库，目录读取错误为 0。Git 元数据内部未初始化／无 checkout 的独立子模块存储及符号链接外部目标，不视为已经完整盘点。

匹配关键词和 GitHub 主机的有 58 个仓库，分别对应 58 个 GitHub 仓库身份；56 个属于个人用户名，2 个属于 LearningOS 且仓库名包含用户名。已有 origin 与目标 GitHub 相符的 53 个，无 origin 的 2 个，origin 指向其他来源的 3 个。

最新分支检查发现：54 个仓库有匹配远端快照，共 129 个非符号分支引用，其中 1 个为浅克隆；4 个没有匹配快照。以上只是元数据盘点，不是敏感扫描或上传验收结果。

| 特殊情况 | 仓库 | 默认处理（实现方建议） |
|---|---|---|
| 已完成独立抢救、无 GitHub 快照 | dotfiles | 保留 CNB 现有备份；本轮调整 origin 为 CNB 工作入口，工作分支从 cnb 跟踪迁至 origin，不重新上传本地分支 |
| 无匹配快照 | SCUT-MicroserverAndContainer-Resource、SICP-Lisp-ZhCN、CMU15-445Lab（`CMU15-445_22Fall` checkout） | 暂缓新建和配置，列入待处理，绝不以本地分支替代 |
| 浅克隆 | harness-forge | 暂缓上传和配置，列出历史不完整的边界；不依赖无法访问的 GitHub 自动补全 |

经后续检查仍符合条件的最多 53 个完整、有快照仓库进入正常批处理。执行前重新读取 remote 和源引用；仓库状态有变化时重新核查该项，不直接沿用旧快照。

盘点清单与 SHA 基线保存在私有本地证据目录 `.git/recovery/cnb-batch-20261024/`；不将 Token、完整认证配置、工作区文件或历史 bundle 提交到文档仓库。

## 每个仓库的执行规则

### 1. 身份、状态和命名

1. 固定 common directory、源 GitHub 仓库身份、匹配的 fetch remote 和目标 CNB 路径；来源不唯一或目标冲突则暂停该仓库。
2. 同源多个 remote 的同名分支 SHA 一致时去重，不一致时暂停并报告。排除远端 `HEAD` 等符号引用。
3. 保留未提交文件、暂存区、工作分支、所有本地分支及其提交，不 checkout、reset、commit 或改写历史。记录原有 Git config、引用映射及各 worktree 的状态，供验证和定向回滚。
4. 只改变 remote 路由及相关分支配置。已有 `github`、`cnb`、`upstream`、`codeup` 名称与所需身份冲突时暂停，不静默覆盖。
5. 先固定 GitHub 远端快照的 SHA 与原分支名，再迁移命名。原 GitHub 个人来源迁至 `github`，原 GitHub 上游 origin 迁至 `upstream`，原阿里云 origin 迁至 `codeup`。原本跟踪选中个人 GitHub 仓库或对应 CNB 仓库的工作分支改为跟踪 origin，保留 branch.merge 的分支名；其他上游跟踪关系随原来源迁名。必要工具的引用按同样规则迁移。无法可靠迁移的定制引用单独报告，不把其他上游分支静默改成跟踪个人副本。

### 2. 上传前检查

- 只扫描计划上传的分支快照及其可达历史，包括相关 Git blob 和提交元数据；不能只查工作区或最近一个版本。扫描工具、版本、规则和跳过项进入证据；复用相同对象扫描结果以控制大仓库开销。
- 检查 Token、私钥、含凭据 URL 等；命中仅记录仓库、对象／路径、规则及必要提交位置，不保存原值到报告。零命中只代表本次规则未命中，不宣称不存在任何秘密。
- 检查对象完整性、浅克隆、partial clone／缺失对象、LFS 指针及对应对象是否可用。无法完整备份的仓库暂停，不把 Git 指针上传成功当作 LFS 内容完整。
- 敏感仓库在任何新建、remote 改写和上传前暂停。其他失败按仓库隔离，汇总后继续下一项。

### 3. CNB 与 remote 配置

复用现有 `CNB_ACCESS_TOKEN` 和 HTTPS credential helper，运行时验证 CNB 权限。Token 不进入 remote URL、argv、文档和版本库。

先检查目标仓库：不存在时创建私有仓库；存在时核对身份、可见性、分支和权限。用户补充批准：已有公开仓库保持公开并允许复用，不自动改可见性；新建仓库仍为私有。已有分支只允许新增或快进；不同历史、不允许的非快进以及同名冲突均暂停，禁止强推或删除引用。

| Remote | Fetch | Push |
|---|---|---|
| origin（当前） | work:<源 owner>/<repo>.git，解析为 CNB | 同一别名；不设置额外 pushurl，复用 url |
| github | github:<源 owner>/<repo>.git，固定解析为 GitHub | 同一 GitHub 别名 |
| cnb | cnb:mistcoversmyeys/<repo>.git，固定解析为 CNB | 同一 CNB 别名 |
| upstream／codeup | 原有上游来源 | 保留其原本单端含义 |

自己的工作分支只跟踪一个 upstream：origin/<原分支名>，origin 当前指向 CNB。分支提交与合并策略不变，其他 upstream／codeup 来源的跟踪关系保留；这些非个人来源分支不强制纳入 origin 日常工作流。新建无跟踪分支按原生 Git 规则工作。

除已列明的全局别名 include 外，行为设置仅改仓库级配置：保留 `push.default=current` 的当前分支语义，关闭自动携带标签和递归子模块推送。审计并清理本轮目标仓库中妨碍 origin 入口的 remote.pushDefault／branch.pushRemote 覆盖项，不新增另一层平台路由；逐项记录变化。如果全局／条件 include 的路由或特殊分支定制无法在上述约定下处理，则暂停该项并报告，不为它静默添加新的路由层。

未来由用户另行决定切换：整体替换全局 work: 映射。GitHub 单端模式下，一条 work: 到 GitHub 基址的规则即可恢复原 owner/repo，无需修改仓库 origin 或逐分支更换 upstream。若以后启用双推，再为 origin 显式配置 github: 与 cnb: 两个 pushurl；只改 work: 映射不能自动增加第二个推送目标。本轮不启用双推。

Git 允许一个 remote 有多个普通 url 和 pushurl；fetch 只使用第一个普通 url，不自动多源拉取或自动切换，push 使用所有 pushurl（没有 pushurl 时使用普通 url）。本设计 origin 始终只有一个普通 url；当前不设置冗余 pushurl，未来双推时再显式设置两项。若需同时查看两平台，使用 `git fetch --multiple github cnb`，各自的跟踪引用分开保存。

双推保持原生错误语义：任一目标失败时命令可以失败，另一端已完成的推送不回滚；不会自动把失败的 GitHub 操作伪装成成功。本 session 只显式向经核对的 CNB 单端 URL 推送。

现有 `both` 兼容入口保留，不自动删除；新的仓库不要求创建冗余 both remote。

### 4. 精确推送与验证

- 从获核查的 GitHub 快照 SHA 映射到 CNB `refs/heads/<原分支名>`，不从 `refs/heads/*` 批量推送；不推 `refs/remotes/*` 命名空间、符号 HEAD、备份引用和标签。
- 显式关闭 follow-tags 和递归子模块推送；核查目标 remote 没有额外 push URL、mirror 或定制 refspec 扩大范围。不得通过 GitHub、origin 或 both 进行初次上传。
- 不使用 `--force`、镜像推送或自动删除；CNB 不存在于快照中的已有分支和标签保留。这是本轮的非破坏性默认值，不定义以后删除同步策略。
- 新仓库的默认分支优先使用已知 GitHub remote HEAD；没有可靠 HEAD 时使用快照中存在的 main／master；仍不明确则待确认，不随意选第一个功能分支。
- 上传后查询 CNB 精确核对计划分支的 SHA；验证分支数量、标签未新增、本地文件／索引／分支提交未变化。个人工作分支按批准映射跟踪 origin，其他上游关系只迁名。LFS 如适用须单独验证。
- 中断或重跑重新核对当前两端状态，允许已一致项直接通过，不重复创建、不强推覆盖。推送部分成功时准确记录分支结果，不把整仓库标记为完成。

## 绿色砖块：独立尽力恢复目标

尽可能让原有真实贡献在 CNB 被识别。保持上传提交的 SHA、作者、提交者及原始时间；不修改日期、伪造空提交、重建历史或为了刷贡献公开仓库。

本轮尚未找到足以证明 CNB 历史贡献回填规则的官方说明，不承诺上传旧历史即可恢复个人日历，也不套用 GitHub 的默认分支／私有贡献规则。

执行阶段先检查 CNB 可读取的账号邮箱绑定与本人的历史提交身份是否对应，输出需要用户验证的绑定项，不擅自修改账号。用已存在的 dotfiles 历史比较上传前／后的个人贡献展示或官方 API 结果；无法观察或需要用户 UI 时明确记录。Git 备份完成和个人贡献日历恢复分别验收，统计未恢复不影响其他仓库继续备份；本轮不开发自建贡献图系统。

## 依据与已完成的离线验证

- URL 前缀重写与最长匹配依据：[Git config — insteadOf](https://git-scm.com/docs/git-config#Documentation/git-config.txt-urlltbasegtinsteadOf)。多 URL 的 fetch／push 行为依据：[Git fetch — named remote](https://git-scm.com/docs/git-fetch#_named_remote_in_configuration_file)。
- 使用本机 Git 2.55.0，在隔离临时仓库直接解析本文两段配置，验证 CNB 模式的个人／LearningOS 转换、GitHub 模式原路径恢复、固定 cnb: 不随 work: 切换、原始 GitHub URL 不被重写。全部通过，无网络操作，临时仓库已清理。
- 已验证单次推送部分成功后其他目标失败会返回非零，成功端不回滚；已验证不应依赖两层 insteadOf 递归展开。以上不代表真实 CNB 已完成批量上传或贡献统计验收。

## 交付、回滚与验收

最终按表格交付：仓库／GitHub 来源／CNB 目标／配置状态／分支数量及 SHA 验证／问题／下一步。敏感仓库单独成表，只显示定位和命中类型；无快照、浅克隆、权限、历史冲突、LFS 等另列待处理表。

合格仓库同时满足：只上传获选 GitHub 分支快照、零标签上传、CNB SHA 一致、origin 使用 work: 且当前 fetch／push 均解析为 CNB、个人工作分支跟踪 origin、平台专用别名身份正确、本地文件和提交保持、没有 GitHub 推送。用隔离本地 bare 仓库验证单端工作入口、未来双推和部分失败行为，不以真实 GitHub 推送作为测试。

配置回滚只还原本轮改动的全局 include／别名映射、仓库 config 项和命名映射，检测并保留执行期间用户新改动；不覆盖整份最新 config。回滚需把已迁移的别名 URL 还原为可解析的真实地址或原配置，再移除它们依赖的全局映射，避免留下无法解析的工作入口。不会自动删除已经上传的 CNB 仓库或引用。未完成项不宣称“全部备份”。

## 授权与后续阶段

本文审批后，再编写实现计划并按计划自动批处理。当前只读检查及本设计文档不构成其他仓库已修改或已推送的声明。实现方默认处理和历史统计限制均在本文显式列明，用户可在审批时调整。

文档位于独立 topic/worktree，不提交到 `dev/systemetic-dev-tools-optimize`；不合入主线、不推送 GitHub。
