# dotfiles CNB 抢救记录

日期：2026-10-24。所属主题：DEV-06。

## 结果与范围

- 原仓库：chezmoi source `/home/yuming/.local/share/chezmoi`。
- CNB 私有仓库：<https://cnb.cool/mistcoversmyeys/dotfiles>；实际创建路径取自用户已有个人组织，并非按 GitHub 用户名猜测。
- 初次备份覆盖全部 6 个本地分支；当时没有本地标签。未提交的运行日志 `.nvimlog` 未上传。
- 其他本地仓库及独立管理的 `.agents` 尚未迁移；没有执行 chezmoi apply。
- 用户明确限定：本 session 配置双推，但所有实际推送仅限 CNB，禁止向 GitHub 推送。

## 历史清洗与验证

历史扫描发现同一枚旧 `ANTHROPIC_AUTH_TOKEN` 留在 `dot_zshrc.tmpl` 的 4 个历史版本中。该值也能由 `main` 及开发分支访问，并非仅由旧 backup 引用保留；各分支当前文件没有该字面值。未输出、使用或验证该旧 Token 的有效性。

先在隔离镜像中精确替换该值，再推送 CNB，并独立重新下载验证。用户随后明确授权本地分支切换。

| 检查 | 结果 |
|------|------|
| 历史清洗时的提交数量 | 105 → 105，未删除提交 |
| 分叉、合并及父子关系 | 保留 |
| 作者、提交时间及提交说明 | 保留 |
| 改动的历史文件树 | 4 个版本，定向移除同一旧 Token |
| 6 个分支的当前文件树 | 清洗前后完全一致 |
| CNB 独立下载 | 6 个分支 SHA 与清洗副本一致，`git fsck` 通过 |
| 本地历史切换后的 4 个 worktree | 索引字节、文件状态、未跟踪文件哈希均与基线一致 |
| 当前可达历史 Token 模式扫描 | 0 命中；不等同于证明所有可能类型的秘密均不存在 |

应用户明确要求，删除两个旧 `refs/backup/*` 引用，未建立替代备份引用。切换本地分支时清除了旧 GitHub 远端跟踪引用，避免它们继续把旧历史纳入可达引用范围。

reflog、`ORIG_HEAD`、`FETCH_HEAD` 和不可达旧对象保留；未执行 reflog 过期清理或垃圾回收。因此本次保证正常分支／远端引用使用干净历史，不声称旧敏感字面值已从本地磁盘物理擦除。GitHub 端的旧历史未修改，后续不能直接把其旧历史重新合入。

## 本地 remote 配置

| Remote | Fetch URL | Push URL |
|--------|-----------|----------|
| `github` | `git@github.com:mistcoversmyeyes/dotfiles.git` | 同 Fetch URL |
| `cnb` | `https://cnb.cool/mistcoversmyeys/dotfiles` | 同 Fetch URL |
| `both` | `https://cnb.cool/mistcoversmyeys/dotfiles` | 先 CNB，再 GitHub |

`origin` 已更名为 `github`。仓库级 `remote.pushDefault=both`、`push.default=current`；6 个分支均跟踪 CNB 同名分支，原 VS Code merge-base 配置中的 `origin/main` 已调整为 `cnb/main`。这些是本仓库的 `.git/config`，没有修改全局 Git 默认值。

本 session 实际推送必须显式指定 CNB，例如 `git push cnb <branch>`；不执行默认 `git push`、`git push both` 或 `git push github`。未对 GitHub 执行推送，也未进行跨平台原子性验证。

CNB Git 认证复用已有 `CNB_ACCESS_TOKEN` credential helper；Token 未写入 remote URL、提交或本记录。平台 fork 元数据、Release 附件及独立子模块历史不属于此次 Git 分支备份。
