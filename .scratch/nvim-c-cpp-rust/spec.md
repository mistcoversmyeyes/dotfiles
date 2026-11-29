# Neovim C/C++ 与 Rust 编辑环境设计

Spec status: Current

Source: `docs/specs/2026-10-21-nvim-c-cpp-rust-design.md` @ `88209a511edd0f5757d2b136ab8c131e4fc8104c`

状态：Implemented (topic)，已按批准的 Native inline 计划实施；独立审查问题已修复；2026-10-22 用户批准 HOME 部署，部署及复验完成。
日期：2026-10-21
工作分支：`feat/nvim-editing-experience`

## 1. 目标与范围

为现有 LazyVim 补齐 C/C++、Rust 的补全、说明、定义跳转、引用查找、符号、重命名、诊断和社区 snippets，沿用已验收的 Vim 操作及中文提示。配置服务于日常系统开发与学习项目，不写死 DragonOS、用户名或工作区路径。

语言配置按相近工作聚类，顺序为 **D → C → B → E → A**：D 为 C/C++、Rust；C 为 Bash/POSIX sh/Zsh；B 为 Python/Lua；E 为 Markdown；A 为 JSON/YAML/TOML。本规格只覆盖 D，其他组分别规划。

不包含：系统工具链安装与 rustup 配置管理、项目构建文件修改、自动生成 compilation database、调试器、测试框架、终端与字体改动。已有工具链是外部前提。

## 2. 已确认的选择

| 项目 | 行为 |
|------|------|
| 接入方式 | 复用 LazyVim 维护的 `lang.clangd`、`lang.rust` Extras；用用户配置覆盖策略，不修改上游插件 |
| clangd | 当前缺失，由 Mason 管理；安装前验证官方预编译包的系统兼容性 |
| Rust 工具 | rustup stable 提供共享 rust-analyzer；cargo、rustc、rustfmt 仍按项目工具链选择 |
| 格式化 | 手动执行 `Space c f`；关闭默认保存格式化 |
| Rust 保存检查 | 关闭保存触发的 Cargo 检查；需要时由用户主动运行 cargo check |
| Rust 语义准备 | 允许项目加载时为 build.rs、过程宏进行必要的 Cargo 准备；关闭源文件保存触发的构建脚本／过程宏重建 |
| C/C++ 额外检查 | 默认关闭 clang-tidy，保留 clangd 基础诊断 |
| snippets | 复用 friendly-snippets，经官方 coding.nvim-cmp Extra 的 nvim-snippets 接入原生 vim.snippet；不预先编写个人模板集合 |
| 候选匹配 | 2026-10-22 用户批准替换为官方 coding.nvim-cmp Extra；LSP、模板、路径、词语、命令行补全统一连续前缀匹配，禁用模糊／分段匹配；英文字母忽略大小写 |
| 补全按键 | 模板外 Tab／Enter 确认选中项；模板内 Tab 优先跳下一占位符，Enter 接受补全；无适用动作时保留缩进／换行 |
| 版本边界 | 保留 Neovim、LazyVim、Tree-sitter 的现有兼容组合；新增插件固定兼容版本 |

## 3. 组件与职责

```text
LazyVim Extras + 本仓库策略覆盖
├── C/C++：nvim-lspconfig → 内置 LSP client → Mason clangd
│          clangd_extensions → 头文件／源文件切换等增强
├── Rust：rustaceanvim → 内置 LSP client → 现有 rust-analyzer
│         crates.nvim → 仅 Cargo.toml 的依赖说明与补全
└── 共用：nvim-cmp + nvim-snippets + friendly-snippets + 现有 Tree-sitter／中文提示
```

“官方 Extra”指 LazyVim 维护的可选配置组合，不是 Neovim 内置功能。相比自行拼装，复用组合保留其语言集成与后续维护路径；本仓库只拥有用户策略和兼容性约束。

Rust 仅由 rustaceanvim 管理 rust-analyzer，保留 Extra 对 nvim-lspconfig 同名服务的禁用，避免两个客户端重复分析。Cargo.toml 的 crates.nvim 不替代 Rust 源文件的语言服务；仅在读取对应文件时加载，其依赖元数据查询属于该文件的增强。本轮不扩展为所有 TOML 的配置方案。

## 4. 必须覆盖的 Extra 默认行为

### 4.1 手动格式化

在现有 `lua/config/options.lua` 设置 LazyVim 的全局默认 `vim.g.autoformat = false`。这也使已有 Lua/Shell 等缓冲区默认不再保存格式化，符合用户要求的统一手动策略；用户仍可通过现有开关临时启用。

保留 Conform 与 `Space c f`，不新建保存钩子。D 组使用现有 LSP fallback：C/C++ 由 clangd 格式化，Rust 由 rust-analyzer 调用现有 rustfmt；不叠加第二条格式化流程。遵守项目格式配置。手动格式化可能改变整个文件，执行后由用户检查 diff。

### 4.2 C/C++

