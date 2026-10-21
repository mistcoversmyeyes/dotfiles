# C/C++ 与 Rust 隔离验收

日期：2026-10-21。当前：C/C++ 与 Rust 隔离语言服务验收完成；snippets 与公共回归待完成。真实 HOME 未部署。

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

snippets 与日常工程核查将在整体验收中补充；当前不作这些项目的通过声明。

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
