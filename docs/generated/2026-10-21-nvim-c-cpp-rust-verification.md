# C/C++ 与 Rust 隔离验收

日期：2026-10-21。当前：隔离验收完成；独立审查的两项 Important 已修复并完成整套回归。2026-10-22 已经用户批准部署至真实 HOME，并完成配置与运行时复验。

## 环境与依赖

- Neovim 0.11.4、glibc 2.35、LazyVim 15.15.0；既有插件锁定项全部保留。
- Mason 官方预编译 clangd 23.1.0：版本命令及 Neovim LSP initialize 成功；不需要历史版本 overlay。
- clangd_extensions.nvim：`78c2ecd659d54972be17aa6ba2deac3c53223b80`，上游声明 Neovim 0.10+。
- 本次隔离目录：`/tmp/nvim-d-aoo_3076`。既有插件只读复用，Mason/site 复制到隔离目录；输入法 setup 在探针中停用。
- 当前默认 `nightly-2026-02-24` 的 rust-analyzer shim 不能运行，报告缺组件；stable 的 rust-analyzer 1.98.1、cargo 1.98.1、rustfmt 1.9.0 可运行。未安装／更新工具链。

## C/C++：24 项通过

| 场景 | 实际结果 |
|------|----------|
| C 与 C++ 各自跨文件定义、引用、悬停、补全、文档符号、工作区符号、重命名 | 均获得真实 clangd 结果；定义指向实现，引用／重命名包含多文件 |
| 头源切换 | 从 lib.c/lib.cpp 使用 Space c h 跳到对应头文件 |
| 诊断 | 故意未定义符号产生实际诊断 |
| 保存与手动格式化 | 保存文件字节不变；Space c f 使用项目 `.clang-format` 的四空格规则 |
| 有效启动参数 | 保留后台索引；显式 `--clang-tidy=false` |
| 多文件、带空格路径 | 相同工程复用一个 clangd 客户端 |
| 没有编译数据库 | 独立目录可启动服务，记录为回退上下文；不代替真实交叉编译工程验收 |

探针：`python3 /tmp/nvim-d-aoo_3076/probe.py cpp`；输出 `C_CPP_LSP_OK MANUAL_FORMAT_OK 24`。详细 JSON、服务日志保留在该临时目录；此报告保留结果摘要，临时路径不是长期测试入口。

基线 RED：有效命令只有 `clangd`，autoformat=true，所需策略断言失败。Mason 在隔离安装后自动启用 clangd，因此未将“有进程”当作 Extra 已正确接入的证据。

探针修正记录：Lazy 不把逐项软链接当作已安装目录，改用仅测试进程的 dev 路径解析；头源切换应从配对的 lib 源文件测试，不能要求 main.c 找到不存在的 main.h。两项均未改产品逻辑。

snippets 与真实工程的静态前提核查结果见下文；静态核查不代替项目行为验收。

## clangd 23 参数兼容修正

在真实 LSP 日志发现旧 Extra 的无值 `--function-arg-placeholders` 参数被判无效，以及旧 `offsetEncoding` 能力已废弃。分别改用显式 `true` 与标准 `general.positionEncodings={"utf-16"}`；第一次修正后 24 项仍通过，但 lspconfig 的底层默认值重新注入了旧编码字段；因此在公开 before_init 钩子中清理最终 initialize payload，再验证日志。未修改 clangd 或 LazyVim 源码。

最终编码修正结果：24 项通过；新 LSP 日志同时不含无值参数错误和废弃编码警告（`CLANGD_23_COMPAT_WARNINGS_CLEARED`）。

## Rust：19 项行为检查与 2 项缺组件检查通过

