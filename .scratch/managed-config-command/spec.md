# 受管理配置的统一编辑入口

Spec status: Current

Source: `docs/specs/2026-10-07-managed-config-command-design.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

状态：Approved（设计）。2026-10-09 用户确认六项落地选择、初始登记清单及书面规格；统一入口、登记文件与补全已在 topic 分支实施；当前默认 source 已切至新分支，入口文件已部署，手工验收待执行，尚未合入 main。

## 目标与范围

为本人的 Linux Server / WSL dotfiles 提供 `config <tool>`，完成受管理文件的定位、选择和 chezmoi 源编辑。

第一版覆盖本仓库现有、由本人维护的 CLI 配置。先完成 SSH/Zsh 并当场验证，再继续登记其余配置。实现采用 chezmoi 管理的 Zsh function 和 Zsh 补全，不增加编译、独立安装或发布流程。

入口承担配置定位、选择、源编辑和自身登记数据的显式重载。编辑参数和补全沿用 `chezmoi edit`；独立的 diff、apply、add、仓库同步操作继续使用 chezmoi 原命令。

## 已确认的设计

| 决定 | 约定 |
|---|---|
| 服务对象 | 个人 dotfiles，配置与函数在本仓库维护 |
| 入口 | 统一 `config <tool>`，保持各工具原命令、alias 和 function |
| 数据 | 独立 Zsh 数据文件，登记“工具名 + 本地目标路径” |
| 登记位置 | `~/.config/config-edit/registry.zsh`，与函数实现分开存放 |
| 生效时机 | 初始化时读取并缓存；`config reload` 或重新 `source ~/.zshrc` 后刷新 |
| 目录 | 全部为配置的目录可以登记；混合目录逐文件登记 |
| 选择 | 一个候选直接编辑，多个候选用 fzf，支持多选 |
| 参数 | 选定目标后完整转交原生编辑参数，不维护选项白名单 |
| 补全 | 第一版只支持 Zsh，工具名来自登记，编辑参数复用 chezmoi 原生补全 |
| 裸命令 | `config` 显示工具清单和用法 |
| 工具帮助 | 先显示该工具登记的文件／目录，再显示原生 edit 帮助 |
| 上下文参数 | 原样转交；保持登记路径及目录枚举上下文，不增加映射适配 |
| 登记自编辑 | `config registry` 编辑登记源文件；部署后显式重载 |
| 初始清单 | 主线程盘点当前受管 CLI 配置，用户统一复核 |
| 部署 | 尊重 chezmoi 配置及显式编辑选项，入口不附加 apply/watch |

## 登记数据

登记文件拟为 `dot_config/config-edit/registry.zsh`，部署到 `~/.config/config-edit/registry.zsh`。位置独立，方便其他程序定位；当前格式为 Zsh 数据，内容只声明登记数组：

```zsh
# 每一对元素：工具名、受管理目标路径
typeset -ga _config_edit_entries=(
  ssh   "$HOME/.ssh/config"

  zsh   "$ZSH_CUSTOM/config/config.zsh"
  zsh   "$HOME/.zshrc"
  zsh   "$HOME/.p10k.zsh"

  git   "$HOME/.gitconfig"
  cargo "$HOME/.cargo/config.toml"

  nvim  "$HOME/.config/nvim/init.lua"
  nvim  "$HOME/.config/nvim/lua/"

  registry "$HOME/.config/config-edit/registry.zsh"
)
```

该片段展示布局；完整登记范围见下表。同名工具的条目合并。路径使用 `$HOME`、`$ZSH_CUSTOM` 等当前 Zsh 环境变量，不写死用户名，不登记 `private_`、`.tmpl` 等 chezmoi 源状态名称。

以 `/` 结尾表示目录，调用时通过 `chezmoi managed` 递归列出该目录下的受管文件和符号链接；其他条目表示单个目标。目录登记由用户明确选择，入口不按文件名或扩展名猜测归属，也不另建排除规则。

登记数组必须由完整的“工具名、路径”元素对组成；读取失败、语法错误、元素数量为奇数或名称/路径为空时明确报错。`reload` 是保留子命令，不能作为登记工具名。相同目标的重复登记或目录交叉覆盖合并为一个候选。候选依据源状态确定，HOME 文件尚未 apply 不妨碍编辑。脚本、锁文件、生成的补全、公钥和运行时资料不因受管理就自动成为配置入口。

登记文件随 chezmoi 部署。初始化读取已部署登记，命令、工具名补全和帮助共用当前 Shell 的内存快照。修改登记源文件并 apply 后，执行 `config reload` 或重新 `source ~/.zshrc` 才使用新清单。

重载成功后一次性替换内存登记；失败报错并保留已有有效快照。首次初始化失败时 `config` 保持未就绪并明确报错，其他 Zsh 初始化继续执行。重载只刷新登记，不执行 apply、不启动编辑器，也不重新初始化其余 Zsh 配置。

## 命令与参数

| 输入 | 行为 |
|---|---|
| `config`、`config --help`、`config -h` | 显示入口用法和已登记工具 |
| `config reload` | 重读已部署登记，校验后更新当前 Shell 的快照 |
| `config registry` | 通过 chezmoi 编辑登记表源文件 |
| `config ssh` | 展开 SSH 登记，按实际候选数量直接编辑或进入选择 |
| `config zsh` | 选择 Zsh 配置，交给一次 chezmoi 编辑调用 |
| `config zsh --watch` | 选择完成后原样传递 watch 选项 |
| `config git --dry-run --verbose` | 选择完成后原样传递这些原生参数 |
| `config <tool> --help`、`config <tool> -h` | 先显示该工具登记的文件／目录，再显示原生 edit 帮助，不进入文件选择 |

除保留子命令 `reload` 和入口帮助外，首个参数是登记工具名，后续参数原样交给 chezmoi；参数合法性、默认值和退出状态由 chezmoi 负责。调用语义为 `chezmoi edit <选中目标...> <附加参数...>`，入口不再实现一套原生参数解析器。

目标仍来自当前登记快照，目录枚举使用当前默认 chezmoi 上下文；`--source`、`--destination`、`--source-path` 等附加参数只转交编辑调用，由 chezmoi 自身解释。入口不据此改写登记目标或目录枚举，路径与新上下文不匹配时保留原生错误。

`config reload` 不接收原生编辑参数；它的帮助说明重载行为。工具后唯一参数为 `--help` 或 `-h` 时，直接列出登记路径及目录，不为显示帮助枚举目录内文件。混合原生参数保留登记目标并完整转交原生解析，`--help` 可能是带值选项的路径值；其中的真正帮助请求会在候选选择后由 chezmoi 显示。`config registry --apply` 可以沿用原生选项在编辑结束后部署登记，随后仍需显式重载当前 Shell 的快照。

未知工具在选择前报错，返回 2。被配置的工具本身可以尚未安装；入口只需要 Zsh、chezmoi，以及多候选选择时的 fzf。

## 多选交互与源编辑

多个候选通过标准输入交给 `fzf --multi`，显示名称和目标路径。单个候选直接进入编辑，省去选择动作。

| 操作 | 结果 |
|---|---|
| 输入文本 | 筛选候选 |
| 方向键 | 移动高亮项 |
| 没有勾选时 Enter | 编辑当前高亮项 |
| Tab / Shift+Tab | 勾选或取消勾选 |
| 勾选后 Enter | 编辑所有勾选项，未勾选的高亮项不额外加入 |
| Esc / Ctrl+C | 取消，返回 130，不调用编辑器 |

选择结果按登记标识映射为目标数组，通过 NUL 分隔传递结果并保留每个路径参数，不按空格拆分，也不对路径使用 `eval`。全部选中目标交给一次 `chezmoi edit`。

chezmoi 负责源状态、模板、私有属性及编辑器调用。当前编辑器为 `code --wait -n`，多个目标预期在同一新窗口打开多个标签页；这项窗口交互须在实施阶段实测。

2026-10-08 核查的 `edit.apply=false`、`edit.watch=false` 使普通调用只编辑源状态。显式 `--apply` 在编辑结束后部署选中目标；显式 `--watch` 保存任一文件时部署这一轮全部选中目标。入口沿用这两个原生语义。

fzf 仅承担选择；本次调用固定返回格式与确认行为，不修改全局 fzf 设置。取消、无匹配及其他 fzf 失败保留退出码；成功却返回空结果或未知登记标识时返回 2。禁止用空目标意外调用无参数 `chezmoi edit`。

缺少多选所需交互终端时返回 2；缺少依赖时返回 127。编辑失败或目标不受管理时保留 chezmoi 错误，不回退编辑 HOME 文件。

## 补全与加载成本

工具名补全、帮助和选择查询同一份内存登记，首参数补全同时提供保留子命令 `reload`。工具名后的参数复用 chezmoi 原生 edit 补全，提供它支持的参数名、说明和参数值补全；不复制参数清单，不修改已有 `_chezmoi`。

补全不打开 fzf 或编辑器。已核查本机 `chezmoi __complete edit --` 能提供参数名和说明，现有 Zsh 补全使用这一接口；新入口上下文适配须在实施阶段验证。

拟将函数放在 `dot_oh-my-zsh/custom/config/config_edit.zsh`，补全放在 `dot_oh-my-zsh/custom/completions/_config_edit`。现有 `private_config.zsh.tmpl` 负责加载函数文件。该文件定义 `config`、登记读取等函数，然后在顶层调用登记读取函数。

加载链为 `.zshrc → config.zsh → config_edit.zsh → 登记读取函数`。新交互 Shell 执行此链，手动 `source ~/.zshrc` 也重新执行它；不会用“本进程已初始化”标志跳过登记刷新。`config reload` 调用同一登记读取函数，日常命令和工具名补全只查询内存。

初始化不枚举目录、不查询 managed、不启动 fzf/编辑器；登记文件只声明数据。目录枚举按实际编辑的工具执行，原生补全子进程按参数补全需要执行。

2026-10-09 在当前 WSL2、Zsh 5.8.1 和与 HOME 配置相同的文件系统上，临时数据的暖缓存读取、解析与逐项校验增量约为：40 条 0.122 ms/次、160 条 0.487 ms/次、640 条 2.494 ms/次。数字是五轮批量平均耗时的中位数，排除了空循环开销，不包含目录枚举、chezmoi、fzf 或编辑器。选择初始化缓存用于复用登记与明确控制刷新；此测量没有证明几十条登记会造成可感知卡顿。临时数据已删除，该数字不是完整入口的测量结果。

## 初始覆盖清单

以下已确认清单依据 2026-10-09 的 `main`（`92e7f54`）、实际 managed 清单和目标目录内容元数据盘点。17 个现有配置族、28 条文件／目录登记展开为 32 个现有受管文件，均已通过 `chezmoi source-path` 核对源文件。另增加一个尚未实施的 `registry` 条目。路径相对 HOME，目录条目以 `/` 结尾。

| 配置族 | 登记范围 |
|---|---|
| ssh | `.ssh/config`、`.config/1Password/ssh/`（当前含 `agent.toml`） |
| zsh | `.zshrc`、`.p10k.zsh`、`$ZSH_CUSTOM/config/config.zsh` |
| bash | `.bashrc` |
| profile | `.profile` |
| git | `.gitconfig`、`.config/git/`（当前含 `ignore`） |
| cargo | `.cargo/config.toml` |
| conda | `.condarc` |
| gdb | `.gdbinit` |
| vim | `.vimrc` |
| nvim | `.config/nvim/` 下的 `init.lua`、`.neoconf.json`、`lazyvim.json`、`stylua.toml`、`.gitignore` 五个文件，以及 `lua/` 目录 |
| chezmoi | `.config/chezmoi/chezmoi.toml` |
| gh | `.config/gh/config.yml` |
| nix | `.config/nix/`（当前含 `nix.conf`） |
| herdr | `.config/herdr/config.toml` |
| oh-my-posh | `.config/oh-my-posh/`（当前含一个主题 JSON） |
| opencode | `.config/opencode/opencode.json`、`.config/opencode/package.json` |
| systemd | `.config/systemd/user/1password.service`、`.config/systemd/user/cc-switch.service` |
| registry | 新登记文件 `.config/config-edit/registry.zsh` |

`.config/1Password/ssh/`、`.config/git/`、`.config/nix/`、`.config/oh-my-posh/` 和 Neovim 的 `lua/` 当前只含配置，按目录登记。Neovim 和 OpenCode 根目录包含锁文件；Cargo、GitHub CLI、chezmoi、Herdr 和 systemd 的实际目录含缓存、认证、状态或运行时条目，按明确文件登记。systemd 入口只编辑源文件，遵守仓库不自动 enable/start 的边界。新增文件或配置族只修改登记数据；改动逻辑才修改函数。

排除 `.ssh/1Password/config`：其文件头明确标注由 1Password 自动生成，手工修改会丢失。同时排除公钥、`lazy-lock.json`、`bun.lock`、`gh/hosts.yml`、chezmoi 状态数据库、Herdr 日志／套接字／会话资料，以及第三方脚本、补全和仓库文档。

## 迁移与验收

前期 `ssh config`、`zsh config` 与 `zshrc` 的局部实现保存在本 topic 分支（`3b1554e`、`0a3eb57`）。统一入口实施时移除 SSH/Zsh 包装函数，保留既有 `zshrc` 的 chezmoi 源编辑语义。

实施前以当时 main 为基线整合前期改动，保留已有 SSH 和其他配置；从未审查的 worktree 对真实 HOME apply 仍须遵守仓库约束。

实施验收聚焦：

1. 单候选直接编辑，多候选支持不勾选、单选、多选及取消，全部目标只交给一次编辑调用。
2. 文件与目录正确展开、重复目标去重；只包含登记范围内的受管目标。
3. 带空格路径、模板和未部署目标保持源编辑语义；异常或空结果不打开源目录。
4. 原生参数保持参数边界与退出码；普通编辑、apply、watch 符合 chezmoi 原生行为。
5. Zsh 工具名、参数名、说明及原生支持的值补全正常，补全过程不打开选择器或编辑器。
6. 目录只有配置才登记，混合目录按文件登记；初始覆盖表逐项可达。
7. 工具原有程序、alias、function 与 `zshrc` 保持可用；无参数和帮助行为符合契约。
8. 新 Zsh 初始化登记快照，不查询 managed、不启动 fzf/编辑器；日常命令和工具名补全不重读登记文件。
9. 登记修改部署后，当前 Shell 保留旧快照；`config reload` 和重新 `source ~/.zshrc` 均刷新，重载失败保留已有有效快照。
10. `config registry` 编辑正确的登记源文件；工具帮助先显示登记路径再显示原生帮助，帮助不枚举目录或启动选择器。

先完成 SSH/Zsh 并进行现场体验，随后完成其余登记；不增加等待日常观察的阶段。

## 审查状态与依据

六项落地选择已逐项确认：独立登记位置、初始化缓存与 `config reload`、上下文参数保持路径原样、工具帮助前置登记路径、`config registry` 自编辑，以及主线程盘点后由用户复核。用户已于 2026-10-09 确认初始覆盖表和本书面规格；实施计划随后获批准，执行方式为主线程直接实施；设计批准与实现验证分别记录。

实施计划：[Managed Config Editing Implementation Plan](history/2026-10-09-managed-config-edit.md)。

- [ARCHITECTURE.md](../../ARCHITECTURE.md)：源状态与部署目标职责。
- [FORCE_CONSTRAIN.md](../../FORCE_CONSTRAIN.md)：Linux/WSL、秘密与部署边界。
- [chezmoi edit](https://www.chezmoi.io/reference/commands/edit/)：源编辑、多目标和部署选项。
- [chezmoi managed](https://www.chezmoi.io/reference/commands/managed/)：受管目录枚举与路径格式。
- [chezmoi completion](https://www.chezmoi.io/reference/commands/completion/)：原生补全。
- [fzf](https://github.com/junegunn/fzf)：多选、键位与结果传递。


## 实施验证（2026-10-09）

基线 main 为 `92e7f54b93ffe8b5fddf716db2dd32af9b766a4c`；实现分支为 `feat/config-edit-registry`。
仅承接设计文档，不带回前期 Git 编辑器提交；现有 SSH、Herdr 和 Git 编辑器文件相对基线无 diff。
完整登记为 18 个名称、29 对登记；32 个现有文件的源映射逐项验证，新 registry 的 worktree 源映射也已验证。

| 验证 | 实际结果 |
|---|---|
| 核心 `zsh -f tests/test-config-edit.zsh core` | 11 项通过：快照、重载、source、参数、帮助、错误、迁移 |
| 真实选择 `zsh -f tests/test-config-edit.zsh interaction` | Enter、连续 Tab 多选、Ctrl+C 三项通过；固定 reverse 布局保证 Tab 下一项 |
| 真实 ZLE `zsh -f tests/test-config-completion.zsh` | 六项通过；包含原生说明、目录值、等号形式、尾部空参数、引号与字面量 `$()` |
| 原生集成 `zsh -f tests/test-config-edit.zsh integration` | 七项通过；模板源码/硬链接、未部署目标、登记 apply/reload、选中项 apply、多项 watch 和上下文参数 |
| 原有回归 `bash tests/test-herdr-open.sh` | HERDR_OPEN_TESTS_OK |
| 新窗口与两个标签 | 已实际调用集中配置的 `code --wait -n`，传入两个临时源文件，native 返回 0；窗口布局尚未确认，不能标为通过 |

测试仅使用临时 source/destination/config 与无秘密 fixture，不改 HOME、全局 chezmoi 配置或现有工具函数。
原生测试的编辑器替身立即退出会产生 chezmoi “returned in less than 1s” 提示，这是 fixture 行为。
当前原生 `--source-path` 接受受管理绝对目标并返回 0；`--source`/`--destination` 不匹配返回原生错误，入口不适配路径。
原生 `edit --apply` 在临时 registry 的目标父目录不存在时失败；入口不自动创建未登记路径。

部署后的例子：

```zsh
config zsh                 # 多选源配置
config ssh --help          # 登记路径和原生说明
config registry --apply    # 保存源登记并部署
config reload              # 当前 shell 发布新快照
```

实际部署必须让默认 chezmoi source 包含这些新文件；尚未合入时不能只复制 HOME 入口而留用缺少 registry 的旧 source。
需部署的四个目标为 registry、`$ZSH_CUSTOM/config/config_edit.zsh`、`$ZSH_CUSTOM/completions/_config_edit` 和修改后的 config.zsh。

回滚：还原 config.zsh 的加载/alias 区块，删除新增函数、补全和 registry 的源及已部署文件，重新启动 Shell。
已运行 Shell 中的函数和补全不会因删除磁盘文件而自动消失；新 Shell 使用回滚后的配置。


独立整分支审查发现一项参数边界问题，已用核心及原生回归测试先失败再通过验证修复：
`config <tool> --cache --help` 中的 `--help` 是原生选项值，不能丢弃登记目标。
因此只有独立 `--help`/`-h` 使用入口帮助，混合参数走完整转交；不增加原生选项白名单或二次解析器。
修复后的配置入口用例为 27 项，独立审查无其它 Critical/Important/Minor；没有第二轮审查。
窗口布局、真实 HOME apply 和完整私有初始化未验证；不自动扩展到 Windows、路径重映射或登记代码沙箱。


手工验收清单：[config 命令手工验收](history/2026-10-09-managed-config-acceptance.md)。2026-10-09 后续现场核对：默认 source 为 `~/.local/share/chezmoi` 的实现分支，三个新增 HOME 文件与 source 一致，config.zsh 已有加载区块；旧 `/tmp` 实现 worktree 已移除。文件已部署不代表完整初始化及窗口布局验收通过。
