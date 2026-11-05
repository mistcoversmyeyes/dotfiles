# CMake 导航候选：neocmakelsp 隔离验证

日期：2026-10-09。分支：`feat/vscode-system-editing`。本轮输出是候选可行性结论，不是安装或部署结果。

## 已确认需求

- 用户基本未操作过 CMake 配置及跨平台构建，当前关注阅读和基础编辑。
- 保留现有补全、说明与 snippets，补齐文档符号和定义跳转。
- 用户选择先验证候选；本次没有修改日常 VS Code 配置或安装扩展。

## 探针

使用官方发布的 `neocmakelsp` v0.11.2 Linux x86_64 二进制。下载包 SHA-256 与官方校验文件一致：

`d9e71ea1cfd6584689b4fc8e985285c30247f9af393b77cb2460a969ff79abfe`

临时目录：`/tmp/vscode-cmake-probe-20261009/`。stdio JSON-RPC 客户端打开一个 CMakeLists.txt；两个被递归 include 的文件不需要预先打开。

测试文件包含本地函数、宏、变量，以及 `CMakeLists.txt → cmake/helpers.cmake → cmake/nested/leaf.cmake` 引用链。根文件还包含配置执行哨兵：只有执行该项目的 CMake 脚本，才会生成 `configured.txt`。

初始化选项关闭 `scan_cmake_in_package`、semantic token、LSP snippets、格式化及 lint，以单独验证导航与基础语言能力。通过临时 XDG cache/config/data 目录隔离用户状态，没有重定义 HOME。

## 结果

| 检查 | 结果 |
|------|------|
| 文档符号 | 返回 project、set、local_echo、local_macro；函数和宏还有 Block 子节点 |
| 本地函数定义 | 指向 local_echo 声明，选中名称正确 |
| 本地宏定义 | 指向 local_macro 声明，选中名称正确 |
| 变量定义 | 指向 PROBE_VALUE 声明，选中名称正确 |
| 被 include 文件中的函数 | 指向 helpers.cmake 中 external_echo 声明 |
| 递归 include 文件中的函数 | 指向 leaf.cmake 中 leaf_echo 声明 |
| include 文件跳转 | 指向 helpers.cmake |
| 补全 | 返回 929 个条目，包含以上三个函数名 |
| 悬停 | message 命令返回内置说明 |
| 源文件完整性 | 三个测试源码未修改，配置执行哨兵未生成 |
| 服务生命周期 | 完成 shutdown／exit 后退出码 0，没有探针服务进程残留 |

两次最终功能检查通过，其中一次带 strace，另一次不带。此前两次退出未通过是探针协议问题：第一版没有完成 exit 通知，第二版发送 `params: null` 被该服务拒绝；最终发送不带 params 的 shutdown 请求并完成退出流程。没有修补语言服务器。

## 开销与副作用

- 无 strace、服务缓存为空的一次小型探针：initialize 响应约 3.4ms，工作区初始化完成约 1630.8ms。不是 VS Code 新窗口启动时间，也不是大型真实项目性能结论。
- 进程跟踪确认内置信息生成调用 `cmake --system-information`，触发了 C/C++ 编译器识别和试编译。它没有配置或构建测试项目，但存在额外初始化工作。
- `scan_cmake_in_package=false` 能限制深层包文件扫描；它不关闭内置信息生成或编译器探测。
- 测试目录已有 build/ 时，初始化生成 `build/.cmake/api/v1/query/client-neocmake/query.json`。
- 正常关闭服务生成 `.cache/neocmakelsp/` 下的项目缓存及该子目录的 .gitignore。源文件没有被改写。
- 带 strace 的运行约 11 秒就绪，跟踪明显改变开销，不能用于预测日常编辑体验。
- 临时二进制与证据仍在上述 /tmp 目录，未安装到用户 PATH 或 VS Code；进程均已结束。

## 已选接入方案

2026-10-10：用户明确选择复用 Simple LSP Client；该决定纳入后续设计，尚未实施日常配置变更。

复用当前已安装的 `wdomitrz.simple-lsp-client` 0.1.22：其 schema 与实现支持 cmd、filetypes、initializationOptions，按打开文档的语言启动服务。可将本服务限定为 cmake，并传入已验证的扫描限制。

接入时 CMake Tools 保持启用，构建功能保留；设计中关闭其 enableLanguageServices，避免两套重复的补全和悬停提供器。当前 configureOnOpen、configureOnEdit、enableAutomaticKitScan 均为 false，保留这些设置。

另一种接入是官方 neocmakelsp-vscode 扩展：当前 manifest 声明 onLanguage:cmake，但客户端只暴露少量选项，未提供通用 initializationOptions 设置，代码默认不传 scan_cmake_in_package=false。它还会在需要时自动下载服务。因此对于本次控制附加工作量的目标，复用已有通用客户端更合适。

上述接入方案尚未实施；VS Code `@`／F12 的端到端验收留到实际接入后。

## 来源与复核入口

- [官方 v0.11.2 发布](https://github.com/neocmakelsp/neocmakelsp/releases/tag/v0.11.2)。
- [固定版本初始化实现](https://github.com/neocmakelsp/neocmakelsp/blob/v0.11.2/src/languageserver.rs)、[初始化配置](https://github.com/neocmakelsp/neocmakelsp/blob/v0.11.2/src/languageserver/config.rs)、[项目扫描与缓存](https://github.com/neocmakelsp/neocmakelsp/blob/v0.11.2/src/scansubs.rs)。
- [官方客户端 manifest](https://github.com/neocmakelsp/neocmakelsp-vscode/blob/master/package.json)、[客户端实现](https://github.com/neocmakelsp/neocmakelsp-vscode/blob/master/src/extension.ts)。客户端 master 是本次核查快照，后续安装时需核对实际版本。
- 已安装通用客户端的 package.json 与 dist/extension.js：`/home/yuming/.vscode-server/extensions/wdomitrz.simple-lsp-client-0.1.22/`。
- 探针代码：临时目录 probe.py；最终原始响应：untraced-cold-results.json、passed-traced-results.json；执行跟踪：passed-traced-process-file.trace。
