# Neovim C/C++ 与 Rust Implementation Plan

Record status: Completed and HOME deployed 2026-10-22

Source: `docs/exec-plans/completed/2026-10-21-nvim-c-cpp-rust.md` @ `88209a511edd0f5757d2b136ab8c131e4fc8104c`

> **历史执行记录：** 以下步骤、技能要求、命令及验证结果记录原工作流，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../../nvim-editing-experience/migration.md)。

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为现有 LazyVim 接入 C/C++、Rust 的语言服务与社区 snippets，保留手动格式化和已有中文交互。

**Architecture:** 导入当前固定 LazyVim 的两个语言 Extras，以独立用户配置覆盖检查、格式化和调试依赖策略。clangd 由 Mason 管理；rustaceanvim 使用现有 Rust 工具链，两者通过 Neovim 内置 LSP client 接入现有 Blink 与通用操作。

**Tech Stack:** Neovim 0.11.4、LazyVim 15.15.0、Lua、Mason、clangd、rustaceanvim v8.0.5、现有 rust-analyzer／cargo／rustfmt、Blink、friendly-snippets。

**Spec:** [C/C++ 与 Rust 编辑环境设计](../spec.md)

**Status:** 2026-10-21 用户已批准书面规格及计划后的 Native inline 执行；三项任务完成隔离验收，独立审查两项问题已修复并通过整套回归；2026-10-22 用户单独批准 HOME 部署，部署及复验完成。

## Global Constraints

- 本轮只覆盖 D 组 C/C++、Rust；后续顺序 C → B → E → A 保留为未来工作。
- 保留 Neovim 0.11.4、LazyVim 15.15.0、Tree-sitter CLI 0.25.10 及现有 Tree-sitter commit／registry overlay，不批量更新旧插件锁定项。
- rustaceanvim 固定 v8.0.5；不升级 Neovim 来迁就新版插件，不修改上游插件源码。
- 手动执行 `Space c f`；`vim.g.autoformat = false` 是所有文件类型的默认值。
- Rust：`checkOnSave = false`、`cargo.buildScripts.enable = true`、`cargo.buildScripts.rebuildOnSave = false`、`procMacro.enable = true`、`diagnostics.enable = true`；不强制全部 features。
- 不安装或更新 Rust 工具链，不增加调试器、bacon、DAP 或测试框架；保留 Tab／Enter 选中候选确认、输入法及折叠配置。
- 仅 Linux Server／WSL；当前二进制验收平台为 WSL x86_64。不改终端、字体、真实项目构建文件或全局 clangd 配置。
- 本计划批准后可在隔离目录下载官方依赖并验证；真实 HOME 部署须在具体差异可审阅后单独获得批准。合入、push 不在授权范围。

## Review Focus

| 容易遗漏的条件 | 预期与归属 |
|----------------|------------|
| clangd 压缩包能下载，但二进制要求更高 glibc | Task 1 执行版本命令和真实客户端初始化；失败不升级系统／本地编译 |
| Rustup shim 存在，项目指定工具链却缺少 RA 或 rustfmt | Task 2 使用受控缺组件环境验收；诊断明确，编辑器不崩溃、不自动安装 |
| Cargo 项目初始化与保存事件重叠 | Task 2 先等待服务空闲并划分日志区间，再验证保存无检查／重建 |
| Rust Extra 的调试安装与初始化是两条路径 | Task 2 同时查安装清单、adapter 配置、缓冲区映射与实际日志 |
| 路径带空格、同工程多个文件、没有编译数据库 | Task 1/2 的临时工程覆盖这些输入；Task 3 区分项目前提与接入缺陷 |

## 文件与测试边界