- rustaceanvim v8.0.5：`f69c85a955b9a83d495e3dc8d43adb6364a0b765`；crates.nvim：`7039bc1d130e424232a7aa64ceddb170a154ff5b`。
- 临时 workspace 明确使用已安装 stable；不修改用户默认 nightly。含 lib/bin、本地过程宏与 build.rs，路径包含空格，无外部 crate 下载。
- 实际跨模块定义、引用、悬停、补全、文档／工作区符号、重命名、诊断均成功；同根多文件只复用一个 RA 客户端。原有 LSP 按键可用，未注册无效调试快捷键。
- 初始 build.rs／过程宏准备运行 Cargo check；保存普通 Rust、build.rs、过程宏源码后均没有新的 Cargo check/build/clippy。日志中仍有根检测／元数据查询；本策略不承诺零 Cargo 进程。
- 修改 build.rs 输出后，保存期间 generated.rs 内容保持旧值；显式 `RustLsp rebuildProcMacros` 后内容实际从 42 更新为 43（复测反向更新也通过）。`RustLsp reloadWorkspace` 仅刷新项目／元数据，不能用它替代强制重建。
- 保存不改变格式，Space c f 经 RA/rustfmt 使用项目规则格式化；模拟 rustfmt 程序缺失时收到明确路径错误，客户端与编辑器仍存活。
- Cargo.toml 打开前 crates.nvim 未加载，打开后加载；夹具只有本地依赖，没有把在线 crates.io 查询记为通过。
- Mason 清单不含本轮排除的 codelldb/bacon；未引入 DAP/neotest；未修改上游源文件。
- 使用真实存在但缺 RA 的 nightly 复测：日志明确指出工具链与缺失 binary，仍可编辑文本；配置传入 `RUSTUP_AUTO_INSTALL=0`，未执行组件／工具链安装。

命令：`python3 /tmp/nvim-d-aoo_3076/probe.py rust` 输出 `RUST_LSP_OK RUST_SAVE_POLICY_OK 19`；`probe.py rust_missing` 输出 `RUST_MISSING_COMPONENT_OK 2`。Cargo 观测仅对隔离进程设置 CARGO_HOME 与透传日志 wrapper；首次仅改 PATH 的探针未捕获 RA 直接选择的 cargo proxy，已纠正，未将该不完整日志当作保存策略证据。

兼容覆盖中删除了上游旧 `cargo.allFeatures/loadOutDirsFromCheck` 字段，通过当前 `cargo.features={}` 保留项目默认 features；未扩展为旧版 RA 的兼容框架。锁文件恢复 lazy.nvim 的紧凑布局，既有条目值不变。

## Snippets 与公共回归

| 核查 | 结果 |
|------|------|
| 社区模板与按键 | 7 组通过：C／C++／Rust 的 for 模板分别使用 Enter 和 Tab，展开文本一致；各自占位符前后跳转及普通 Tab／Enter 通过 |
| 公共行为 | 7 项通过：空窗口／Markdown／Lua 无 clangd、RA、crates 误启动；LuaLS 真实文档符号请求有效；新动作中文描述、默认展开折叠、手动格式化默认值正确 |
| 输入法 | 既有 30 项通过：state 11、backend 7、events 12；没有调用真实输入法 |
| 锁定与格式 | 旧 lock 条目逐一比对不变；改动 Lua 的 Stylua 检查通过；不升级既有 Neovim／LazyVim／Tree-sitter 兼容组 |

命令分别为隔离 `probe.py snips`、`probe.py generic`、`APPIMAGE_EXTRACT_AND_RUN=1 bash tests/test-nvim-ime.sh`。本轮没有重新宣称物理终端按键、输入法焦点或全语言功能验收。

探针修正：带默认内容的 C++／Rust 占位符处于选择模式，不能用插入模式的 Ctrl+e 当作关闭菜单；占位符测试改用 Blink 公开 hide 接口确保没有候选后测试跳转。LuaLS 的复制包仍含绝对 HOME 启动 wrapper，隔离探针改用复制后的实际 binary，并把 log/meta 指向临时目录；原失败为隔离夹具问题，未修改产品配置或申请写 HOME。

## 真实项目：只读前提核查

| 项目 | 发现 | 验收边界 |
|------|------|----------|
| CS149 ASS1/prog1_mandelbrot_threads | 有 Makefile，无当前目录 compile_commands.json；clangd 根标记可使用 Makefile | 未启动实际工程索引，未生成编译数据库，回退不能保证 ISPC 等生成头上下文 |
| DragonOSDev/DADK | workspace 有四个 members，指定 nightly-2025-08-10；组件清单未声明 RA | 未运行 Cargo／build.rs；不能把 stable 夹具成功写成 DADK 工具链可用 |
| rCore-Tutorial-Code-2025S | 指定 nightly-2024-05-02、minimal profile，组件清单未声明 RA | 未安装旧工具链，未启动工程分析 |

## 已批准的真实 HOME 部署范围

