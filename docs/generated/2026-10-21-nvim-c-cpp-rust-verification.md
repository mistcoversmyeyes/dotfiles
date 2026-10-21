# C/C++ 与 Rust 隔离验收

日期：2026-10-21。当前：Task 1 已验证；Rust 与整体验收尚未完成。真实 HOME 未部署。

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

Rust、snippets 与日常工程核查结果将在对应任务后补充；当前不作通过声明。

## clangd 23 参数兼容修正

在真实 LSP 日志发现旧 Extra 的无值 `--function-arg-placeholders` 参数被判无效，以及旧 `offsetEncoding` 能力已废弃。分别改用显式 `true` 与标准 `general.positionEncodings={"utf-16"}`；第一次修正后 24 项仍通过，但 lspconfig 的底层默认值重新注入了旧编码字段；因此在公开 before_init 钩子中清理最终 initialize payload，再验证日志。未修改 clangd 或 LazyVim 源码。

最终编码修正结果：24 项通过；新 LSP 日志同时不含无值参数错误和废弃编码警告（`CLANGD_23_COMPAT_WARNINGS_CLEARED`）。