| 文件 | 责任 |
|------|------|
| `dot_config/nvim/lazyvim.json` | 分任务添加 `lazyvim.plugins.extras.lang.clangd`、`lazyvim.plugins.extras.lang.rust` |
| `dot_config/nvim/lua/config/options.lua` | 关闭默认自动格式化 |
| `dot_config/nvim/lua/plugins/lang-clangd.lua` | clangd 用户覆盖 |
| `dot_config/nvim/lua/plugins/lang-rust.lua` | Rust 版本、服务策略与调试裁剪 |
| `dot_config/nvim/lua/plugins/chinese.lua` | 为新增动作补现有中文描述表 |
| `dot_config/nvim/lazy-lock.json` | 仅新增插件的经验证 commit |
| `dot_config/nvim/lua/config/mason_clangd.lua`、`mason_registry.lua` | 仅当前包不兼容、必须固定历史 clangd 时新增声明并登记 |
| `docs/generated/2026-10-21-nvim-c-cpp-rust-verification.md` | 实际环境、依赖版本、行为结果和剩余限制 |
| `docs/references/nvim-editing-quick-reference.md` | 用户操作及缺工具／构建上下文处理 |

临时夹具及探针放在独立 `mktemp -d /tmp/nvim-d-XXXXXX` 目录；不新增永久通用测试框架。令 `CASE_DIR` 为该目录，`SOURCE_DIR` 为执行时核实的 feature worktree，后续任务复用二者。复制配置到 `$CASE_DIR/xdg/config/nvim`；使用隔离 data/state/cache，禁止探针调用真实 `config.ime.setup()`。可只读复用现有插件，新增插件、Mason 包与 parser/site 写隔离目录；先关闭自动更新和批量 lockfile 写回。

探针使用 Neovim RPC／实际按键及 LSP 请求，输出每项通过／失败与超时原因；没有服务或请求结果为空不能记为通过。命令统一设置隔离 XDG 环境；若 AppImage 需要 extract-and-run，仅测试进程设置 `APPIMAGE_EXTRACT_AND_RUN=1`，不修改日常安装。

## Task 1：C/C++ 接入与手动格式化

**Files:** 添加 clangd Extra、`lang-clangd.lua`；修改 `options.lua`、新插件 lock 条目、中文表；按需扩展 Mason overlay；开始验证报告。

**Interfaces:** 消费既有 LazyVim 合并配置。产出 `opts.servers.clangd.cmd`（`string[]`，显式 `--clang-tidy=false`）、有效 clangd 安装来源与版本、隔离测试环境 `CASE_DIR`。后续任务复用该环境与关闭自动格式化的默认值。

- [x] **Step 1：建立现场。** 核实分支为 `feat/nvim-editing-experience`、HEAD／工作区与已批准规格一致；记录 `nvim --version`、`getconf GNU_LIBC_VERSION`、Rust 工具路径及既有锁文件哈希到报告。检查是否有新用户改动，保留它们。
- [x] **Step 2：准备隔离兼容检查。** 读取 Mason 当前 clangd package 声明，下载并安装到隔离根；先运行其 `clangd --version`，再以原生 LSP initialize 请求验证可启动。若因 glibc 失败，验证官方 clangd 20.1.8 预编译包；通过才以既有 registry overlay 机制固定该版本。两者均不兼容则报告阻塞，停止 C/C++ 配置交付，不改系统库／构建二进制。
- [x] **Step 3：确认基线缺口。** 在路径含空格的临时目录创建 C 与 C++ 多文件夹具，包含声明、定义、调用、项目 `.clang-format` 和已知 `compile_commands.json`。在未添加 Extra 的配置下请求定义并记录无 clangd 客户端；记录当前保存会否格式化，不假定失败结果。
- [x] **Step 4：实现用户覆盖。** 添加 clangd Extra；`lang-clangd.lua` 保留其命令参数，只将 clang-tidy 切为显式 false；`options.lua` 设置全局 autoformat false。沿用 clangd 根检测，不加 `--query-driver`。中文表增加 `Switch Source/Header (C/C++)` → `切换源文件／头文件`。确认 clangd_extensions 的所选版本兼容现有基线，再用隔离 Lazy 安装所需新增插件，将验证过的新增 lock 条目移回源配置。
- [x] **Step 5：跑实际行为。** 验证 C、C++ 各自定义、引用、悬停、补全、文档／工作区符号、重命名及诊断；`Space c h` 切换头源；检查后台索引保留、clang-tidy 参数确为 false。同根多个缓冲区只复用一个客户端；无数据库夹具允许服务启动并标记回退诊断。保存后文件字节不变，`Space c f` 按项目配置修改内容；确认只有一条格式化路径。结果记录为 `C_CPP_LSP_OK`、`MANUAL_FORMAT_OK`，否则失败并保留日志。
- [x] **Step 6：检查并提交。** 运行 `stylua --check dot_config/nvim/lua/plugins/lang-clangd.lua dot_config/nvim/lua/config/options.lua dot_config/nvim/lua/plugins/chinese.lua`；若新增 overlay，也检查其 Lua 文件；运行 `git diff --check`，预期全部退出 0；对比既有锁项与兼容 pin 无变化。仅暂存本任务文件，提交 `feat(nvim): 接入 clangd 并采用手动格式化`。

