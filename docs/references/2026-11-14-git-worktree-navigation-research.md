# Git worktree 导航与补全方案调研

调研日期：2026-11-14。范围：Linux Server / WSL、Bash 与 Zsh；仅调研，没有安装、部署或修改 shell 配置。

## 结论与判定标准

建议保留原生 `git worktree` 管理命令，下一阶段设计一层很薄的 shell 适配。以下社区工具已经解决了「切换 worktree」的一般问题，但此次检查的实现没有同时满足用户指定的三个接口条件：

1. 输入 `git worktree cd <目标>`，直接改变当前交互 shell 的 cwd。
2. `cd` 的 Tab 插入**已注册 worktree 的完整路径**，包括主 worktree；分支名、目录简称和仅在描述中显示路径均不等价。
3. `git worktree remove` 等原生命令继续使用已有补全，不用工具自己的 `rm`/`remove` 代替。

这个建议是对下文源码差异的判断，不是已经验证过的适配实现。已有工具适合接受其命令和工作流的使用者；目前没有证据表明需要自研一套 worktree 管理器。薄适配应只填补当前 shell 的 `cd` 与新增子命令补全入口，继续让 Git 负责注册、移动和删除。

## 原生基线与不可省略的 shell 边界

本机核对的版本：Git 2.56.1、Bash 5.1.16、Zsh 5.8.1。在干净 Bash（`--noprofile --norc`）加载本机 Git completion，令 `__gitcomp_nl` 仅打印入参，再调用 `__git_complete_worktree_paths`：取得 6 个 `/home/yuming/.codex/worktrees/.../chezmoi` 绝对路径，排除了主 `/home/yuming/.local/share/chezmoi`。这验证了 helper 的实际候选，不代表空格/引号转义或交互式 Tab 验收；本次没有运行后两项验收。

- Git Bash completion 的 `__git_complete_worktree_paths` 从 `git worktree list --porcelain` 提取完整路径；`remove`、`lock`、`unlock`、`move` 的源目标调用它。该 helper **排除列表首个主 worktree**，适合部分管理命令，但新增 `cd` 不应直接照搬这项过滤。[Git v2.56.1 completion 源码][git-completion]
- Zsh 的 `__git_worktrees` 保留完整路径作为补全值，把分支或 hash 放在描述中；`_git-worktree` 调用它。因此「补全列表可以显示分支」与「实际插入分支名」需要分开看。[Zsh 5.8.1 管理命令分派][zsh-dispatch]、[候选生成][zsh-candidates]
- Git alias 不能覆盖已有 Git 命令；把 `alias.worktree` 指向脚本不能替换 builtin `worktree` 的子命令分派。[Git 官方 alias 文档][git-alias] 普通外部进程也不能改变父 shell 的目录，这是 Worktrunk 安装 shell function、k1LoW 覆盖 `git()` 的原因。[Worktrunk shell integration][wt-shell]、[k1LoW init 源码][k1-init]
- 本机 Oh My Zsh 的 Git 插件只有 `gwt`、`gwta`、`gwtls`、`gwtmv`、`gwtrm` 等 worktree 别名，没有导航 `cd`。此项已核对本机文件；上游链接未固定 SHA，仅作辅助入口，不作为核心结论依据。[上游 Git 插件][omz]

由此可知：仅放一个 `git-worktree-cd` 可执行文件或 Git `!` alias，不足以交付此次命令接口。保留 `git worktree cd` 通常需要当前 shell 中的 `git` function 做有限分派，同时让 Bash/Zsh 的补全入口识别 `cd`。

## 代表方案比较

下表的「补全值」来自固定 SHA 源码检查，不是只根据 README 的 completion 宣传；全部都是静态检查结果。

