# `git worktree cd` 抽象接口机制调研

日期：2026-11-14。范围：Linux Server / WSL，Bash 与 Zsh。本文接续[社区工具调研](2026-11-14-git-worktree-navigation-research.md)，比较接口实现机制，不把上轮的 function 建议当成既定选择。本文不引入生产代码；实验结果与后续隔离 prototype 分开记录。

## 已确认需求与开放评估项

本轮用户澄清后确定：

- 命令为 `git worktree cd <path>`，允许一次性 chezmoi shell 集成，不修改或替换系统 Git。
- 只接受当前仓库已注册 worktree 的根目录；Tab 插入完整路径，包含主 worktree。无参数显示用法。
- 体验反馈新增：候选列表显示短 commit hash 与分支指针，detached worktree 显示 detached HEAD；这些是显示信息，选中后仍只插入路径。
- 在当前 shell 改变目录；`git worktree cd <path> && pwd` 的 `pwd` 立即看到目标；普通 `cd -` 能返回；失败 cwd 不变且返回非零。
- `command git`、`env git`、绝对 Git 路径保留原生绕过；原生 worktree 管理与补全应继续工作。
- 先比较并实际尝试多种机制，再做隔离 prototype 体验，由用户选择后正式实现。

`git -C ... worktree cd` 属于实现难度与兼容评估，**不是已承诺支持项**。相对路径、符号链接与根目录身份的等价判定仍须在 prototype 说明；不能顺手接受分支名、简称、普通子目录或默认进入主库。

## 先区分三层职责

接口包含三件事：shell 把调用送到哪里，谁验证注册路径并同步执行 `cd`，补全器如何理解新增的嵌套子命令。改变入口的名字解析，并不会自动补齐后两层。

