# 设备树、汇编、Kconfig：隔离语言服务验证

日期：2026-10-10。主题：DEV-01。分支：`feat/vscode-system-editing`。

## 结论

- 设备树：发布包验证了标准属性补全／说明、文档符号、跨两层 include 的定义、节点最终状态、标准类型错误；小型项目 bindings 验证了专有属性说明、枚举补全、类型错误及 overlay 定义位置。可以进入接入设计。
- Kconfig：发布包验证了补全／说明、文档符号、递归 source 定义与带变量的 source 文件跳转。工作区边界和主动扫描行为已复现，可以带着这些边界进入接入设计。
- 汇编：原版源码构建验证了所选四种 GNU 架构的指令补全／说明、同文件标签符号与跳转。MASM PROC 过程与跨 include 标签导航未满足要求；语言模式切换不改变后端方言。另有二进制兼容与诊断协议问题，不能标记为可直接接入。

这是后端 stdio LSP 探针，不是 VS Code Default／WSL 的端到端验收。没有安装日常扩展、修改日常设置／snippets、修改真实项目或运行 chezmoi apply。临时源码构建没有任何补丁。

## 固定版本与来源

| 服务 | 实际测试版本 | 获取与完整性 |
|------|--------------|------------|
| 设备树 | devicetree-language-server 0.14.1 | npm 发布包；SHA-512 与 registry integrity 一致；对应源码 gitHead 为 `2b1140ff90970540515852fd5985909c1b1c7b49` |
| Kconfig | kconfig-lsp v0.3.4 | 官方 x86_64 Linux 发布包；SHA-256 `14c6a138ab4e0589103395c273a60ac4a7fc4b519e7c75f983cbefb61e40d6f6`，与 GitHub release digest 一致 |
| 汇编 | asm-lsp v0.10.1 | 官方包 SHA-256 `2a2f386c10348e365df484d5c66d084813e7dbf8ab4e9eb7a7cc0bb0acf2f8f8` 匹配；该二进制不能在本机运行，运行测试使用同一 tag 原版源码构建 |

宿主 WSL：x86_64、glibc 2.35；设备树使用现有 Node v24.8.0。汇编通过 `cargo build --locked --release -p asm-lsp -j 4` 构建；Cargo 下载与构建目录均在 `/tmp`。构建成功，有一条未使用 import 的上游 warning。没有安装或升级系统 libc、工具链。