保留 clangd Extra 的根目录检测、后台索引、补全和头源文件切换。用显式禁用参数关闭其默认 `--clang-tidy`，不写用户全局 `.clangd`，不改项目配置。

优先使用项目已有 `compile_commands.json`、`compile_flags.txt`、`.clangd` 等编译上下文。没有编译数据库时允许 clangd 使用回退参数，但必须将由此造成的头文件、宏或交叉编译诊断问题与配置接入失败区分。发现数据库缺失时说明由项目构建流程提供，不替用户执行构建或更改构建系统。不扩大 `--query-driver` 信任范围。

### 4.3 Rust

| rust-analyzer 策略 | 设置／结果 |
|-------------------|-------------|
| 保存检查 | `checkOnSave = false` |
| 构建脚本 | `cargo.buildScripts.enable = true` |
| 过程宏 | `procMacro.enable = true` |
| 保存重建 | `cargo.buildScripts.rebuildOnSave = false` |
| 实时分析诊断 | `diagnostics.enable = true` |
| 项目 features | 使用项目默认 features；覆盖 Extra 强制启用全部 features 的行为 |

关闭保存检查不等于禁止 Cargo 运行。项目加载时的元数据查询、build.rs／过程宏准备仍可运行 Cargo；修改 Cargo.toml 等项目配置也可引起项目重载。它们与每次保存 Rust 源文件运行检查是不同事件，验收分别观察。

关闭保存重建后，修改 build.rs 或过程宏源码不会自动刷新相应构建产物。需要更新这些结果时，用户主动重载 Rust 工作区；不另写自动监听器。项目元数据使用原生 `RustLsp reloadWorkspace`，构建脚本／过程宏产物使用原生 `RustLsp rebuildProcMacros`；在速查文档分别说明。

rust-analyzer 自身诊断不等同于完整 rustc／Clippy 检查。保存时不出现完整编译器报错是预期取舍，用户通过终端主动检查。

### 4.4 排除调试依赖

当前固定版本的 Rust Extra 会无条件把 `codelldb` 加到 Mason 安装清单，并在配置回调中创建适配器。本轮须同时处理安装清单与初始化行为：不安装 codelldb、不引入 nvim-dap／neotest／bacon，不保留指向未配置调试器的快捷键。

通过 lazy.nvim 的用户覆盖完成：移除新增的调试安装项，以小范围配置回调替换 Rust Extra 的适配器初始化，使用 rustaceanvim 公开配置关闭 DAP adapter，保留合并后的语言服务选项。不改下载目录中的源码、不维护本地补丁。若环境未来主动启用调试功能，应另行调整该策略。

## 5. 版本、启动与外部依赖

现有基线为 Neovim 0.11.4、LazyVim 15.15.0、Tree-sitter CLI 0.25.10，以及仓库已有 Tree-sitter 插件与 Mason registry overlay。此次不升级这一组。

rustaceanvim 固定 **v8.0.5** 并记录 lockfile commit；其声明支持 Neovim 0.11。最新主版本要求 Neovim 0.12，不能直接跟随最新版。其他新增插件同样经兼容性验收后记录 lockfile；保留原有插件锁定项。

clangd 的 Mason 预编译包必须在目标 WSL/Linux 环境完成版本命令和真实 LSP 启动验证，再进入配置交付。不能把 registry 中“有下载包”等同于 glibc 兼容。若当前包不兼容，通过 Mason 固定可运行的官方历史版本并记录安装／恢复入口；不采用本地编译或升级系统库。若无兼容包，报告依赖阻塞，保留原配置。Mason 外部包版本不能只靠 lazy-lock.json 固定。

Neovim 在插件加载前设置 `RUSTUP_AUTO_INSTALL=0`，覆盖插件侧 Cargo 探测及语言服务；RA 进程从已识别的项目根目录启动，编辑器自身 cwd 不变。该策略不修改系统 Rustup 配置。

配置不包含用户绝对路径。首次加载 Rust 插件时，通过 `rustup which --toolchain stable rust-analyzer` 定位 stable 的实际 RA 二进制，直接启动，不通过 `rustup run stable` 或设置 `RUSTUP_TOOLCHAIN=stable` 覆盖项目编译器。项目不必逐工具链安装 RA；cargo、rustc、rustfmt 仍按项目的 rustup 选择规则运行。另一台机器须具备 stable RA 及适用的项目工具链／rust-src／rustfmt。缺少 stable RA 时提示 `rustup component add rust-analyzer --toolchain stable`；不自动安装／更新工具链。当前验收平台为 WSL x86_64，不把通过结果外推为所有 Linux 架构的二进制可用性证明。

保留 Extras 按相关文件类型加载的方式；不打开 C/C++、Rust、Cargo.toml 时，不启动这些语言服务或 Cargo 项目分析。打开相关工程后，首次索引、元数据查询与获准的语义准备会产生工作量，不承诺零开销或固定完成时间。正常工作区避免重复启动同一语言服务。