Git 的外部扩展主要是顶层 `git foo` → `git-foo`。固定版本 [Git v2.56.1 的 `git.c`](https://github.com/git/git/blob/v2.56.1/git.c#L724-L871) 先找 builtin，再尝试外部命令；[`cmd_worktree`](https://github.com/git/git/blob/v2.56.1/builtin/worktree.c#L1411-L1440) 自己用固定 `OPT_SUBCOMMAND` 表分派，没有“未知子命令再寻找 `git-worktree-xxx`”的入口。因此不能由 `git-foo` 的可扩展性推导 `git worktree cd` 也可直接安装同名 executable。

而 `cd` 必须由具有目标 shell 状态的执行上下文完成。Bash function 在调用 shell 中执行；Zsh 文档同样明确 function 与调用方共享进程和 cwd。[Bash function](https://www.gnu.org/software/bash/manual/bash.html#Shell-Functions)、[Zsh function](https://zsh.sourceforge.io/Doc/Release/Functions.html)。外部 helper 可以计算目录，再让父 shell 的函数、trap 或其他集成执行 `cd`；这属于显式协作，不能概括成“外部程序自身改变父 shell”。

## 机制对照

| 机制 | 同步改变 cwd 的实际执行者 | 需要验证的主要兼容面 | 当前判断 |
| --- | --- | --- | --- |
| `git()` function 有限分派 | function 内的 shell builtin `cd` | 同名 alias/function 冲突、参数识别、补全装载顺序 | 同步候选 A；与 B 同等进入 prototype |
| `alias git=私有dispatcher` | 私有 shell function 内的 builtin `cd` | alias 的解析时间、引用/变量调用、私有名字的补全绑定 | 同步候选 B；alias 本身只路由，不处理参数 |
| DEBUG trap 截获 | 每条命令附近运行的父 shell trap | 跳过原命令、`&&`/`||` 的状态、已存在 trap、全局调试选项 | 有机制基础，但不能用成功 `cd` 单例证明等价 |
| Zsh `preexec` / `precmd` | hook 中的父 shell `cd` | 原 Git 是否仍执行、整行与简单命令的边界、提示符时机 | 单独 hook 不能自然替代命令调用 |
| 外部 helper + 信号/共享文件回传 | 父 shell 的信号 trap | cd 失败反馈、后台请求、并发、trap 所有权 | 技术上可协作；须以反例检验同步返回契约 |
| ZLE / Readline 接受行时改写 | 改写后的私有 function 或 builtin | shell 语法转写、历史、键位、非编辑器入口 | 额外候选；需要解析和编辑器集成 |
| executable / Git `!` alias / Git hook | 默认只改变子进程 | 无父 shell 回传通道；builtin 嵌套分派不开放 | 单独使用不能满足接口；可作为 helper |
| shell 动态 builtin | 装入 shell 进程的本地代码 | Bash/Zsh 两套模块接口、ABI、构建部署、名字解析 | 同进程能力成立，复杂度明显高于 shell 适配 |
| 修改 Git / “插件” | Git 子进程仍不是父 shell | 分发自定义 Git，仍需 shell 协作 | 与“不改/替换系统 Git”边界冲突 |

表中的成本判断是根据机制职责作出的推论，不是性能测量，也不是最终选型。

## A 与 B：相同的 `cd` 能力，不同的名字解析

方案 A 让 shell 把 `git ...` 解析为 `git()`，只在确认匹配新增接口后执行导航，其余以原参数数组调用 `command git "$@"`。方案 B 把 `git` alias 展开为私有 function 名，真正分派仍由该 function 完成。不能把 B 误写为 `alias git='cd ...'`：Bash alias 没有参数处理接口，必须交给 function。[Bash alias 文档](https://www.gnu.org/software/bash/manual/bash.pdf#page=120)。

二者都有可能在函数返回前完成 `cd`，让原生 `&&` 直接依据函数状态继续执行。Bash `cd` 成功时维护 `PWD`、`OLDPWD`，`cd -` 使用 `OLDPWD`；Zsh 的 `cd` 还受目录栈选项影响。使用 builtin、传递完整带引号路径，比手动赋值 `PWD` 更贴近现有 shell 行为。[Bash `cd`](https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html)、[Zsh `cd`](https://zsh.sourceforge.io/Doc/Release/Shell-Builtin-Commands.html#index-cd)。验证与解析阶段应避免先在父 shell 暂时 `cd`，否则失败路径也可能改写 `OLDPWD` 或触发目录变化 hook。

差异应通过可观测调用比较：

- A 仍可由带引号的 `"git"` 或变量命令名找到 function；B 只在语法读取时展开 unquoted alias，不会覆盖所有动态调用。Bash 非交互 shell 默认不展开 alias；alias 在 function 定义被读取时就可能展开，因此加载顺序也是行为的一部分。[Bash alias](https://www.gnu.org/software/bash/manual/bash.pdf#page=120)。
- A 的 `command git` 明确跳过 shell function；B 的常规 `command git` 不把第二词当普通命令位置的 alias 展开。`env git` 与绝对路径由外部 executable 路径绕过。Zsh 有 precommand modifier、global alias 等额外规则，验收应检查实际 shell 配置。[Bash `command`](https://www.gnu.org/s/bash/manual/bash.pdf)、[Zsh 名字解析及 builtin 文档](https://zsh.sourceforge.io/Doc/Release/Shell-Builtin-Commands.html)。
- 两者都不必导出到子脚本；仅在交互 shell 加载集成，可使独立脚本继续运行原生 Git。已在当前 shell 中定义或 source 的函数/脚本可能经过包装，需测普通 Git 输出、状态与参数是否保留。启动文件是否加载与执行边界应分别说明。[Bash startup files](https://www.gnu.org/s/bash/manual/html_node/Bash-Startup-Files.html)。
- 普通 Git alias（例如 `git st`）交回真实 Git 后由它展开；若 `alias.wcd='worktree cd'`，顶层 shell 分派看见的是 `wcd`，不应宣称自动支持 shell 扩展。Git 的 `!` alias 在 Git 启动的 shell 中运行，也不能直接借用父 shell 的非导出函数。不要为了支持这一变体复制全部 Git alias 语义。[Git alias 文档](https://git-scm.com/docs/git-config/2.56.0#Documentation/git-config.txt-alias)。

## Hook、trap 与信号：时机够早不等于返回契约等价

Zsh `preexec` 在命令读入后、执行前运行，收到命令文本；`precmd` 在下一次提示符之前运行。后者晚于同一行的 `&& pwd`，不能满足即时导航。前者执行 `cd` 后，如果未阻止原 Git，仍会运行不认识 `cd` 的 builtin。不能只根据“目录确实变了”判为通过。[Zsh hook 文档](https://zsh.sourceforge.io/Doc/Release/Functions.html#Hook-Functions)。

Bash `DEBUG` 可在命令执行前运行；`extdebug` 允许 DEBUG 返回非零时跳过下一命令，同时改变 trap 继承等全局调试行为。这里必须实测 `cd` 失败后原命令是否跳过、最终状态是否仍为非零，以及先前 `$?` 是否干扰；不能把“跳过”解释为“把 trap 状态作为被替代命令的状态”。[Bash `extdebug`](https://www.gnu.org/software/bash/manual/bash.html#The-Shopt-Builtin)。Zsh `TRAPDEBUG` 也有执行前/后选项，并提供重建的 `ZSH_DEBUG_CMD` 文本；它不是已经展开的稳定 argv 接口，不能照搬 Bash 规则。[Zsh trap](https://zsh.sourceforge.io/Doc/Release/Shell-Builtin-Commands.html#index-trap)。

外部 helper 写共享文件并发信号，父 shell trap 再读目录执行 `cd`，确实有可能在同步等待结束附近改变父 shell。它是否满足需求，取决于“父 shell 的 cd 失败”能否反馈为原调用失败，以及后台调用是否意外改变前台 cwd。还需要 trap 保存/恢复、请求对应、临时文件清理；这些是比较时的状态成本，不能用一句“子进程不可能改父进程”跳过该对照。

行编辑器改写是另一种时机：Zsh widget 可编辑 `BUFFER` 后调用 `accept-line`；Bash Readline 也能通过 `bind -x` 与编辑缓冲区集成。只要改写后是普通函数调用，链式状态有机会保持，但匹配 shell 语法、引号、复合命令与变量不是简单字符串替换。`source`、`shell -c`、脚本不经过按 Enter 的编辑器路径，需要明确承诺范围。[Zsh ZLE](https://zsh.sourceforge.io/Doc/Release/Zsh-Line-Editor.html)、[Bash Readline 集成](https://www.gnu.org/software/bash/manual/bash.html#Bash-Builtins)。

## 补全应扩展 worktree 层，而非重写所有 Git 补全

Bash 官方 completion 用 `complete` 给命令绑定函数，由 `COMP_WORDS`、`COMP_CWORD` 提供上下文、`COMPREPLY` 返回候选；alias 路由也不自动保证私有 function 继续得到原 Git completion。[Bash programmable completion](https://www.gnu.org/s/bash/manual/html_node/Programmable-Completion.html)。

已核对前轮保存的固定源码快照：[Git completion `03b4152`](https://github.com/git/git/blob/03b41523c576f26ad34085378717a0c1b287470f/contrib/completion/git-completion.bash#L3807-L3880)，其中 `_git_worktree` 的局部 `subcommands` 和 `case` 是窄扩展点。可为 `cd` 增加候选分支，并保存/委托原函数处理其他情况；不应整体替换 `__git_main`。原 helper 刻意跳过主 worktree，导航候选不能直接复用这项过滤。该快照本轮通过已有本地副本重新阅读，web 对该特定 URL 返回 cache miss；没有因此将其当成新的上游版本核对。

Zsh 的固定 [`_git` 快照 `1a490c7`](https://github.com/zsh-users/zsh/blob/1a490c7050cfacd5daf8376d5a1f0e8cb14ccda5/Completion/Unix/Command/_git#L2171-L2245) 同样把 worktree 分派聚集在 `_git-worktree`；顶层 `_git` 的 `_git-$command` 扩展能力不等于会继续寻找 `_git-worktree-cd`。优先验证保存原 `_git-worktree` 后增加 `cd` 分支，其余交回原函数；Zsh `compdef` 可以让私有 dispatcher 使用 Git 的 completion 服务。[Zsh completion system](https://zsh.sourceforge.io/Doc/Release/Completion-System.html)。

路径源应使用 `git worktree list --porcelain -z` 的机器格式，避免空白分列与 Git 默认路径引用；它列出注册记录，仍须验证目标存在且是允许导航的工作目录。main、detached、带空格/引号路径、已消失记录需区分；列出来不等于可以 `cd`。[Git worktree 机器格式](https://git-scm.com/docs/git-worktree/2.56.0#_porcelain_format)。候选生成的测试也不等于交互 Tab 转义测试。

## `-C` 的兼容性成本

Git 定义多个 `-C` 顺序组合：后续相对路径相对前一个 `-C`，空字符串不变；`--git-dir`、`--work-tree` 又可能影响仓库定位。[Git 全局选项](https://git-scm.com/docs/git/2.56.0#Documentation/git.txt--Cltpathgt)。若支持，需要将“查询哪个仓库的注册 worktree”与“最终父 shell 导航到哪里”分开，查询可交给真实 Git 的全局参数，不能先改变父 shell cwd 来模拟 Git。

现有 Bash `__git_main` 在保存快照的 L3937 起收集 `__git_C_args`，供 `__git` 查询使用；新增 completion 若绕过该查询 helper，可能在错误仓库中枚举。Zsh 快照顶层也认识 `-C`，但“补全 -C 参数”不证明所有后续查询都继承其仓库上下文，必须单独验证。执行分派和 completion 应共享所支持参数范围，不能一个识别 `-C`、另一个仍按固定单词索引判定。

本阶段可比较两种 prototype 范围：只截获无全局选项的直接调用，其他形式交回原生 Git；或明确支持有限全局选项并测试顺序、缺参、重复 `-C`、`-c`、`--`、未知选项。没有证据支持现在承诺复制 Git 完整参数解析器。

## 外部扩展、alias、builtin 的最终边界

`alias.worktree` 不会覆盖 builtin；Git 文档明确忽略隐藏既有命令的 alias（弃用命令例外）。外部 `git-worktree-cd` 可提供路径计算功能，不能独自新增嵌套入口；Git hooks 也没有任意子命令分派接口。[Git alias](https://git-scm.com/docs/git-config/2.56.0#Documentation/git-config.txt-alias)、[worktree 子命令表](https://github.com/git/git/blob/v2.56.1/builtin/worktree.c#L1411-L1440)。

“插件”需要说明装入谁：Git 外部工具仍是进程；shell plugin 若定义 function/alias/trap，本质上属于本文前面的 shell 集成。动态 builtin 才是装入 shell 的本地代码，Bash 的 `enable -f` 支持这类扩展，但与 Zsh 模块不是同一实现产物。[Bash dynamic builtin](https://www.gnu.org/software/bash/manual/bash.pdf)。因此本次仍需比较其成本，不能把名称“plugin”当作省去 shell 集成的第四条路。

## 本机实验记录

实测版本为 Git 2.56.1、Bash 5.1.16、Zsh 5.8.1。实验结果和可体验原型保留在独立的 `prototype/git-worktree-cd` 分支（提交 `e7b12b6`），worktree 位于 `/tmp/git-worktree-cd-prototype`。下面的有限实验不等于正式实现验收；尤其不代表所有 shell/Git 版本或真实 HOME 配置都兼容。

| 机制 | Bash / Zsh 实测与证据 | 完整性限制 |
| --- | --- | --- |
| function 直接分派 | 两种 shell 均完成同步导航、OLDPWD、cd -；无参状态 2，未注册根目录/子目录状态 1；普通 Git、Git alias、三种绕过入口均符合预期 | 初探使用有限 fixture；后续原型增加真实注册路径解析、空格与中文路径。未覆盖真实插件配置与全部全局选项 |
| alias → 私有 function | 同步行为及交互 Tab 与 A 相同；`"git" ...` 和变量命令名调用返回原生错误 129，A 的相同调用成功 | alias 是读取命令时展开；需要为私有函数绑定补全，不能假设改名后自动沿用 |
| Bash DEBUG + extdebug | 成功 cd 时可以跳过原 Git 并继续 &&；但 cd 失败后仍执行 &&，在先前命令分别成功/失败时都复现 | 这个有限的“trap 返回 1 以跳过”实现不满足退出状态契约；不由此证明所有复杂 trap 协议绝对不可行 |
| Zsh preexec / precmd | preexec 的 cd 成功，但原 Git 随后以未知子命令状态 129 失败，&& 不执行；precmd 仅按官方时序判定过晚 | 没有宣称实测 Zsh TRAPDEBUG 或 precmd；不能将 preexec 改变了目录判为接口成功 |
| 外部 helper + 信号/共享文件 | 两种 shell 成功路径都可通过；注入父 shell cd 失败后却继续 &&，后台请求还把前台 cwd 改到目标 | 已作为可体验的失败对照保留；双向确认、请求隔离和 trap 协作可能继续增加协议成本，尚未实现 |
| 普通外部嵌套子命令 / Git alias | PATH 中存在 git-worktree-cd 仍未被调用，Git 返回 129；alias.worktree 被 builtin 优先级忽略；Git ! alias 的 cd 不改变父 shell | 符合上游分派与进程边界；未修改系统 Git |
| ZLE / Readline 改写与动态 builtin | 本次只研究官方机制，没有实现完整命令改写或编译动态 builtin | 不将文档可行性当作已实测；它们不是本轮可直接体验的完整候选 |

### 真实终端中的 Tab 与 -C

原型的 function、alias、signal 三种模式分别在 Bash/Zsh 伪终端中按真实 Tab，共六种组合，读取 Readline/ZLE 的实际编辑缓冲区，然后执行补全后的 cd 命令。结果：

- `git worktree c<Tab>` 能补出 `cd`；`cd <完整路径前缀><Tab>` 能补全带空格的已注册路径，执行后 `&& pwd` 报告目标目录。
- Zsh 的 cd、remove、move 都插入转义后的完整路径，形如 `.../feature\ space `。Bash 新 cd 分支插入 `.../feature\ space/`，末尾的目录斜杠来自文件名补全行为。
- Bash 委托的原生 remove/move helper 插入 `.../feature space `，空格没有转义。重新加载未修改的系统 Git completion 后，remove 的结果相同：这是本机原生基线已有行为。原型没有修复它，也没有将“完整路径候选存在”写成“原生命令的带空格路径安全执行已通过”。原生命令只检查补全文本，没有执行删除/移动。
- Zsh 对原生补全器的基线比较在 function 模式一致；alias/signal 模式如果只重新绑定 `_git` 而去掉私有名字适配，补全会失效，说明别名路由确实需要适配。完整原型的适配开启时六种组合的补全均可用。
- 两个同步方案的普通 `-C <repo>`、连续相对 `-C`、空字符串 `-C ''`、相对目标导航已探测通过；普通单个 `-C` 的 cd 路径 Tab 也已验证。尚未验证多重 `-C` 的交互 Tab、`--git-dir`、`--work-tree`、未知全局选项和所有 `--` 情况。

`-C` 因而有可实现的有限原型，不需要先临时改变父 shell cwd。成本主要在执行/补全共享上下文解析与选项边界，而非执行 cd 本身。正式范围仍由用户选型时确定。

### 运行原型

```sh
python3 /tmp/git-worktree-cd-prototype/prototype/git-worktree-cd/lab.py zsh function
python3 /tmp/git-worktree-cd-prototype/prototype/git-worktree-cd/lab.py zsh alias
```

将 `zsh` 换为 `bash` 即可比较另一种 shell；将模式换为 `signal` 可体验已知失败对照。进入后运行 `lab-help`，或阅读[原型说明](/tmp/git-worktree-cd-prototype/prototype/git-worktree-cd/README.md)。每次启动创建独立临时 HOME、Git 仓库及主/空格/中文/detached worktree，`exit` 后清理该次 fixture，返回原 shell。真实 HOME 与现有工作仓库不参与导航实验。

原始结果快照在原型分支的 `prototype/git-worktree-cd/evidence/`：`results.json`、`edge-results.json`、`compatibility-results.json`、`interactive-results.json`、`git-alias-results.json`。最初机制探测和后续原型分开保留；初探的硬编码校验器不是正式路径解析器。操作脚本及临时原始终端日志仍在 `/tmp/worktree-cd-mechanism-probes/`，路径可能随系统清理失效，持久引用以原型分支中的快照为准。

目前 function 和 alias 两种方案均可体验，signal 保留为失败对照。用户尚未选择正式实现，未新增部署配置，也未执行 chezmoi apply。下一步根据体验选定机制，再将决定沉淀为设计与实现验收范围。

### 体验反馈：候选描述

原型后续提交 `4989685` 在 Zsh 中增加与原生 `remove` 相同格式的描述：`<完整路径> <9 位 hash> [branch]`，detached 记录显示 `(detached HEAD)`。底层仍从 `git worktree list --porcelain -z` 读取数据，路径与显示描述分开传给 Zsh；没有把描述附加到命令参数中。三种模式均在真实终端验证了列表内容、选中带空格路径后导航和 `cd -`，也验证了运行中重新加载补全文件的方式。结果保存在原型分支的 `evidence/descriptions-results.json`；增强后六组终端插入/导航记录另存为 `evidence/interactive-results-after-descriptions.json`，保留初版快照。

在已启动的 Zsh 原型内可执行 `source "$GWT_LAB_SOURCE/completion.zsh"` 加载这项更新。Bash 原型仍使用普通 Readline 的路径候选，本轮未实现独立描述栏，也未给 Bash 增加自定义 Tab widget；该显示需求在 Bash 的实现方式仍是待解决项。