| 方案 | 导航接口与当前 shell | Bash / Zsh 的目标补全值 | 删除补全属于哪里 | 对本次需求的判断 |
| --- | --- | --- | --- | --- |
| Worktrunk | `wt switch <branch-or-path>`；初始化后由 `wt` function 执行 `cd` | `switch` 的自定义 completer 插入分支名 | `wt remove` 的自定义 completer；排除仅远端分支，仍包含本地分支 | 功能成熟，但接口和候选语义都偏离；不能当作原生 `remove` 补全方案 |
| k1LoW/git-wt | `git wt <branch-or-worktree>`；`git()` function 读取二进制输出末行并 `cd` | 分支名、相对 basedir 的目录名；完整路径可以只出现在说明中 | `git wt -d/-D` 与首个参数共用 completer | 可借鉴 `git()` 包装方式；直接采用仍不满足完整路径候选 |
| yankeexe/git-worktree-switcher | `wt <搜索词>`；脚本 `cd` 后 `exec $SHELL` | `basename(path)` | 没有删除管理接口，也没有原生 `remove` 补全扩展 | **不符合当前 shell 要求**；会启动新的 shell |
| CodeRabbit git-worktree-runner | `gtr cd <target>`；`git gtr init` 生成 `gtr` function 执行 `cd` | `cd` 取 list porcelain 第 2 列，即分支；附加 `1` 指代主库 | `git gtr rm`/`gtr rm` 补全本地分支和 `1` | 有独立工作流、hook 与工具集成；不满足完整路径插入 |
| ahmedelgabri/git-wt | `git wt switch` 交互选择；`init` 生成 `git-wt()` 及可选 `git()` | switch 使用交互 picker，不是路径参数 Tab；未发现 remove 动态候选 callback | 自有 `git wt remove`；生成脚本不等于 worktree 目标动态补全 | 可借鉴可选 `git()` 包装；此次路径 Tab 缺口仍在 |
| kuderr/git-wt | `wtcd <name>` function 读取 `git wt path` 后 `cd` | `_names` 输出的工具 worktree 名字 | 自有 `git wt rm` 及 `wtrm` 别名 | 很薄的导航函数，但要接受其命名与存储工作流 |

上述各行证据分别见下面各节。**工具自己的 `remove`/`rm` 完成度，不能转换成它增强了 `git worktree remove` 的结论。**

### Worktrunk：可直接使用的完整管理工具，但不是本次接口的直接替代

`wt config shell init bash|zsh` 输出集成；官方还提供自动写入 rc 的 `install`。包装器通过临时文件取得目录，再在当前 shell 执行 `cd`。直接运行二进制路径或 `git wt` 会绕过包装器。[集成文档][wt-shell]

CLI 确实允许 `wt switch ../dark-mode`，但「接受路径」不等于「Tab 枚举注册完整路径」。`SwitchArgs` 绑定 `worktree_branch_completer`，`RemoveArgs` 绑定 `local_branches_completer`；最终两者生成 `CompletionCandidate::new(branch.name)`。remove 的过滤只排除 remote-only 分类，并非只列有 worktree 的分支。[CLI 参数绑定][wt-cli]、[候选实现][wt-completion]

因此，如果改为 `wt switch` 并接受分支导航，Worktrunk 可以直接用；若坚持此次接口，仍需独立路径补全与 shell 分派，额外引入完整管理工具的收益有限。这是适配成本判断，未运行 Worktrunk。

### k1LoW/git-wt：最有借鉴价值的是原命令名包装

官方配置是 `eval "$(git wt --init zsh)"` 或 Bash 对应形式，README 将 Bash 集成标为 experimental。生成的 `git()` 只在第一个参数为 `wt` 时截获，其余调用 `command git "$@"`；没有为 `git worktree cd` 提供现成分派。[README][k1-readme]、[包装器源码][k1-init]

`completeBranches` 将 worktree 的 branch 和相对配置 basedir 的 `wtDirName` 放入补全值；路径可能仅存在于 Tab 后的说明字段。它还添加尚未 checkout 为 worktree 的本地分支，并为删除模式复用同一逻辑。直接沿用会改变此次「只导航已注册完整路径」的候选集合。[候选源码][k1-completion]

### yankeexe/git-worktree-switcher：不要把新 shell 当作父 shell 的 cd

这个轻量 Bash 脚本提供 `wt <搜索词>`、`wt -` 和可选 `wt -i`。普通匹配与主库导航都执行 `cd` 后 `exec $SHELL`；作为 `$PATH` 上的可执行程序运行时，父交互 shell 的 cwd 没有被改变，用户进入的是子进程替换出的新 shell。[导航源码][switcher-source]