## Task 2：Rust 接入与保存开销策略

**Files:** 添加 Rust Extra、`lang-rust.lua`；更新新插件锁条目与验证报告；仅在出现新可见动作时补中文表。

**Interfaces:** 消费 Task 1 的隔离环境和手动格式化默认。产出固定 v8.0.5 的 rustaceanvim，以及其 `server.default_settings["rust-analyzer"]`、`dap.adapter = false`、无自动调试快捷键的 `server.on_attach(client, bufnr)`。

- [x] **Step 1：准备可重复场景。** 在含空格路径下创建无外部 crates 下载的临时 Cargo workspace：普通 lib/bin、`build.rs` 生成的符号、一个本地过程宏 crate。从项目目录核实 rustup 实际选择的工具链及 RA/rustfmt 可运行；不执行 rustup 更新／组件安装。检查 crates.nvim 的所选版本支持现有基线后在隔离目录下载；不以升级旧插件解决兼容失败。
- [x] **Step 2：记录未覆盖策略的证据。** 在禁止自动安装调试包的隔离进程中只合并官方 Extra，记录有效 checkOnSave、重建、全部 features、Mason 清单及调试映射默认值，证明哪些默认值违背 spec；此步骤不运行这些默认检查流程。
- [x] **Step 3：实现精确覆盖。** 添加 Rust Extra；固定 rustaceanvim v8.0.5。设置全局 Rust diagnostics 选 RA；将 spec 中五项布尔设置写入 `server.default_settings`；覆盖旧 `cargo.allFeatures=false` 并使用当前 `cargo.features={}`，保留项目默认 features。保留 lspconfig 的 rust_analyzer/bacon_ls 禁用。只过滤 Extra 引入的 codelldb/bacon 清单项，保留其他安装条目。
- [x] **Step 4：关闭调试初始化并保留已有 LSP 操作。** 用户 `config(_, opts)` 回调将合并后的 opts 写入 `vim.g.rustaceanvim`，通过公开 `dap.adapter=false` 跳过上游 adapter 构建；保留缺 RA 的提示。覆盖 `on_attach`，不创建 `<leader>dr`；复用已有 `Space c a` code action，避免 Extra 的 `<leader>cR` 覆盖通用重命名文件操作。验证全局 LSP 按键能作用于 rustaceanvim 客户端。
- [x] **Step 5：真实客户端验证。** 等待初始化空闲；打开同根多个 Rust 文件并检查只复用一个 RA 客户端、默认 features 未被强制扩大、build.rs／过程宏生成符号可跳转。记录 Cargo 子进程 argv／时间与 RA 日志，分别保存普通 `.rs`、build.rs、过程宏源码：不运行自动检查或重建；调用 v8.0.5 原有工作区重载命令后生成结果更新。Cargo.toml 修改引起元数据重载另记，不当作普通保存检查失败。
- [x] **Step 6：验证剩余接口与错误。** Rust 定义／引用、悬停、符号、补全、重命名、实时诊断与手动 rustfmt 均取得实际结果。隔离 PATH／工具链夹具模拟缺 RA、缺 rustfmt，确认有明确错误、不崩溃、不自动安装。读取 Cargo.toml 才加载 crates.nvim；有依赖查询的网络结果标明实际成功或限制，不伪造缓存成功。
- [x] **Step 7：核查依赖并提交。** 证明未安装 codelldb/bacon/DAP/neotest、无无效调试映射；运行 `stylua --check dot_config/nvim/lua/plugins/lang-rust.lua dot_config/nvim/lua/plugins/chinese.lua` 与 `git diff --check`，预期退出 0，核对旧 lock 条目未变。报告 `RUST_LSP_OK`、`RUST_SAVE_POLICY_OK` 的逐项依据，提交 `feat(nvim): 接入 Rust Extra 并限制保存检查`。