部署前完整限定 diff：[HOME 预览](2026-10-21-nvim-c-cpp-rust-home.diff)。预览由 builtin diff 生成，无 GUI 窗口。四个已有目标与实施前 feature 基线一致，两个新目标不存在；没有发现本次部署会覆盖额外手工改动。

| 目标 | 动作 |
|------|------|
| `~/.config/nvim/lazyvim.json` | 登记两个 Extras |
| `~/.config/nvim/lazy-lock.json` | 只增加三个插件锁条目 |
| `~/.config/nvim/lua/config/options.lua` | 默认手动格式化、RA 诊断来源与工具链自动安装防护 |
| `~/.config/nvim/lua/plugins/chinese.lua` | 增加头源切换中文标签 |
| `~/.config/nvim/lua/plugins/lang-clangd.lua` | 新增 clangd 策略与版本兼容覆盖 |
| `~/.config/nvim/lua/plugins/lang-rust.lua` | 新增 Rust 策略与兼容版本 |

新增运行时：clangd 23.1.0；clangd_extensions.nvim、rustaceanvim v8.0.5、crates.nvim 三个锁定插件；当前 HOME 尚缺的 cpp／rust／ron 三个解析器。现有 Tree-sitter CLI 0.25.10 及其他旧插件不变；解析器使用原有安装流程，未编译或分发 Tree-sitter CLI。Rust 工具链组件安装不在这次部署中。

用户批准后，先建立 `~/.local/state/nvim-editing-backup/<timestamp>-c-cpp-rust`，记录六个目标原始字节、权限、存在性与哈希，以及相关插件／Mason package／parser/site 清单。只对上述六个目标定向 apply；只准备新增运行时，不批量更新插件。部署后以真实 HOME 配置、临时夹具启动复验，再交给用户在日常项目试用。

回滚先恢复六个配置目标（原不存在的两个新文件删除），再按部署前清单恢复／移除本次新增运行时。Mason 会自动启用已安装 clangd，若本轮新装也需撤回才能恢复原基线；只撤配置不足。插件和 parser/site 依赖一起核对，保留后来由用户独立添加的状态，不删除项目 target 或共享缓存。默认 chezmoi source 仍需显式核查，不能用无 source 限定的全量 apply。

以上是部署前审阅范围；2026-10-22 用户回复“确认”后，已执行下方记录的定向部署，未合入或 push。

## 2026-10-22 独立审查与一次修复

独立审查范围 `4fd5027..0e31780`：两项 Important，无 Critical／Minor。审查指出两项旧测试外层环境掩盖的真实问题，已在一次修复中处理：

| 问题 | RED 证据 | 修复与 GREEN 证据 |
|------|----------|------------------|
| 只给 RA 设置禁自动安装变量，遗漏插件先执行的 Cargo metadata | 外层清除变量，用不执行 rustup 的受控 Cargo 代理记录实际 env；metadata 收到 None | 在 options.lua 提前设置 Neovim 子进程环境；metadata 与后续子进程均收到 0，2 项通过 |
| 从工程外打开文件，RA shim 继承编辑器 cwd，选中默认 nightly | 编辑器在工程外、项目 rust-toolchain 指定已安装 stable、无外层 RUSTUP_TOOLCHAIN；原配置 RA 启动失败 | 使用 rustaceanvim 与 Neovim 公开 cmd/RPC 接口，以识别出的 root_dir 作为 RA 进程 cwd；定义请求成功，编辑器 cwd 不变，2 项通过 |

最终整套测试不再从外部为 Rust 注入 RUSTUP_AUTO_INSTALL／stable override；项目通过自己的 rust-toolchain.toml 选择 stable。缺组件夹具仅按需显式模拟 nightly。整套结果：C/C++ 24、Rust 19、缺组件 2、snippets 7 组、公共回归 7、防自动安装 2、工程外打开 2，及原有输入法 30 项全部通过。命令 `bash /tmp/nvim-d-aoo_3076/full-suite.sh`，退出 0。

禁止自动安装仅是 Neovim 及其后代进程的环境策略，不修改系统 Rustup 配置；从 Neovim 终端运行 Cargo 同样不自动拉取缺失工具链，用户仍可主动执行显式安装。Rust 的进程 cwd 通过公开接口设置，无上游补丁。