Bash 和 Zsh completion 都从列表取第一列，再调用 `basename` 作为候选，且只服务于 `wt` 导航入口；没有删除子命令扩展。源码使用空白分列，此处也不能据静态阅读承诺带空格路径健壮性。[Bash 补全][switcher-bash]、[Zsh 补全][switcher-zsh]

### CodeRabbit git-worktree-runner：文档里的 cd 与实际 shell 接口需要拆开

生成器的默认函数名是 `gtr`，支持 Bash/Zsh/Fish，`cd` 在该函数中截获；二进制的常规命令补全列表没有 `cd`。因此应把当前 shell 导航写作 `gtr cd`，不能因某处文档写 `git gtr cd` 就认为普通 Git 子进程可以改变父 shell。[init 生成器][gtr-init]、[常规 Bash 补全][gtr-bash]

导航补全生成 `1` 加 `git gtr list --porcelain | cut -f2`，而 list 输出格式是 `path<TAB>branch<TAB>status`，故插入值是分支名。`rm` 等常规入口另取 `git branch --format='%(refname:short)'`，还包含没有注册 worktree 的本地分支。[导航补全][gtr-init-completion]、[list 输出格式][gtr-list]、[rm 补全实现][gtr-bash]

### ahmedelgabri/git-wt：有当前 shell 集成，目标 Tab 证据不足

`git-wt init bash|zsh` 输出 `git-wt()`，仅截获 `switch` 并对打印出的目录执行 `cd`；默认附带 `git()` 使 `git wt switch` 也能到达该 function，`--no-git-wrapper` 可以关闭后者。[init 源码][ahmed-init]

switch 实现直接启动 fuzzy picker，未定义 worktree 参数补全。remove 的 Cobra 命令定义也没有 `ValidArgsFunction`，仓库该目录搜索未发现其他注册动态位置参数 callback 的实现；因此仅能确认生成 completion 的能力，**不能确认 remove 的已注册路径动态 Tab 支持**。其 Bash/Zsh 桥接仅将 `git wt` 补全交给 Cobra。[switch][ahmed-switch]、[remove][ahmed-remove]、[completion bridge][ahmed-completion]

### kuderr/git-wt：导航薄，但围绕工具名而非 Git 完整路径

`wtcd()` 用带引号的 `cd "$wt_path"`，路径来自 `git wt path "$1"`；Bash/Zsh 为 `wtcd`、`wtrm` 等注册的候选来自 `git wt _names`。自有 `git wt rm` 的 Bash/Zsh completion 也调用名称提供器。README 定义了全局 `~/.git-wt/` 工作流；直接采用会超出只给现有 worktree 增加导航入口的范围。[functions 与别名补全][kuderr-aliases]、[Bash 子命令补全][kuderr-bash]、[Zsh 子命令补全][kuderr-zsh]、[README][kuderr-readme]

## 依赖、维护快照与许可证

维护状态只记录 GitHub 默认分支最近提交与 latest release 的当日快照，不用 star 数判断可靠性，也不把最新提交日期等同于质量。下列版本与 SHA 不保证完全相同内容；本报告行为判断都使用 SHA 固定的源码。