## Task 3：整体验收、速查与部署交接

**Files:** 更新验证报告、操作速查、规格／索引／本计划状态；不增加新的语言功能。

**Interfaces:** 消费 Task 1/2 的有效配置、版本、日志与真实行为结果。产出用户可复现的操作表、受影响文件清单及 HOME 部署／回滚说明。

- [x] **Step 1：补全与公共行为回归。** 对 C/C++、Rust 各选择 friendly-snippets 中实际存在的模板，实际输入验证 Tab／Enter 展开结果相同、占位符前后跳转、无候选 Tab/Enter 行为。空窗口、Markdown、Lua 检查无 clangd/RA/Cargo/crates 误启动；验证已有中文提示、折叠默认与当前 LuaLS 操作。运行 `tests/test-nvim-ime.sh`，预期已有 30 项通过，不触碰真实 Windows 输入法。
- [x] **Step 2：只读核查真实负载。** 从 `project_ongoing`／`self_study` 盘点已有 C/C++、Rust 项目，记录已有编译数据库、Cargo toolchain、目标、生成文件前提；至少核查一个真实项目的根目录与有效服务配置。若进入真实服务分析会执行 build.rs 等写入／构建，则本步骤只做静态前提核查，行为验收保留在临时夹具；不将静态核查描述为项目行为通过。
- [x] **Step 3：更新速查与证据。** 用按键／效果／前提表说明共用 gd/gr/K/Space c f、C/C++ 头源切换、Rust 主动检查与工作区重载；从固定版本实际帮助确认重载命令再写入。记录每项通过、失败、未执行，区分服务器接入、项目构建上下文与网络依赖。不得仅凭 capabilities 列表声称功能通过。
- [x] **Step 4：准备具体 HOME diff。** 使用 `chezmoi --source "$SOURCE_DIR" --refresh-externals=never diff --use-builtin-diff` 并限定改动文件，核对真实 HOME 有无用户新增配置。列出部署目标、将新增／变更的运行时依赖、备份目录 `~/.local/state/nvim-editing-backup/<timestamp>-c-cpp-rust` 与恢复顺序；此时只预览，不 apply、不创建运行时备份。外部包、插件、parser/site 与配置分别列明。明确默认 chezmoi source 可能尚未指向 feature，不能全量 apply 代替定向部署。
- [x] **Step 5：收尾检查并提交。** 检查文档相对链接、`git diff --check`、锁文件差异及测试输出。标记“隔离验收完成／HOME 尚未部署”，记录实际未通过项；若关键验收失败则保持未完成。提交 `docs(nvim): 记录 C/C++ 与 Rust 验收及操作入口`，报告分支、commit、工作区状态，并提交具体部署结果供用户批准。

## 执行与失败边界

每项代码提交都必须达到本任务行为验收；失败先定位依赖／配置／项目上下文，不扩大为工具链管理或系统升级。临时探针只清理由本次创建的目录，保留有用证据摘要。所有任务验收通过也不表示已部署 HOME；用户批准具体部署后才实施备份、定向 apply、真实 HOME 启动检查与试用交接。

计划已按用户批准的 Native inline 执行；隔离依赖安装和测试完成；2026-10-22 HOME 部署已单独获批并复验，后续根据用户日常试用反馈迭代。

## 部署收尾

2026-10-22 用户确认六文件预览及新依赖后完成真实 HOME 部署；具体备份、哈希、版本与复验见[验收报告](../../../docs/generated/2026-10-21-nvim-c-cpp-rust-verification.md#2026-10-22-真实-home-部署与复验)。三个计划任务与后续获批部署均完成，归档到 completed；不代表真实工程、物理终端或其他架构已验收。