原始资料：[设备树发布信息](https://registry.npmjs.org/devicetree-language-server/0.14.1)、[汇编 v0.10.1](https://github.com/bergercookie/asm-lsp/tree/v0.10.1)、[Kconfig v0.3.4](https://github.com/cccheng/kconfig-lsp/tree/v0.3.4)。

## 方法

- 临时根目录：`/tmp/vscode-format-probe-20261010/`。
- 使用完整 stdio Content-Length／JSON-RPC 请求，处理服务端 configuration、workspaceFolders 和动态注册请求。
- XDG 配置／缓存／数据／状态目录指向测试目录；HOME 未重新定义。
- 首次测试记录响应内容；另做 strace 文件／进程跟踪。跟踪运行只用于识别扫描与进程，不用于正常耗时或语言服务内存估算。
- 引用文件未先打开；用返回 URI、范围和对应源码内容核查定义位置。
- 类型错误通过编辑器内存变更通知注入；磁盘样例未被服务改写。服务退出后核对所有样例文件哈希。
- 标准 shutdown 请求不带 params，收到响应后发送 exit；完成的测试服务全部正常退出，清理检查未发现残留服务进程。

## 设备树

| 功能 | 样例与实际结果 |
|------|----------------|
| 标准属性补全 | 在正在填写的属性名处返回 status、reg 等 20 个标准候选；带 bindings 时还包含 custom-mode |
| 引用标签补全 | 在新节点引用的 `&` 后返回 `uart0`；该标签来自两层 include 内的文件 |
| 说明 | status 返回标准类型与操作状态说明；节点 hover 返回路径与合并后的最终状态 |
| 文档符号 | 返回 chosen、status、引用节点、include 等层级符号 |
| 递归定义 | board.dts → soc.dtsi → nested/uart.dtsi；返回 uart0 原定义及重定义位置 |
| 标准语义校验 | 将 status 从字符串改为数字，报告应赋字符串 |
| 项目 bindings | 临时 Zephyr 格式 binding 为 custom-mode 提供说明及 safe／fast 枚举候选；数字值报告字符串类型错误 |
| overlay | 配置 board.dts 与 board.overlay 同属一个上下文，返回原定义和 overlay 修改位置 |

### 接入必须处理的边界

- 主测试使用既有 `dts` languageId，核心功能有响应；但动态 semanticTokens／formatting／rangeFormatting 注册明确限定 `devicetree`。不能仅依据后端成功就宣称现有 dts 模式具备完整语义高亮与格式化。接入设计需选择匹配的语言资源／客户端，并同步 snippet scope；尚未修改任何关联。
- 0.14.1 的初始化配置入口是 `initializationOptions.settings.devicetree`。`contexts[].dtsFile` 和 overlays 使用相对 cwd 的文件名验证成功；将 `${workspaceFolder}` 直接嵌入这些字段的首次样例被过滤，不能照抄通用变量写法。cwd、bindings 等支持的变量由服务自己解析。
- 全局标准属性能力不依赖下载整个 SDK。本次只验证了小型 Zephyr 格式 binding；没有验证 Linux／Devicetree-Org 实验性 bindings。
- 补全位置很重要：已完整写好的引用内部、已赋值的完整属性名可能返回空列表；在 `&` 触发点和正在填写的属性处有候选。测试未证明所有不完整表达式都可补全。
- 样例是小型片段，保留了缺 cpus 节点的标准诊断，以及刻意保留的部分属性名带来的 binding 诊断；没有把这些背景诊断当成产品故障，也没有隐藏它们。
- 跟踪中没有读取旁边未引用的 unrelated.dts，也没有启动 dtc／cpp 等外部程序；文件 watchers 保持启用。不能推广为任意项目均无额外扫描。

## Kconfig

| 功能 | 样例与实际结果 |
|------|----------------|
| 补全与说明 | 返回 TOP_FEATURE、LEAF_FEATURE、DEEP_FEATURE 等候选；hover 包含叶子符号的 help 说明 |
| 文档符号 | 当前 Kconfig 返回 TOP_FEATURE、EXTERNAL_USER |
| 直接／递归定义 | Kconfig → sub/Config.in → deep/options；后两者不匹配默认 Kconfig 文件名，仍通过 source 载入并可跳转 |
| source 变量 | `PART := sub/Config.in` 与 `source "$(PART)"` 返回被引用文件位置 |
| 工作区外边界 | ../outside/Config.in 不进入索引；OUTSIDE_FEATURE 无补全／定义，并提示工作区内未定义 |
| 扫描范围 | 未被 source 引用的 build/Kconfig.orphan 仍进入候选和工作区符号；.git/Kconfig.hidden 没有进入索引 |

默认设置关闭 Zephyr 扩展，本次没有 `.config` 生效状态计算。strace 复核递归文件和 orphan 的读取；没有读取工作区外样例或 .git 内样例，没有外部程序执行或文件写入。

这里的“按需启动”只表示客户端可以在打开 Kconfig 文件时启动服务；启动之后，服务仍会遍历工作区查找匹配文件。文件名匹配设置不能被描述为已支持目录级排除。

## 汇编

同一测试服务通过原生 `.asm-lsp.toml` 的 default_config／project 条目，为五个子目录选择对应架构与方言。全局及各 project 的 opts 显式设置 `diagnostics=false`、`default_diagnostics=false`；日志已核对实际生效。

| 样例 | 补全与说明 | 符号／定义 |
|------|------------|----------|
| GAS x86 | 2123 个候选，含 mov；指令说明有效 | start、helper；同文件 call helper 正确跳转 |
| GAS x86-64 | 2387 个候选，含 mov；指令说明有效 | start、helper；同文件 call helper 正确跳转 |
| GAS RISC-V | 369 个候选，含 addi；指令说明有效 | start、helper；同文件 jal helper 正确跳转 |
| GAS ARM64 | 1301 个候选，含 adrp；指令说明有效 | start、helper；同文件 bl helper 正确跳转 |
| MASM x86-64 | 2397 个候选；mov、PROC 说明有效 | 冒号标签可导航；main PROC、helper PROC 未作为符号，call helper 无定义 |

### 未解决的问题

1. **官方二进制兼容性**：包要求 GLIBC_2.39，本机只有 2.35；仅下载官方包不能完成部署。本次用原版源码构建解决测试执行，不等于已选定日常安装策略。
2. **跨 include 导航**：GAS 文件 `.include "inc.s"` 内的 external_label 无定义结果；v0.10.1 定义处理实现只搜索当前文档标签，不能承诺项目级标签解析。
3. **语言模式不选方言**：同一路径从 gas languageId 关闭后重新以 masm 打开，PROC hover 仍无资料；原生项目配置为 masm 的文件则能返回 PROC 说明。后端由路径配置选择，不能将手动编辑器模式切换当成方言自动切换。
4. **诊断协议**：服务声明 diagnosticProvider；diagnostics=false 时，textDocument/diagnostic 请求没有响应，测试等满 20 秒后超时。后续 shutdown 仍有响应并正常退出。原版 handle.rs 忽略诊断请求 id，关闭分支也不发送结果；不使用本地补丁绕过。
5. **初始化探测**：关闭诊断后仍有 4 次 cpp／clang include 搜索探测（各 C、C++ 一次），cpp 又产生 cc1、cc1plus 两个进程。总计 6 个短暂子进程；输入输出为 /dev/null，没有编译用户工程。没有找到本版本的配置开关关闭这些探测。

因此，核心 GNU 导航探针成功不代表所选客户端能无问题地全面接入。诊断协议、方言选择、MASM 与跨文件能力需要在设计中明确取舍。

## 开销数据

下表为顺序执行、无 strace 的单次小样例实测。计时从启动服务进程开始；首次符号响应包含该请求前的必要初始化／上下文建立。RSS 是完成核心请求后的服务进程驻留内存快照，不是净增系统内存或 VS Code 扩展宿主占用。

| 服务／样例 | initialize 返回 | 首次文档符号响应 | RSS | 短暂外部进程 |
|------------|-----------------|------------------|-----|--------------|
| Kconfig | 2.2 ms | 2.9 ms | 4.75 MiB | 0 |
| 汇编，原版本机 release 构建，四架构＋MASM 资料 | 6.8 ms | 271.0 ms | 50.05 MiB | 6，include 探测 |
| 设备树，通用能力 | 83.3 ms | 114.5 ms | 85.34 MiB | 0 |
| 设备树，小型 bindings＋overlay | 114.3 ms | 118.8 ms | 87.34 MiB | 0 |

这些数字不包括下载、编译、VS Code 窗口／客户端启动，也不代表 DragonOS、大型 Linux／Zephyr 工程或日常窗口的性能。首次 initialize 返回不能被单独用作“初始化完成”指标；汇编的资料加载与探测明显发生在返回之后。

## 证据与收尾

原始证据全部在 `/tmp/vscode-format-probe-20261010/`，只保留测试文件和日志，不常驻服务：

- downloads.json：官方来源与完整性；asm-build.log：原版构建记录。
- lsp_probe.py：后端探针；label_probe.py：`&` 触发补全探针。
- kconfig、asm、dts-dynamic、dts-binding-dynamic 对应的 `*-results.json`、`.protocol.json`、`.stderr`。
- 对应 `*-traced` 结果与 `.trace`：扫描／外部进程证据；其中 RSS 测到的是 strace 父进程，不用于上表。
- first-*、second-*、pre-completion-*：首次和后续排查原始输出保留，包括宿主兼容错误、诊断请求超时。
- verify_results.py、verification.json：115 项证据一致性检查通过；其中包含对“不支持”“未响应”等边界的核对，不能表述为 115 项产品功能通过。

排查时修正了测试客户端的 semanticTokens 必填 capability、workspaceFolders 回复、上下文等待时机和样例路径写法。这些是探针修正；没有修改任何候选服务源码。所有完成的核心测试与跟踪测试都正常退出，文件哈希未变，未发现残留语言服务进程。

2026-10-17 范围决策：用户选择暂缓新增汇编语义服务，保留现有高亮和 snippets；汇编缺口留待后续，不作为本轮实施的完成条件。

后续状态：2026-10-17 用户已确认[书面规格](../../.scratch/vscode-system-formats/spec.md)；[实施计划](../../.scratch/vscode-system-formats/history/2026-10-17-vscode-system-formats.md)已形成，待审阅并选择执行方式；尚未实施。