| 项目 | 检查的提交 / 最近提交日期（UTC） | 当日 latest release | 依赖与许可证 |
| --- | --- | --- | --- |
| Worktrunk | [`0df6533`][wt-sha] / 2026-11-14 | [v0.81.0][wt-release] | Rust CLI；编译时 Rust 1.98，发布二进制无需用户安装 Rust；MIT OR Apache-2.0。[manifest][wt-manifest]、[license][wt-license] |
| k1LoW/git-wt | [`fa388d6`][k1-sha] / 2026-10-08 | [v0.30.0][k1-release] | Go 编译程序；源码构建依赖见 go.mod；不是运行时必须安装 Go。README 的 Git 2.42+ 要求针对 orphan 功能；MIT。[安装与用法][k1-readme]、[go.mod][k1-mod]、[license][k1-license] |
| yankeexe switcher | [`2ab6f66`][switcher-sha] / 2025-10-13 | [0.1.2][switcher-release] | Bash、Git；交互模式另需 fzf，更新命令用 curl/jq；MIT。[脚本][switcher-source]、[license][switcher-license] |
| CodeRabbit gtr | [`d450847`][gtr-sha] / 2026-11-10 | [v3.0.0][gtr-release] | Bash 3.2+、Git 2.17+；Bash completion 另需 bash-completion v2 及 Git completion，交互选择另需 fzf；Apache-2.0。[README][gtr-readme]、[补全前提][gtr-bash]、[license][gtr-license] |
| ahmedelgabri git-wt | [`01dd44c`][ahmed-sha] / 2026-10-10 | [v3.1.0][ahmed-release] | Go 编译程序，README 要求 Git 2.48+；MIT。[README][ahmed-readme]、[license][ahmed-license] |
| kuderr git-wt | [`0f5bba9`][kuderr-sha] / 2026-08-08 | API 未找到 latest release | Bash 实现；此处不采纳 README 比较表中「Go runtime」说法；MIT。[README][kuderr-readme]、[license][kuderr-license] |

这些上游有的支持 Windows；这不改变本仓库 Linux Server / WSL 的部署边界。

## 其他发现与证据限度

- [`lu0/git-worktree-wrapper`][wrapper-readme] 证明 `source` 包装 Git 命令并在当前 shell 导航是已有社区做法，但它围绕 bare repo，覆盖 `checkout` / `branch`；文档提供 Bash alias 和 complete-alias 补全方案，不能作为 Bash+Zsh、`git worktree cd` 完整路径补全的直接成品。固定提交 [`e6b2df5`][wrapper-sha]（2025-03-17），GPL-3.0。[分派及 sourced 限制源码][wrapper-source]
- [`satococoa/wtp`][wtp-readme] 是额外发现的真实候选；固定 [`b3f9692`][wtp-sha]（2026-11-11）。初查有 `wtp cd` 与 `completeWorktreesForCd`，但工作树 resolver 使用目录名表示；本报告没有完成它全部补全/删除分支审计，因此不将它列为经过同等深度确认的推荐。[cd 源码][wtp-cd]、[resolver][wtp-resolver]
- `joshka/git-worktree-switcher` 的该名称 GitHub API 当日返回 404，不能当作已确认项目；检索确认的是 `yankeexe/git-worktree-switcher`。WorktreeFlow 检索出现不同项目，未建立与本需求匹配的可固定上游来源，故不据名称作功能判断。
- 本次只读取第一方 docs、源码、LICENSE、release 与 GitHub API 元数据；下载源码到 `/tmp` 供静态检查。没有运行第三方安装脚本、工具二进制、交互式 Tab，也没有变更任何真实 worktree。上游测试文件的存在不等于本机通过测试。

## 下一阶段最小可审阅范围

若用户批准继续，先设计并验证：`git()` 对 `worktree cd` 的有限拦截；已注册路径枚举包含 main/detached worktree；Bash 与 Zsh 新增 `cd` 补全分支，其余原生子命令仍交回原补全器。验收必须覆盖完整路径、空格与 shell 特殊字符、主 worktree、detached HEAD、从仓库子目录导航、无效/已消失目标，以及原生 `remove` / `move` 补全不退化。

`git -C ... worktree cd` 等全局选项、`cd` 后是否保留当前相对子目录、无参数是否进入主库属于待明确设计点，不应从社区工具的默认行为推定。本报告没有实现这些行为。

