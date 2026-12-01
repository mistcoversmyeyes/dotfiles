# Git URL 别名驱动的主仓切换

Spec status: Current

Source: `docs/specs/2026-10-24-github-cnb-repository-backup-design.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

日期：2026-10-24。主题：DEV-06。分支：`feat/github-hot-backup-config`。
状态：Implemented。42 个已备份仓库已转入下述镜像层级，四个前缀已部署；详见[迁移结果](../../docs/generated/2026-10-24-cnb-mirror-migration-result.md)。原备份暂停项单独处理。

## 目标与范围

由 chezmoi 管理全局 Git URL 前缀别名，各仓库保存自己的 `owner/repo`。通过修改一处 `work:` 映射，切换这些仓库后续 fetch／pull／push 使用的主平台。

全局配置只负责地址解析。各仓库的 remote、分支跟踪与推送组合属于仓库本地配置。本设计不增加双推开关、自动备份、故障切换、包装命令或后台任务。

## 命名空间

| 用途 | CNB 路径 | 地址写法 |
|---|---|---|
| GitHub 镜像 | `mistcoversmyeys/github.com/<owner>/<repo>` | `cnb-mirror:<owner>/<repo>.git` |
| CNB 原生项目 | `mistcoversmyeys/<自定目录>/<repo>` | `cnb:mistcoversmyeys/<自定目录>/<repo>.git` |

镜像保留 GitHub 的完整 owner/repo，区分来源并避免不同 owner 的同名仓库冲突。CNB 原生项目放在 `github.com/` 层级之外，不随 GitHub 镜像的主平台切换。

`mistcoversmyeys` 为实际 CNB 根组织名；GitHub 用户名为 `mistcoversmyeyes`，两者拼写不同。

## 全局配置契约

受管源：`dot_config/git/url-aliases.gitconfig`；部署目标：`~/.config/git/url-aliases.gitconfig`。`dot_gitconfig` 通过 include 引入它，认证沿用现有独立凭据机制。

当前目标是 CNB 主仓模式：

```gitconfig
[url "git@github.com:"]
    insteadOf = github:

[url "https://cnb.cool/"]
    insteadOf = cnb:

[url "https://cnb.cool/mistcoversmyeys/github.com/"]
    insteadOf = cnb-mirror:
    insteadOf = work:
```

| 前缀 | 含义 | 是否随主平台切换 |
|---|---|---|
| `github:` | 直达 GitHub | 固定 |
| `cnb:` | 直达 CNB 任意仓库 | 固定 |
| `cnb-mirror:` | 直达 CNB 上的 GitHub 镜像 | 固定 |
| `work:` | 当前工作的主平台 | 可切换；目前目标为 CNB 镜像 |

切回 GitHub 时，将唯一的 `insteadOf = work:` 从镜像组移到 GitHub 组；固定前缀保持原样。配置由 chezmoi edit／diff／apply 维护，不增加另一份平台状态。

## 仓库配置契约

纳入统一配置的仓库必须原先存在 `origin` 且来源为 GitHub，并已核实 CNB 镜像就绪；已执行过地址迁移时以迁移前配置核对原来源。原先无 origin 或 origin 来自其他平台的，不因其他 remote 指向 GitHub 而自动纳入。dotfiles 按用户明确指定的范例单独纳入。

统一保留三个入口，各自的 fetch refspec 和缓存引用使用同名命名空间：

```gitconfig
[remote "origin"]
    url = work:mistcoversmyeyes/dotfiles.git
    fetch = +refs/heads/*:refs/remotes/origin/*
[remote "github"]
    url = github:mistcoversmyeyes/dotfiles.git
    fetch = +refs/heads/*:refs/remotes/github/*
[remote "cnb-mirror"]
    url = cnb-mirror:mistcoversmyeyes/dotfiles.git
    fetch = +refs/heads/*:refs/remotes/cnb-mirror/*
```

固定平台 remote 名称分别为 `github` 和 `cnb-mirror`，对应 `github:<owner>/<repo>.git` 与 `cnb-mirror:<owner>/<repo>.git`。已有 `upstream`、`publish` 等无关入口保留。CNB 原生项目直接使用 `cnb:<完整路径>.git`，不套用这组三入口迁移。

本轮不新增 `pushurl`，origin 的 fetch 与 push 均使用上述普通 URL。自己的工作分支继续跟踪 origin，保留原 merge 分支名；其他上游关系不随平台切换重写。已有显式 pushurl／pushRemote／pushDefault 等覆盖项需逐仓核查，不能承诺它们自动跟随 work:。

双推以后按项目另行配置，本 spec 不定义其配置、启停或失败处理。

## 方案取舍

采用 Git 原生 `insteadOf`，不用逐仓改写真实基址或增加日常 Git 包装器。镜像保留 owner 层级，替代首次备份时将不同 owner 压到 CNB 根组织的特例映射。固定平台入口与可切换工作入口分开表达。

## 解析与切换边界

- 所有别名直接映射到真实基址，不依赖别名递归替换；原始平台 URL 不作全局重写。
- Git 按最长前缀匹配。部署新规则时删除旧的 `work:<owner>/` 特例，只保留一个 `work:` 映射。
- 切换影响后续命令的地址解析，不迁移数据、不合并历史、不刷新已有 origin 跟踪引用，也不为正在运行的 Git 命令换目标。pull 前应 fetch 新主仓并核对分支历史。
- 当前 session 不向 GitHub 推送；GitHub 模式只进行离线地址解析验证。
- Linux Server／WSL；不 apply Windows，不改项目 `.gitmodules`，不把凭据放入 URL 或版本库。

## 迁移与验收

先建立并验证镜像目标路径，再修改固定镜像入口和全局 work: 映射。实际转移清单与逐仓执行步骤由后续计划记录，本 spec 不把尚未确认的转移范围写成授权。

验收检查：四个前缀的实际解析、两类 owner 的路径保留、CNB 原生项目与原始 URL 不受切换影响；GitHub／CNB 模式切换不需要修改各仓库 origin。用 `git config --get remote.origin.url` 检查存储值，用 `git remote get-url` 与 `git remote get-url --push --all` 检查实际目标。

转移时核对目标仓库身份、分支 SHA、标签、可见性与访问权限；保留本地文件、索引和分支提交。回滚按配置变更及仓库实际位置配套处理，确保别名始终解析到已有目标。

## 历史执行记录

首次备份属于一次性任务，扫描标准、快照来源、暂停项、贡献日历与回滚证据由以下记录承载，不扩展本配置设计的职责：

- [首次备份已完成计划](history/2026-10-24-git-url-aliases-cnb-backup.md)：执行边界与任务验收。
- [首次备份结果](../../docs/generated/2026-10-24-github-cnb-batch-result.md)：41 个备份、dotfiles 仅配置迁移及 16 个暂停项；报告中的旧路径代表当次实际状态。

`github.com` 组织由用户创建；两个 owner 子组织已按授权使用 CNB CLI 创建。用户批准迁移的 42 项已完成，临时路由已清理，组织保护已恢复。已完成步骤见[实施计划](history/2026-10-24-cnb-github-mirror-namespace.md)。DragonOS 后由用户手动修正位置，未解除其历史上传暂停状态。

45 个已就绪且符合来源条件的仓库已按三个 remote 统一；来源筛选、跳过项、逐仓 diff 与验证见[统一结果](../../docs/generated/2026-10-24-git-remote-standardization.md)。

2026-10-25 续行：三个 LFS 镜像经独立恢复及用户批准默认 LFS 随 work: 切换后已补齐入口，累计 48 项；原剩余 12 项的最新分类见[续行核查](../../docs/generated/2026-10-25-remaining-remote-standardization.md)。其余 6 项有备份门槛，另 3 项不是本轮个人 origin 迁移对象。

2026-10-26：DragonOS、CubeSandbox、orca 经用户具体确认后完成原样备份、独立恢复与三个 remote 收尾，累计 51 项；剩余 3 项备份条件和 3 项来源例外见[结果](../../docs/generated/2026-10-26-three-repository-backup-result.md)。