未再次派发审查；两个修复均有先失败、后通过的独立场景和绿色整套回归。原 IME 物理体验、真实 HOME、实际工程完整分析、其他架构与在线 crates.io 查询依旧保留上述验收边界。

### 实施调整与代价

| 调整 | 代价／边界 |
|------|------------|
| Mason 安装后会自动启用 clangd，基线按有效设置与真实行为验收 | 不再把“有进程”当作 Extra 接入证明 |
| 删除 RA 旧字段，通过 cargo.features 保留默认 features | 不维护更旧字段的兼容层 |
| 补充 clangd 23 的布尔参数与标准编码协商 | 多维护两处兼容覆盖 |
| 区分元数据重载与宏／构建产物重建 | 用户需区分两个原生命令 |
| 本轮只保留既有 IME 自动化回归 | 不新增物理终端通过声明 |
| HOME 部署单独审批 | 2026-10-22 已获批准，已限定六文件部署 |
| 真实项目仅做前提核查，其他架构／在线查询未测 | 不能把临时夹具通过外推到这些场景 |

没有待处理的 Minor。实现保留在 feature 分支，未合入、未 push。

## 2026-10-22 真实 HOME 部署与复验

用户明确确认上述六文件 diff 及已验证新依赖的部署。

- 备份：`/home/yuming/.local/state/nvim-editing-backup/20261021T171354Z-c-cpp-rust`，包含六目标的存在性／权限／哈希、四个原文件、原插件 HEAD、Mason package 清单与 site 文件哈希；`manifest.json` 另记录部署后文件哈希及验收结果。
- 来源：`feat/nvim-editing-experience` 的 `33c098a`；显式 source 定向 chezmoi apply 六文件，排除 scripts，未做全量 apply。
- 新运行时：复用已验证的官方下载缓存安装 clangd 23.1.0 与三个锁定插件；准备 cpp/rust/ron parser 及对应 revision。不是修改上游插件，也没有批量更新旧插件。
- 真实 HOME 配置与 source 六文件哈希完全一致；所有原插件 HEAD、无关 Neovim 配置哈希不变。Mason 只新增 clangd；Tree-sitter CLI 仍为 0.25.10。
- 使用真实 `~/.config/nvim` 与 `~/.local/share/nvim`，没有 dev 路径替代，重新跑 C/C++ 24、Rust 19、缺组件 2、snippets 7 组、公共回归 7、防自动安装 2、工程外打开 2，全部通过。三个新 parser 均从真实 HOME 加载并解析有效文本成功。
- 复验仅将 state/cache、工程夹具和日志放临时目录，关闭自动更新／安装、以测试 stub 禁用 IME 切换；未对物理输入法或终端 UI 作新验收声明。测试没有打开 GUI 窗口。
- 当前默认 nightly 的 RA 组件仍缺失；没有安装或修改 Rust 工具链。已存在的 stable 由夹具的 rust-toolchain.toml 选择，验证项目工具链识别，不代表所有真实工程前提已满足。

真实 HOME 命令：`bash /tmp/nvim-d-aoo_3076/full-home-suite.sh`，退出 0；输出与 JSON 位于该目录的 `*-home-result.log`／`*-home-results.json`。临时证据不是长期运行入口。之后重新启动 Neovim 即可日常试用。

当前状态：D 组实现、独立审查修复、用户批准的 HOME 部署及复验均完成。保留 feature 分支供试用反馈；未合入、未 push。

默认 source 实时核查：仍为 `/home/yuming/.local/share/chezmoi`，分支 `feat/config-edit-registry`；没有切换默认 source 或改动另一工作区。后续在合入前，重新部署本轮配置仍需显式指定 `/home/yuming/.codex/worktrees/8b48/chezmoi`；从默认 source 全量 apply 会使用另一分支的旧配置。


## 2026-10-22：共享 stable RA（替代逐项目 RA shim）

用户选择由 rustup stable 提供一份 RA。现场 `rustup which --toolchain stable rust-analyzer` 与实际版本命令确认 stable RA 1.98.1 已安装，因此没有重复安装、更新工具链或修改默认 nightly。

`lang-rust.lua` 在 Rust 插件首次加载时定位 stable 的实际二进制；直接启动并保留项目根目录作为进程 cwd，不注入 stable 工具链环境变量。Cargo、rustc、rustfmt 继续按项目规则运行；提前设置的 `RUSTUP_AUTO_INSTALL=0` 保留。以上替代前文“项目缺少 RA 即无法启动服务”的旧行为，旧段落保留为当时的验收记录。

