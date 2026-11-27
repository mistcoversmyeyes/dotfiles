# 剩余 12 个仓库的 remote 续行核查

日期：2026-10-25。分支：`feat/github-hot-backup-config`。

> 后续更新：DragonOS、CubeSandbox、orca 已在用户具体确认后完成备份与 remote 收尾，累计 51 项，见[2026-10-26 结果](2026-10-26-three-repository-backup-result.md)。下文保留本轮当时状态。延续[主仓别名规格](../../.scratch/git-url-aliases-cnb-backup/spec.md)及[上一轮统一结果](2026-10-24-git-remote-standardization.md)。

## 本次结论

12 项全部重新核查。三个已完成 Git/LFS 独立恢复的镜像补齐三个 remote，累计统一数量由 45 增至 48；其余 9 项保留现状，其中 6 项尚有备份门槛，3 项的个人 GitHub 入口并非 origin，不自动替换其现有工作来源。本轮没有上传、创建或删除云端资源，没有向任何平台执行 Git fetch/push。

上轮为避免将日常 Git 切到未验证镜像，保留了这 12 项。三个 LFS 镜像后来完成备份，但按当次要求没有同步改写源配置；本轮明确恢复这一后续步骤。收尾必须区分“备份完成”与“remote 统一完成”，并显式列出剩余项，不能只在历史报告中保留暂停状态。

## 逐仓状态与下一步

| 仓库 | 本次处理 | 核查事实 | 剩余动作或边界 |
|---|---|---|---|
| CS149-Assignment1-Solution | 完成 | CNB Private、7 个快照分支，Git/LFS 恢复已通过 | origin/github/cnb-mirror 已统一 |
| SCUT-ML | 完成 | CNB Private、2 个快照分支，Git/LFS 恢复已通过 | origin/github/cnb-mirror 已统一 |
| scut-bigdata-assgin1 | 完成 | CNB Private、1 个快照分支，Git/LFS 恢复已通过 | origin/github/cnb-mirror 已统一 |
| DragonOS | 保留现状 | origin 已是 `work:mistcoversmyeyes/DragonOS`；CNB Public 存在 14 分支，原冻结个人分支中 16 个名称在 CNB 缺失；master 已向前演进 | 先确认个人快照备份范围及此前扫描暂停，再补齐固定入口；不回退现有 master、不覆盖其他 13 个 CNB 分支 |
| CubeSandbox | 暂停 | CNB 预期镜像不存在；此前扫描命中，用户曾要求不处理其来源内容 | 确认是否原样私有备份后再执行，不继承其他敏感仓库的豁免 |
| orca | 暂停 | CNB 预期镜像不存在；此前扫描命中，用户曾要求不处理其来源内容 | 确认是否原样私有备份后再执行，保留 upstream |
| harness-forge | 暂停 | 仍是浅克隆；CNB 预期镜像不存在 | 从可信来源补齐历史，复检后备份，不能宣称全历史镜像 |
| SCUT-MicroserverAndContainer-Resource | 暂停 | 无个人 GitHub 远端跟踪快照；CNB 预期镜像不存在 | 恢复可信远端快照；当前本地 main 不擅自作为替代 |
| SICP-Lisp-ZhCN | 暂停 | 无个人 GitHub 远端跟踪快照；CNB 预期镜像不存在 | 恢复可信远端快照；当前本地 master 不擅自作为替代 |
| CMU15-445Lab | 本轮不适用 | origin 为 cmu-db/bustub；个人 GitHub 在 selfstudy；个人远端快照为空 | 保留上游 origin；个人备份另行处理，不套用本轮三入口改写 |
| deb-downloader | 本轮不适用 | 无 origin；现有 cnb 位于 dragonos_yuming/deb-downloader，github 为个人来源 | 按既定“原有 origin”条件跳过，不新增 origin、不移动已有 CNB 项目 |
| vllm-omni | 本轮不适用 | origin 为 vllm-project/vllm-omni；个人 GitHub 在 fork | 保留上游 origin/fork；个人备份另行处理，不改变日常协作来源 |

DragonOS 的 origin 在本轮最初只读核查时就已经采用 work:，本轮没有修改它。CNB master `45754bdcf3d9` 是冻结 master `cad60340604f` 的后代，因此不能把所有 SHA 不相等都判断为备份落后。需要补齐的是其余 16 个冻结个人分支名称；云端现有其他分支保持原样。该结论来自当次 CNB refs 与本地对象的 ancestry 检查，不涉及更新缓存引用。

## 实际配置差异

三个仓库分别保留自己的 owner/repo，结构如下：

```gitconfig
[remote "origin"]
    url = work:<owner>/<repo>.git
    fetch = +refs/heads/*:refs/remotes/origin/*
[remote "github"]
    url = github:<owner>/<repo>.git
    fetch = +refs/heads/*:refs/remotes/github/*
[remote "cnb-mirror"]
    url = cnb-mirror:<owner>/<repo>.git
    fetch = +refs/heads/*:refs/remotes/cnb-mirror/*
```

