# DragonOS、CubeSandbox、orca 的备份与 remote 收尾

日期：2026-10-26。分支：`feat/github-hot-backup-config`。

## 实际结果

用户纠正此前对 CubeSandbox/orca 授权的理解，并要求直接补推 DragonOS 缺失分支。自动审批最初以具体敏感内容与公开目的地授权不足拒绝；说明 DragonOS 历史 MinerU JWT 已于 2026-06-10 过期、仍含 phone/email 等身份字段，以及其他两仓主要命中测试/fixture/补丁后，用户明确确认：**DragonOS 保持公开，CubeSandbox/orca 私有，均原样备份。** 随后才执行上传。报告不保存 JWT、令牌或身份字段值。

| 仓库 | CNB 可见性 | 本次补推分支 | 操作后云端分支数 | 结果 |
|---|---|---:|---:|---|
| [DragonOS](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/DragonOS) | 保持 Public | 16 | 30 | 较新 master 和原有其他 13 分支保留；缺失个人分支补齐 |
| [CubeSandbox](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/CubeSandbox) | 新建 Private | 1（master） | 1 | 原始冻结快照原样备份 |
| [orca](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/orca) | 新建 Private | 1（main） | 1 | 原始冻结快照原样备份，本地领先提交未上传 |

来源仍是首轮冻结的 GitHub 远端快照 SHA，未扩大为全部本地分支。三个来源共 19 个快照分支（DragonOS 17、另两仓各 1），实际新增 18 个云端分支；DragonOS 冻结 master 已是云端 master 的祖先，未回退。所有新增分支保持名称与原 SHA，没有前缀、后缀、提交历史重写或标签上传。

三个镜像均从独立空 Git 对象库通过 CNB 取回，完整 fsck 通过，并逐个核对原冻结历史的 161087 个 Git 对象的存在、类型和大小。原冻结历史无 LFS 指针。隔离传输不使用共享对象、alternates、源 hooks 或 clean filter；不向 GitHub 推送。

## 三个 remote

三个源仓库均补齐以下结构，各自保留 owner/repo，累计统一仓库由 48 增至 **51**：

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

CubeSandbox/orca 原有 GitHub origin 由原生 Git 改名为 github，工作分支继续跟踪 origin，保留 merge 分支名。保留 orca 的 upstream；其本地 main 已领先的提交及其他工作分支不因备份而改动或上传。

DragonOS 的 origin 已由用户切至 CNB，现有 origin 缓存代表 CNB，不能将它改名冒充 GitHub 缓存。因此保留并补齐 origin 的 CNB refs，github 缓存只登记原冻结 GitHub 快照，cnb-mirror 缓存来自已核对的全部 CNB refs。master 分别反映各来源的实际快照。既有 upstream 及工作分支跟踪关系保持。

Git Graph 对同一提交并排显示 origin、github、cnb-mirror 是预期现象：这些跟踪引用目前恰好指向同一个 SHA。origin 当前与固定 CNB 入口重合，github 为本地冻结快照缓存；这不代表执行了三次推送，也不产生自动双推。

没有添加 pushurl、双推开关、长期脚本，未修改全局别名、.gitmodules 或工作文件。前后核对全部本地分支/标签、有效 worktree 的 HEAD/index/config.worktree 和 hooks；只有约定的 remote 配置与跟踪缓存变动。本轮未重复计算全部工作文件内容摘要，保留性结论基于上述检查及命令不修改工作文件的范围。

## harness-forge 的实际缺口

此前只报告 shallow 标记不够具体。本地确有 7 个分支，但对象库缺少以下父提交：

| 本地浅边界 | 缺失父提交 |
|---|---|
| `bd2122cb92f2ade874d8c2b1d00383976ab9415b` | `2712622050dde002f7dc7db2f57bb469fd9f8283` |
| `d6169bef126ba46677c011ed4beb0754171394f9` | `3fdeeb4970a1fa176ccabf873ae64fd6053cb2b0` |

在本机 204 个工作目录、181 个独立 Git 对象库中未找到两个父提交（跳过 cache、node_modules、target、虚拟环境和会话日志等目录，不检索离线归档内容）。SSH 读取 GitHub 被 suspended 拒绝，匿名 HTTPS 不能取回该仓库；源仓库未修改。继续保留待处理，需要含缺失历史的完整副本或可访问的可信远端。

## 剩余范围

原剩余 12 项中，3 个 LFS 仓库在上一轮完成，本轮再完成这 3 项：

| 分类 | 仓库 | 下一步 |
|---|---|---|
| 仍需备份条件 | harness-forge | 找回上述历史缺口后再备份 |
| 仍需备份条件 | SCUT-MicroserverAndContainer-Resource、SICP-Lisp-ZhCN | 恢复可信远端快照，暂不以本地分支替代 |
| 不套用个人 origin 统一 | CMU15-445Lab、vllm-omni、deb-downloader | 保留上游 origin／无 origin 及现有 fork/selfstudy/cnb 关系，个人备份另行处理 |

上一轮“CubeSandbox/orca 未同意”的处理结论在本轮纠正；本轮具体公开/私有内容的明确确认已作为执行授权留档。历史报告保留当时状态，并增加本次结果链接；不得继续把本轮三项显示为待确认或待改 remote。

## 验证与证据

- DragonOS 当前 work: origin 的特殊收尾用原生 Git fixture 验证 RED→GREEN，确认保留 CNB 较新 master、独立登记旧 GitHub master、保留本地分支跟踪与 upstream。
- 最新复核通过三个仓库的 CNB 身份、可见性、精确 refs、源 remote 配置和完整跟踪缓存；13 个有效工作目录的 HEAD/index/config.worktree、hooks 与本地分支/标签符合前后记录。
- 测试：1 项 DragonOS 特殊收尾用例、4 种既有原生 smoke 模式、19 项既有备份测试，共 24 项通过。
- 六个本轮隔离上传/恢复仓库和临时 askpass 已删除；保留日志、配置备份和清单，源对象缓存不动。
- 私有证据：`/home/yuming/.local/share/chezmoi/.git/recovery/cnb-three-followup-20261026/`，目录 0700、文件 0600；临时 askpass 桥接从现有环境读取凭据，不含凭据字面值，用后删除。
- 包含授权纠正和具体确认、冻结来源、原配置/源状态、完整对象清单、上传/恢复记录、cloud refs 前后、规范化前后状态及 harness-forge 缺口证据。
- 回滚本地配置须先核对 current 与 after，再按 before/after 精确恢复 remote 和缓存；不整仓 reset、不删除云端资源，不改后续用户状态。云端新增历史不自动撤销。

本轮不合入、不推送 dotfiles topic。历史记录见[前次 12 项核查](2026-10-25-remaining-remote-standardization.md)；配置契约见[规格](../specs/2026-10-24-github-cnb-repository-backup-design.md)。
