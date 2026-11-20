# Git worktree cd 与 shell 补全集成设计

> Status: Current — 2026-11-20 批准，2026-11-21 在 source 中实现并完成隔离验收；未向真实 HOME apply。
>
> Date: 2026-11-16

## 目标与选型依据

为 Linux Server / WSL 的交互式 Bash、Zsh 增加 `git worktree cd <path>`。一次性加载 shell 集成后，由当前 shell 的 `git()` function 有限分派；导航最终调用 `builtin cd`。用户已体验 function 原型并反馈“差不多 OK”；本文以该方案收敛正式设计，原型分支继续保留，不直接搬入生产配置。

来源见[社区方案调研](../references/2026-11-14-git-worktree-navigation-research.md)、[机制与实验记录](../references/2026-11-14-git-worktree-cd-mechanisms-research.md)。原型初始提交为 `e7b12b6`，Zsh 候选描述增强为 `4989685`，均位于独立的 `prototype/git-worktree-cd` 分支。

选择 function 的理由是：同步目录切换及退出状态可以直接使用 shell 语义，同时覆盖裸 `git`、带引号的命令名和变量命令名调用。alias、signal、DEBUG/preexec 的比较与失败证据保留在调研文档，不再作为本次正式实现入口。

## 用户可见契约

| 场景 | 规定行为 |
| --- | --- |
| `git worktree cd <path>` | 只进入所选 Git 上下文中已注册、存在且非 bare 的 worktree 根目录；包含主 worktree 和 detached worktree |
| 无参数或 `--help` / `-h` | 显示用法；无参数及参数数量错误返回 2，明确请求帮助返回 0 |
| 绝对或相对路径 | 均可使用；相对路径以 Git 的有效 `-C` 上下文为基准 |
| 指向注册根目录的符号链接 | 按物理目录身份匹配；最终进入 Git 登记的根路径，保持候选路径与执行结果一致 |
| worktree 内部子目录、普通目录、未注册目录 | 拒绝，返回非零；不退化为普通 cd，不接受分支简称或目录 basename 作为另一套标识 |
| 已注册但目录已消失，或最终 cd 失败 | 返回非零，不继续 `&&` 后的命令；不预先修改父 shell 的 cwd / OLDPWD |
| `git worktree cd <path> && pwd` | pwd 立即观察到目标；普通 `cd -` 返回原目录 |
| 普通 Git 命令及 Git alias | 按原始参数数组调用 `command git`，保留 stdout、stderr、状态与信号行为；不由 shell 复制 Git alias 展开规则 |
| `command git`、`env git`、绝对 Git 路径 | 绕过集成，维持原生命令行为 |
| 后台任务、管道或子 shell 中调用 | 服从原有 shell 执行上下文，不通过信号或共享文件改变前台 shell cwd |

不会自动创建、删除、移动 worktree，不保留相对子目录位置，不提供无参数 picker 或默认进入主 worktree。

## Git 全局选项范围

正式范围采用有限前缀：`-C <dir>`、`-c <key=value>`、`-P` / `--no-pager` 和 `-p` / `--paginate`。支持顺序叠加的相对 `-C` 及空字符串 `-C ''`；执行与补全必须使用同一个有效仓库上下文。pager 短选项是对应长选项的原生别名，列入正式验收范围。

不增加 `-Cdir` 或 `-ckey=value` 等附着参数写法：设计核对时，本机真实 Git 对 `git -C. rev-parse --is-inside-work-tree` 和 `git -cworktreecd.probe=value config --get worktreecd.probe` 均返回 unknown option、状态 129。原型虽然宽松识别这些前缀，正式接口应保持 Git 的参数语法，不把原型解析器的宽松行为当作承诺。

只解析命令名前的前缀，不把 `-c` 的值或目标路径误当成命令。查询上下文交给真实 Git，不能为了查询先在父 shell 试做 cd。遇到不认识的全局前缀即原样转交 Git，不继续猜测嵌套命令；该写法不会获得 cd 扩展。`--git-dir`、`--work-tree` 和其他全局选项不在本次 cd 扩展的承诺范围内，普通 Git 使用它们仍须原样工作。

`-C` 从原来的开放评估项进入上述有限范围，依据是原型已经通过单次、连续相对、空参数 -C 的导航探测。正式实现随后补齐多重 -C、从仓库外导航与带引号字面 -C 路径的真实交互验收，结果见[验收记录](../generated/git-worktree-cd-verification.md)。

## 实现职责与接入位置

共享模块位于 `dot_config/git-worktree/`，不建立新的 Git 管理器，也不安装 PATH 上的替代 git 程序。