## 6. 配置产物与维护边界

| 位置 | 责任 |
|------|------|
| `dot_config/nvim/lazyvim.json` | 登记两个语言 Extras |
| `dot_config/nvim/lua/config/options.lua` | 统一默认手动格式化 |
| `dot_config/nvim/lua/plugins/` 下独立语言配置 | clangd／Rust 策略与兼容版本覆盖 |
| `dot_config/nvim/lazy-lock.json` | 新插件的已验证 commit；保留兼容基线 |
| 现有 Mason registry overlay | 仅在 clangd 需要固定外部包版本时扩展，沿用既有机制 |
| [操作速查](../../docs/references/nvim-editing-quick-reference.md) | 新增语言动作、前提、Rust 重载及诊断边界 |
| `docs/generated/` | 实际验证环境、日志摘要、通过与未通过项 |

沿用现有中文描述表，仅补充这次新增动作的中文提示，不翻译所有服务器输出。不改输入法后端、折叠默认、字体或终端设置，补全按键遵循第 2 节的占位符优先规则。

## 7. 验收与失败处理

先在隔离 XDG 配置中验证，再由用户批准部署到真实 HOME。隔离测试不替代日常工程人工验收。

| 场景 | 通过标准 |
|------|----------|
| 空窗口、Markdown、已有 Lua | 新语言服务未误启动；现有编辑、中文提示、补全按键无回归 |
| 小型 C/C++ 多文件工程 | 使用已知编译数据库；实际跳转到定义、查引用、悬停、符号、重命名与诊断可用；头源切换有效 |
| 小型 Cargo 多文件工程 | 实际跨模块定义／引用、说明、补全、符号与重命名可用；仅一个 rust-analyzer 客户端负责该工程 |
| build.rs／过程宏工程 | 初次加载允许准备且结果参与分析；稳定后保存普通 Rust 文件不启动检查，保存构建脚本／过程宏源码不启动自动重建；主动重载可更新结果 |
| 格式化 | 保存故意未格式化文件后字节不变；主动 `Space c f` 按项目规则格式化，只有一条有效处理路径 |
| snippets | C/C++、Rust 各选实际社区模板，Tab／Enter 均展开选中项；补全菜单打开且有选中项时，Tab 仍跳下一占位符且不改变已填文本；Enter 接受候选，Shift+Tab 向后跳转；无候选时按键行为正常 |
| 调试与检查依赖 | 未因本次 Extra 安装 codelldb／bacon／DAP；无无效调试快捷键；clang-tidy 显式禁用 |
| 缺少 Rust 组件 | 明确报告缺少 stable RA 或项目所需组件，编辑器正常可用，不启动自动安装流程 |
| 真实项目 | 从实际使用项目只读核查根目录与编译／Cargo 上下文，记录依赖缺失、项目限制；不修改业务文件、不把小样例通过写成真实项目完全通过 |

记录服务端版本、有效配置、客户端数量与关键进程日志。clangd 基础诊断与 clang-tidy 的区别不能仅凭“有诊断／没诊断”判断；Rust 保存限制也不能仅凭配置字段存在判定通过。允许加载阶段完成后再观察保存阶段，分别标记事件。

部署前预览限定文件 diff、备份受影响配置和版本清单；按批准的 feature source 定向 apply，不对真实 HOME 全量覆盖。外部工具安装、插件锁文件、parser/site 与配置的恢复责任分开记录，不把恢复配置误称为恢复全部运行时。用户已批准计划后的隔离实施；本轮具体 HOME diff 已于 2026-10-22 获批，已定向部署并复验。

## 8. 依据与验证边界

2026-10-21 已只读核查现有 LazyVim 15.15.0 的两个 Extra 与本地工具路径：clangd 缺失，rust-analyzer/cargo/rustfmt 可由现有环境提供。规格形成时尚未安装新依赖。随后隔离实施的真实客户端验收与限制见 [验收报告](../../docs/generated/2026-10-21-nvim-c-cpp-rust-verification.md)。

- [LazyVim clangd Extra](https://www.lazyvim.org/extras/lang/clangd)、[Rust Extra](https://www.lazyvim.org/extras/lang/rust)：概念入口；实现以当前固定 LazyVim 源码为准。
- [rustaceanvim v8.0.5](https://github.com/mrcjkb/rustaceanvim/tree/v8.0.5)：版本前提、公开配置与单一客户端责任。
- [rust-analyzer 配置](https://rust-analyzer.github.io/book/configuration.html)：保存检查、构建脚本、过程宏及项目元数据事件。
- [clangd 配置](https://clangd.llvm.org/config)：编译上下文与项目配置。
- [已有通用编辑规格](../nvim-editing-experience/spec.md)：本轮继承的交互基线。

书面规格与[实施计划](history/2026-10-21-nvim-c-cpp-rust.md)已批准，执行方式为 Native inline；HOME 部署在单独批准后完成，未合入或 push。