| 验证 | 结果 |
|------|------|
| 原配置回归复现 | 临时工程指定已安装但缺 RA 的 nightly-2026-02-24；旧 shim 未能初始化 LSP |
| 新配置隔离与真实 HOME 各 4 项 | 工程外打开文件后跨文件定义成功；编辑器 cwd 不变；实际进程使用 stable RA，环境无 RUSTUP_TOOLCHAIN 覆盖；工程 rustc 仍为 1.95.0-nightly |
| nightly 工程 Rust 行为，隔离与真实 HOME 各 19 项 | 补全、说明、定义、引用、符号、重命名、build.rs／过程宏定义、单客户端、初次准备、保存策略、手动格式化、自身诊断、主动重建、Cargo.toml 延迟加载、无调试插件、缺格式化器报错均通过 |
| 缺依赖 2 项 | 缺 rustup、缺 stable RA 均给出明确提示；受控 rustup 仅收到 which 参数，无自动安装命令 |
| 配置检查 | StyLua 与 git diff --check 通过；真实 HOME 文件与 feature source 一致 |

验证使用 `/tmp/nvim-d-aoo_3076/probe-stable.py`、`probe-stable-home.py` 的 `rust_stable`／`rust` 模式及 `stable-error-cases.lua`。临时工程使用真实已安装 nightly、自己的 rust-toolchain.toml，无外层 stable override；未对 DragonOS/DADK 业务工程运行构建脚本，也未验证所有历史 nightly 的兼容性。

此次仅更新真实 HOME 的 `~/.config/nvim/lua/plugins/lang-rust.lua`。原文件备份：`~/.local/state/nvim-editing-backup/20261022T053931Z-stable-ra/lang-rust.lua`，同目录 manifest 记录目标与旧哈希。回滚时恢复该单文件，并同步调整 feature source，避免后续 apply 再覆盖。配置仍位于 `feat/nvim-editing-experience`；未合入或推送。


## 2026-10-22：修复占位符内补全抢占 Tab

用户现场：模板占位符内输入字符后出现补全菜单，Tab 接受候选，无法直接跳到下一占位符。原配置将 accept 放在 snippet_forward 之前；此前的占位符验收先调用 hide 收起菜单，遗漏了“有选中候选时仍应跳转”的场景。

复现：Rust 社区 for 模板的首个占位符输入 form，选中 format 候选，按 Tab。旧配置插入 format!("") 而未跳转，回归断言失败。仅提前 snippet_forward 仍可能保留手动选择候选产生的 auto_insert 预览（format!），因此最终修复在跳转前通过 Blink 公开 cancel 接口撤销预览，再在回调中跳转；没有菜单时直接跳转。Tab 与 Shift+Tab 共用该逻辑；Enter 保持接受候选，模板外 Tab 保留原有接受候选、AI 操作与 fallback。

| 验证 | 结果 |
|------|------|
| 菜单打开且手动选择候选，Tab | 取消预览，保留 form 原文并跳到下一占位符 |
| 下一占位符输入 form 后打开并选择候选，Shift+Tab | 同样取消预览并保留输入，回到上一占位符 |
| 占位符内 Enter | 接受选中的 format 模板 |
| 原有 7 组回归 | C/C++/Rust 各自 Tab 与 Enter 展开一致；无菜单时正反向跳转；普通文本 Tab 缩进与 Enter 换行通过 |

以上 3 项冲突场景与 7 组回归均在隔离 source 配置和真实 HOME 配置通过。使用 `/tmp/nvim-d-aoo_3076/probe-priority.py`、`probe-priority-home.py` 的 snips_priority 与 snips 模式；StyLua、git diff --check、source/HOME 单文件比对通过。测试使用实际 Blink/friendly-snippets 和真实按键输入，所有文本操作位于临时缓冲区。

仅部署 `~/.config/nvim/lua/plugins/completion.lua`，旧文件备份到 `~/.local/state/nvim-editing-backup/20261022T071401Z-snippet-tab/completion.lua`。本节替代前文及旧速查表中“先收起菜单再跳占位符”的操作要求。现有 Neovim 进程需重新启动以加载新映射。