| 文件 / 接入点 | 职责 |
| --- | --- |
| `dot_config/git-worktree/integration.sh` | Bash/Zsh 可加载的 function 分派、有限前缀识别、调用解析器和当前 shell 的 builtin cd；普通 Git 路径不启动 Python 或查询 worktree |
| `dot_config/git-worktree/worktrees.py` | Python 3 标准库读取 `git worktree list --porcelain -z`；解析注册根、HEAD、分支；核对根目录身份；提供路径与显示元数据 |
| `dot_config/git-worktree/completion.bash` | 给原生 `_git_worktree` 增加 cd 分支，其他子命令委托原函数；对已加载 ble.sh 提供描述适配 |
| `dot_config/git-worktree/completion.zsh` | 为 Git completion 增加 cd 候选与独立描述；其他 Git 命令委托已有 completer |
| `dot_bashrc` | 交互式环境加载公共分派和 Bash 补全；考虑 Git completion 的惰性加载及 ble.sh 加载时序 |
| `dot_zshrc.tmpl` | 在现有 OMZ、用户配置完成后接入分派和补全，使用现有 compinit / fpath / completion 服务 |

解析器与 shell 之间使用 NUL 分隔数据；不使用空白分列，不以目标路径构造 eval 代码，也不执行来自路径或分支名的文本。导航由 shell 执行，解析器不改变调用 shell 状态。解析失败不能被 process substitution 的成功状态掩盖。

依赖 Python 3 标准库与具备 `worktree list --porcelain -z` 的 Git。已有实测基线为 Git 2.56.1、Bash 5.1.16、Zsh 5.8.1；不得把这些基线写成已经验证了其他版本。实现时不安装软件或增加远端依赖。若依赖或原生补全不可用，普通 Git 仍应可用，新增能力明确报告不可用。

重复 source 必须幂等，不重复包装原 completer；遇到不属于本模块的同名 git alias/function，不静默覆盖。冲突必须能诊断，不能为了启用导航而破坏现有用户包装。

## 补全与菜单交互

补全值始终是已注册 worktree 的完整路径，包含主 worktree；分支名不作为另一套插入值。菜单描述为短 commit hash 与 `[branch]`，detached 记录显示 `(detached HEAD)`。描述与插入值分别存储，选中后不得把 hash、说明或控制序列插入命令行。

Zsh 使用原生独立描述能力，并遵循现有 OMZ completion 上下文、样式与键位。不得重新 compinit、重绑 Tab/方向键、覆盖 menu style 或切换行编辑器；须兼容现有带高亮光标的菜单、连续 Tab、Shift-Tab 和方向键选择。隔离原型未加载完整 OMZ 菜单配置，因此原型中列出候选的体验不代表此项已验收。正式验收要在临时 HOME 中加载本机 OMZ 的相关配置比较，同时检查原生 remove / move 的表现。

Bash 的完整路径插入沿用 programmable completion。候选说明接入仓库已配置的 ble.sh，保持显示与插入分离；不得在 COMPREPLY 路径后直接拼说明来伪装支持。该适配已在固定的 ble.sh 版本下完成真实终端验收，保留现有菜单样式及延迟 fzf 前端。没有 ble.sh 的普通 Readline 提供路径补全，描述栏不保证，文档明确这一退化边界。未来接口变化时应回到本设计调整适配方式，不自行引入新的终端 UI 或改变 Bash 键位。

原生 remove / move 等子命令保持现有补全与过滤规则。本机原生 Bash 对带空格路径插入未转义空格的问题保留在调研记录中；本次不顺手修改这些命令的上游补全实现，也不将其候选存在等同于安全执行通过。

## 验收与部署边界

1. 临时仓库覆盖 main、attached、detached、空格、中文、引号和 shell 特殊字符路径；额外检查无效根、已消失根、子目录与符号链接匹配。
2. Bash/Zsh 分别验证同步 cwd、OLDPWD、cd -、失败状态、无参用法、后台上下文与三种绕过入口。
3. 对照真实 Git 验证普通命令的参数、输出和失败状态；包括 Git alias、-c 值、缺参及未知全局前缀。
4. 真实 PTY 检查候选列表、选择、路径转义和执行，而非只读取候选数组；覆盖 -C、多重 -C 与从仓库外导航。
5. Zsh 在隔离 HOME 中加入既有 OMZ 补全菜单配置，检查 cd 与原生 worktree 子命令均可在高亮菜单中切换，且描述不进入 argv。
6. Bash 在现有固定 ble.sh 版本下单独验证描述及实际插入；普通 Readline 验证路径补全退化边界。
7. 检查重复加载、加载顺序、已有 git 包装冲突与依赖缺失；完成 shell/Python 语法及 chezmoi source/render 检查。

本次正式实现只修改并验证 chezmoi source；未经另行明确授权，不从本 worktree 向真实 HOME apply，不 merge、不 push。原型与原始实验快照保留在独立分支。新共享模块的 source layout、Python 依赖及维护方式在实现交付时同步到 ARCHITECTURE.md 与相关维护文档。

实现与人工部署说明见 [git-worktree README](../../dot_config/git-worktree/README.md)，执行计划见[完成记录](../exec-plans/completed/2026-11-20-git-worktree-cd.md)。