[git-completion]: https://github.com/git/git/blob/03b41523c576f26ad34085378717a0c1b287470f/contrib/completion/git-completion.bash#L3807-L3880
[zsh-dispatch]: https://github.com/zsh-users/zsh/blob/1a490c7050cfacd5daf8376d5a1f0e8cb14ccda5/Completion/Unix/Command/_git#L2171-L2245
[zsh-candidates]: https://github.com/zsh-users/zsh/blob/1a490c7050cfacd5daf8376d5a1f0e8cb14ccda5/Completion/Unix/Command/_git#L7895-L7920
[git-alias]: https://git-scm.com/docs/git-config#Documentation/git-config.txt-alias
[omz]: https://github.com/ohmyzsh/ohmyzsh/blob/master/plugins/git/git.plugin.zsh
[wt-sha]: https://github.com/max-sixty/worktrunk/commit/0df653384f59e0b61bcfb82e1921aaf38c7f5c2a
[wt-shell]: https://github.com/max-sixty/worktrunk/blob/0df653384f59e0b61bcfb82e1921aaf38c7f5c2a/docs/src/content/docs/shell-integration.md
[wt-cli]: https://github.com/max-sixty/worktrunk/blob/0df653384f59e0b61bcfb82e1921aaf38c7f5c2a/src/cli/mod.rs#L327-L539
[wt-completion]: https://github.com/max-sixty/worktrunk/blob/0df653384f59e0b61bcfb82e1921aaf38c7f5c2a/src/completion.rs#L277-L531
[wt-release]: https://github.com/max-sixty/worktrunk/releases/tag/v0.81.0
[wt-manifest]: https://github.com/max-sixty/worktrunk/blob/0df653384f59e0b61bcfb82e1921aaf38c7f5c2a/Cargo.toml
[wt-license]: https://github.com/max-sixty/worktrunk/blob/0df653384f59e0b61bcfb82e1921aaf38c7f5c2a/LICENSE
[k1-sha]: https://github.com/k1LoW/git-wt/commit/fa388d6729317493bb69bb6d610bc2df3b6b82a5
[k1-init]: https://github.com/k1LoW/git-wt/blob/fa388d6729317493bb69bb6d610bc2df3b6b82a5/cmd/init.go
[k1-completion]: https://github.com/k1LoW/git-wt/blob/fa388d6729317493bb69bb6d610bc2df3b6b82a5/cmd/root.go#L399-L521
[k1-readme]: https://github.com/k1LoW/git-wt/blob/fa388d6729317493bb69bb6d610bc2df3b6b82a5/README.md
[k1-mod]: https://github.com/k1LoW/git-wt/blob/fa388d6729317493bb69bb6d610bc2df3b6b82a5/go.mod
[k1-license]: https://github.com/k1LoW/git-wt/blob/fa388d6729317493bb69bb6d610bc2df3b6b82a5/LICENSE
[k1-release]: https://github.com/k1LoW/git-wt/releases/tag/v0.30.0
[switcher-sha]: https://github.com/yankeexe/git-worktree-switcher/commit/2ab6f66bc68961f44cf6544063ad298b03fb02e3
[switcher-source]: https://github.com/yankeexe/git-worktree-switcher/blob/2ab6f66bc68961f44cf6544063ad298b03fb02e3/wt
[switcher-bash]: https://github.com/yankeexe/git-worktree-switcher/blob/2ab6f66bc68961f44cf6544063ad298b03fb02e3/completions/wt_completion
[switcher-zsh]: https://github.com/yankeexe/git-worktree-switcher/blob/2ab6f66bc68961f44cf6544063ad298b03fb02e3/completions/_wt_completion
[switcher-release]: https://github.com/yankeexe/git-worktree-switcher/releases/tag/0.1.2
[switcher-license]: https://github.com/yankeexe/git-worktree-switcher/blob/2ab6f66bc68961f44cf6544063ad298b03fb02e3/LICENSE
[gtr-sha]: https://github.com/coderabbitai/git-worktree-runner/commit/d45084742691d2dc3a670f89da6e8df24c7ac12e
[gtr-init]: https://github.com/coderabbitai/git-worktree-runner/blob/d45084742691d2dc3a670f89da6e8df24c7ac12e/lib/commands/init.sh#L103-L180
[gtr-init-completion]: https://github.com/coderabbitai/git-worktree-runner/blob/d45084742691d2dc3a670f89da6e8df24c7ac12e/lib/commands/init.sh#L700-L934
[gtr-bash]: https://github.com/coderabbitai/git-worktree-runner/blob/d45084742691d2dc3a670f89da6e8df24c7ac12e/completions/gtr.bash
[gtr-list]: https://github.com/coderabbitai/git-worktree-runner/blob/d45084742691d2dc3a670f89da6e8df24c7ac12e/lib/commands/list.sh#L16-L89
[gtr-release]: https://github.com/coderabbitai/git-worktree-runner/releases/tag/v3.0.0
[gtr-readme]: https://github.com/coderabbitai/git-worktree-runner/blob/d45084742691d2dc3a670f89da6e8df24c7ac12e/README.md
[gtr-license]: https://github.com/coderabbitai/git-worktree-runner/blob/d45084742691d2dc3a670f89da6e8df24c7ac12e/LICENSE.txt
[ahmed-sha]: https://github.com/ahmedelgabri/git-wt/commit/01dd44cb1c70d989ce92a7bcdf6adeb2c132e67c
[ahmed-init]: https://github.com/ahmedelgabri/git-wt/blob/01dd44cb1c70d989ce92a7bcdf6adeb2c132e67c/internal/cmd/initcmd.go
[ahmed-switch]: https://github.com/ahmedelgabri/git-wt/blob/01dd44cb1c70d989ce92a7bcdf6adeb2c132e67c/internal/cmd/switch.go
[ahmed-remove]: https://github.com/ahmedelgabri/git-wt/blob/01dd44cb1c70d989ce92a7bcdf6adeb2c132e67c/internal/cmd/remove.go#L51-L112
[ahmed-completion]: https://github.com/ahmedelgabri/git-wt/blob/01dd44cb1c70d989ce92a7bcdf6adeb2c132e67c/internal/cmd/completion.go
[ahmed-release]: https://github.com/ahmedelgabri/git-wt/releases/tag/v3.1.0
[ahmed-readme]: https://github.com/ahmedelgabri/git-wt/blob/01dd44cb1c70d989ce92a7bcdf6adeb2c132e67c/README.md
[ahmed-license]: https://github.com/ahmedelgabri/git-wt/blob/01dd44cb1c70d989ce92a7bcdf6adeb2c132e67c/LICENSE
[kuderr-sha]: https://github.com/kuderr/git-wt/commit/0f5bba9e24703a677d26c93ea2c8ca4c006d4b3a
[kuderr-aliases]: https://github.com/kuderr/git-wt/blob/0f5bba9e24703a677d26c93ea2c8ca4c006d4b3a/aliases/git-wt.sh
[kuderr-bash]: https://github.com/kuderr/git-wt/blob/0f5bba9e24703a677d26c93ea2c8ca4c006d4b3a/completions/git-wt.bash
[kuderr-zsh]: https://github.com/kuderr/git-wt/blob/0f5bba9e24703a677d26c93ea2c8ca4c006d4b3a/completions/_git-wt
[kuderr-readme]: https://github.com/kuderr/git-wt/blob/0f5bba9e24703a677d26c93ea2c8ca4c006d4b3a/README.md
[kuderr-license]: https://github.com/kuderr/git-wt/blob/0f5bba9e24703a677d26c93ea2c8ca4c006d4b3a/LICENSE
[wrapper-sha]: https://github.com/lu0/git-worktree-wrapper/commit/e6b2df571b04e95f6e44bb076a90ad95a05e1db8
[wrapper-readme]: https://github.com/lu0/git-worktree-wrapper/blob/e6b2df571b04e95f6e44bb076a90ad95a05e1db8/README.md
[wrapper-source]: https://github.com/lu0/git-worktree-wrapper/blob/e6b2df571b04e95f6e44bb076a90ad95a05e1db8/git-worktree-wrapper.sh
[wtp-sha]: https://github.com/satococoa/wtp/commit/b3f9692d1a1450f6aa2a0ce249e11a0da2e67221
[wtp-readme]: https://github.com/satococoa/wtp/blob/b3f9692d1a1450f6aa2a0ce249e11a0da2e67221/README.md
[wtp-cd]: https://github.com/satococoa/wtp/blob/b3f9692d1a1450f6aa2a0ce249e11a0da2e67221/cmd/wtp/cd.go
[wtp-resolver]: https://github.com/satococoa/wtp/blob/b3f9692d1a1450f6aa2a0ce249e11a0da2e67221/cmd/wtp/worktree_resolver.go