原 origin 的 GitHub 缓存由原生 Git 改名进入 github 命名空间；origin/cnb-mirror 的新缓存仅从已核对 CNB 分支 SHA 建立。工作分支仍跟踪 origin，merge 分支名不变，没有 pushurl/自动双推、标签上传或本地领先分支上传。其他配置值与多值顺序保持。

## LFS 跟随行为与授权

原先“仅上传 CNB、不改本地托管指向”的要求适用于上一轮备份。初次执行本轮切换被自动审批拦截，源仓库尚未变更；解释并以实际配置完成离线解析验证后，用户明确批准：**“允许，Git 和默认 LFS 都随 work: 切换”**，随后才执行。

三个源仓库没有 `lfs.url` 等固定端点覆盖；既有 repositoryformatversion 与 CS149 的历史端点 access 元数据原样保留。本轮没有新增 LFS 覆盖配置或改写 LFS pointer。

| 入口/模式 | 默认端点解析 |
|---|---|
| origin，work: 指向 CNB | CNB 镜像 `.git/info/lfs` |
| origin，work: 指向 GitHub | GitHub `.git/info/lfs` |
| 固定 github | 始终 GitHub `.git/info/lfs` |
| 固定 cnb-mirror | 始终 CNB 镜像 `.git/info/lfs` |

双模式探针在临时 bare 仓库复制实际有效 LFS 设置，仅解析端点，没有改动源配置或向 GitHub 传输。已有[CNB Git/LFS 独立恢复结果](2026-10-25-cnb-lfs-backup-result.md)继续作为内容恢复证据，本轮没有重复下载 1.31 GiB。

## 验证、证据与回滚

- 前置检查：三个 CNB 仓库的 ID/路径/Owner/Private/未冻结、10 个分支完整 SHA 与原冻结清单一致；只读读回与上轮恢复记录匹配。
- 本地检查：复用上一轮原生 Git normalizer；原有四类 smoke 通过，新增四项真实 Git 验证覆盖 LFS 设置/hook/文件保留、显式 pushurl 拒绝、github 名称冲突拒绝、两个 worktree 的跟踪与文件保留。新增 fixture 最初因空模板没有 hooks 目录失败，补建测试目录后通过；没有修改生产脚本。
- 三个真实源：完整文件/链接内容及权限、hooks、HEAD、index、config.worktree、本地分支 SHA 保持；remote 配置及跟踪 refs 与预期差异精确相符。不运行源仓库普通 status，避免触发 LFS clean filter。
- 其余九项：config 字节保持；没有主动修改它们的 refs、LFS、文件、索引或 hook。
- 云端：三个仓库操作前后 refs 一致；本轮命令中没有 Git fetch/push。
- 最新复核：三个真实源的配置、完整逻辑 refs、工作文件/链接/权限、hook、HEAD/index 均符合记录，三个 CNB 的元数据和完整 refs 未变；其余九项 config 仍逐字节相同。8 项原生检查与既有 19 项测试通过，6 项双模式 LFS 解析、全部新增文档链接与 diff 检查通过。
- 独立审查：无 Critical、Important 或需修改的 Minor；独立复核保存的配置/refs 差异、三仓前后状态、九项现有 config、DragonOS ancestry，并重跑 8 项原生检查。审查者没有重复联网、下载 LFS 或代替主执行者的最新云端验收。
- 验证中保留的现象：git lfs env 的固定 remote 行顺序会变化，复核按端点名称/值比较；CS149 的 packed-refs 文件内容摘要及权限在操作后记录与新鲜检查之间变化，但完整逻辑 refs 逐字一致，其余源状态一致。记录该存储布局变化，未归因于具体进程、未恢复用户状态；不把物理 packed-refs 字节未变作为结论。

私有证据目录：`/home/yuming/.local/share/chezmoi/.git/recovery/cnb-remaining-remotes-20261025/`。目录 0700、文件 0600，包含 12 项 audit、原配置、三个源前后状态/refs/配置值/端点、授权、原生用例与最终复核。只读审计字段 original_github_origin 表示审计时 origin 是否匹配选定个人 identity；DragonOS 的历史原始来源由此前冻结记录确认，不能因其如今是 work: 就误判历史来源。

回滚须先比较当前 config/refs 与本轮 after，确认没有后续用户修改，再按 before/after 仅还原三个 remote 与缓存命名空间；不使用整仓 reset、不删除 CNB 数据，不改全局别名和其余九项。保留前序[统一报告](2026-10-24-git-remote-standardization.md)与 LFS 报告的历史时点事实。

本次续行记录见[完成计划](../../.scratch/git-url-aliases-cnb-backup/history/2026-10-25-remaining-remote-standardization.md)。本轮仅完成上述三项 remote 配置与十二项分类，未解除剩余六项备份门槛，未合入或推送 dotfiles topic。
