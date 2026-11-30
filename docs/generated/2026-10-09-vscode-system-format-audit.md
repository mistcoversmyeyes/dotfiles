# VS Code 系统开发常用格式：现有能力核查

日期：2026-10-09。主题：DEV-01。分支：`feat/vscode-system-editing`，基于 `integrate/systemetic-dev-tools-optimize`。

## 目的与证据边界

承接之前已完成一部分的配置工作，核查现有扩展和 snippets 的能力缺口。本次没有安装、禁用或修改扩展，也没有修改 VS Code 设置。

- 使用当前本地与 WSL 安装记录、扩展 manifest、随安装包提供的 README 和实现代码。
- snippets 已检查文件、scope、prefix 和条目数；没有重新进行编辑器展开测试。
- 除 Nix 的隔离 LSP 测试外，下表为扩展实现核查，不是 Default/WSL 窗口中的端到端验收。
- 单个扩展未提供某功能，不等于其他扩展或编辑器的文字候选也不可用；文字候选不作为语义补全验收证据。
- CMake 的构建项目 Outline 与编辑器 `@` 文档符号是不同功能。

## 能力矩阵

| 格式 | 当前主要扩展 | 补全与说明 | 文档符号／定义跳转 | 已有个人 snippets | 结论 |
|------|--------------|------------|-------------------|-------------------|------|
| Kconfig | `luveti.kconfig` 1.0.3，本地 | 声明式语法扩展，无运行入口 | 该扩展不提供符号或定义服务 | 6 | 高亮和模板已有，语义服务缺口待选型 |
| 链接脚本 | `zixuanwang.linkerscript` 1.0.4，WSL | 声明式语法扩展，无运行入口 | 该扩展不提供符号或定义服务 | 6 | 高亮和模板已有，阅读导航需求待确认 |
| 设备树 | `andy9a9.vscode-devicetree` 0.3.1，WSL | 未注册 completion／hover 提供器 | 通过 DocumentLink 支持 include 文件链接；未注册文档符号或节点定义提供器 | 5 | include 导航与节点语义服务应分别验收 |
| GAS／RISC-V 汇编 | `basdp.language-gas-x86` 0.0.2、`zhwu95.riscv` 0.0.8，本地 | 两者均为声明式资源；RISC-V 包还提供内置 snippets | 两者均不提供符号或定义服务 | 各语言可用 3；共 4 个独立个人条目 | 保留现有架构识别，优先确认标签／函数导航需求 |
| CMake | `ms-vscode.cmake-tools` 1.24.42，本地及 WSL | 注册 completion／hover；实现基于内置命令、变量、模块、policy 文档数据 | 安装实现未找到 definition／documentSymbol 提供器 | 2 | 内置文档能力已有，自定义函数与变量语义能力不能由此推断 |
| Nix | `jnoortheen.nix-ide` 0.5.13，WSL，连接 nil | nil 隔离测试返回有效补全和类型说明 | nil 隔离测试返回有效定义位置和文档符号 | 2，另有扩展内置 snippets | 语言服务基础已具备；真实窗口与项目语义后续按需要验证 |

个人系统开发 snippet 文件有 25 个独立条目；两个汇编公共条目同时声明 `gas,riscv`，因此按语言累计是 27。

## Nix 隔离测试结果

当前远程设置启用了 `nix.enableLanguageServer`，服务路径为 `/home/yuming/.local/share/vscode-language-servers/nil/bin/nil`；可执行文件存在，版本输出为 `nil 2026-07-23`。

使用临时目录中的纯 Nix 表达式，通过 stdio JSON-RPC 初始化 nil；没有使用用户项目、flake 求值或编辑器窗口：

```nix
{ pkgs ? null }:
let
  value = 42;
  alias = value;
in
  alias
```

| 请求 | 实际响应 |
|------|----------|
| completion | 3 个条目，包括 `value` |
| hover | `Let binding value` 与 `int` 类型 |
| definition | 从使用处跳到第 3 行 `value` 声明 |
| documentSymbol | `value`、`alias` 两个符号 |

四项请求均成功，进程已结束，临时目录已删除。该结果证明当前 nil 后端具备基础能力，不证明 VS Code 的启用状态、客户端连接或复杂项目解析已验收。

## 开销与外部依赖

- Kconfig、链接脚本和这两种汇编扩展无 main/browser 运行入口；有语法资源处理开销，但没有这些扩展自身的语言服务进程或主动索引。
- 设备树 include 解析会优先检查相对路径和配置搜索路径，必要时调用 `workspace.findFiles`，最多返回 10 个候选。编辑事件的诊断回调会等待 500ms；代码未通过清除旧定时器合并连续事件，不能把它称为已验证的 debounce。没有进行耗时测量或改变该实现。
- 设备树默认 DTC 路径是 `${workspaceFolder}/scripts/dtc/dtc`；当前 shell PATH 有 `cpp`，没有 `dtc`。工作区自己的 DTC 是否存在尚未核查，编译校验不能先标为可用。
- CMake 现有 `configureOnOpen=false`、`configureOnEdit=false` 保留。当前语言文档数据首次使用时加载，并缓存加载结果。未测量本次窗口开销。
- nil 的服务测试不涉及 flakes；不据此推断大型 Nix 项目的求值或索引成本。
- 本地同时安装 `bbenoist.nix` 1.0.1（声明式高亮资源）。这是语言资源重叠，不是已证明有两个 Nix 语言服务进程；没有移除任何扩展。

## 后续确认与探针

- Nix：用户选择暂未实际使用，先具备基础阅读和编辑支持；不扩展到 NixOS、Home Manager 或开发环境设计。现有客户端配置还包含关闭 flake 自动归档／输入求值的选项、手动格式化命令；4 个内置及 2 个个人 snippets 已核对。
- CMake：用户选择基础阅读，并要求补齐导航。neocmakelsp 隔离探针已验证符号、6 类定义跳转、补全和悬停；[详细结果与附加开销](2026-10-09-cmake-navigation-probe.md)。候选尚未接入日常编辑器。

## 2026-10-10 已确认范围

| 格式 | 用户确认的目标与边界 |
|------|--------------------|
| Nix | 暂无实际工程；准备基础阅读、编辑支持，保留现有 nil，不扩展到 NixOS／Home Manager 配置 |
| CMake | 基础阅读；补齐符号与定义跳转，明确复用 Simple LSP Client；不增加专用构建／调试界面 |
| 设备树 | 完整编辑支持：补全、说明、符号、跳转及语义校验；全局准备标准能力，硬件 bindings 随项目配置；2026-10-17 用户选择复用 Simple LSP Client，仅绑定既有 dts 模式；高亮、格式化及 snippets 沿用现有配置 |
| 汇编 | 原目标为 GNU／GAS + MASM，GNU 覆盖 x86／x86-64、RISC-V、ARM64／AArch64；2026-10-17 用户确认本轮暂缓新增语义服务，保留已有高亮、snippets 与关联；不纳入 NASM |
| 链接脚本 | GNU ld／LLVM lld 的 .ld、.lds；本轮保留既有高亮与模板，高级符号／F12／跨 INCLUDE 导航留待后续；不纳入 Windows .def 文件 |
| Kconfig | 完整编辑支持及递归 source 解析；不扩展到根据 .config 计算生效状态、配置冲突 |

通用约束：保留 *.asm → gas、*.txt → wat 和既有补全展开习惯；所有扩展保持启用，不维护本地侵入式插件补丁。日常 VS Code 配置仍未修改。

## 2026-10-10 候选可行性核查

以下记录最初的 manifest、说明及源码核查。随后已完成设备树、汇编、Kconfig 后端的隔离测试；[实际结果、开销与未解决边界](2026-10-10-vscode-format-lsp-probe.md)。静态能力声明不替代该测试结果。

- 汇编：[asm-lsp v0.10.1](https://github.com/bergercookie/asm-lsp/tree/v0.10.1) 明确列出 GAS、MASM 与所选指令集；源码注册 definition、documentSymbol 等能力。架构与汇编器选项读取 .asm-lsp.toml，项目／文件配置可以覆盖全局默认。因此仅切换 VS Code 语言模式，不能被当作已证明服务也切换了架构或方言；接入设计与隔离测试必须覆盖此处。默认诊断会调用 gcc／clang，阅读用途应明确关闭未选定工具链的自动编译诊断。
- Kconfig：[kconfig-lsp v0.3.4](https://github.com/cccheng/kconfig-lsp/tree/v0.3.4) 提供补全、说明、定义及文档符号。sources.rs 会递归读 source 文件并去重，支持路径变量与环境变量展开；源码明确将索引限制在 workspace 内，向 workspace 外引用的文件不进入该递归索引。初始化还会遍历工作区发现匹配 Kconfig 文件，不能描述为仅扫描当前文件的 source 树。是否满足真实工程与开销要求留待验证。
- 设备树：[devicetree-language-server](https://github.com/kylebonnici/dts-lsp) 是候选；标准属性规则内置，项目专有属性说明与检查依赖 bindings。Zephyr bindings 已有接口，Devicetree-Org／Linux bindings 在项目文档中标为实验性。当前 npm 公开版本为 0.14.1，仓库 main 为 0.14.2；后续测试需固定实际发布版本，不能将 main 源码核查当作发布包验收。专用客户端声明 devicetree、yaml、c、cpp 文档入口，通用客户端方案将单独核查仅绑定既有 dts 模式的可行性。
- 链接脚本：当前 zixuanwang.linkerscript 仅声明语法资源；公开 [amapleaf.linker-script](https://marketplace.visualstudio.com/items?itemName=amapleaf.linker-script) 文档只列出基础关键字补全。[Linker Script Studio](https://github.com/y0dev/ld-viewer-extension) 提供自定义图形编辑器，manifest 默认接管 .ld／.lds；它的界面能力不作为原生 @ 符号／F12 的验收证据。目前尚未找到本轮可直接验收这两项能力的候选。用户已选择本轮保留现有能力，将原生 @ 符号搜索、F12 与跨 INCLUDE 解析／导航记为后续缺口；不为此引入图形编辑器或自行维护语义插件。基础关键字补全仅为公开候选能力，尚未安装或验收。

## 2026-10-17 已确认接入路线

- Nix：保留现有 Nix IDE + nil。
- CMake：复用 Simple LSP Client 接入 neocmakelsp，保留 CMake Tools 的构建能力。
- Kconfig：采用已提出的 Simple LSP Client + kconfig-lsp 路线。
- 设备树：用户选择方案 1，复用 Simple LSP Client，仅匹配既有 dts languageId；接入已验证的补全、说明、文档符号、定义与语义校验，沿用现有高亮、格式化及 snippets。服务端动态注册的 devicetree 专属语义着色／格式化不作为本轮新增能力。不安装设备树专用客户端。
- 汇编与链接脚本的高级语义缺口留待后续。

2026-10-17：用户已批准对话设计及[书面规格](../../.scratch/vscode-system-formats/spec.md)；[实施计划](../../.scratch/vscode-system-formats/history/2026-10-17-vscode-system-formats.md)待审阅并选择执行方式，实际配置尚未修改。

## 下一步需求收敛

六类格式的需求范围已确认。设备树、汇编、Kconfig 的候选后端已完成隔离验证。设备树与 Kconfig 的核心能力可进入接入设计；汇编的 MASM PROC、跨 include 导航、官方二进制兼容性和诊断协议仍有缺口；2026-10-17 用户选择本轮暂缓新增汇编语义服务，这些缺口留待后续，不维护本地补丁。链接脚本高级导航暂缓，不作为本轮完成条件。保留 `*.asm → gas`、`*.txt → wat` 和现有补全展开习惯。Shell 与启动优化保持已解决状态，不作为本轮重新实施的任务。

## 可复核来源

- Default 设置与个人 snippets：`/mnt/c/Users/26677/AppData/Roaming/Code/User/`。
- Remote 设置：`/home/yuming/.vscode-server/data/Machine/settings.json`。
- 本地扩展：`/mnt/c/Users/26677/.vscode/extensions/{luveti.kconfig-1.0.3,basdp.language-gas-x86-0.0.2,zhwu95.riscv-0.0.8,bbenoist.nix-1.0.1}/package.json`。
- WSL 扩展：`/home/yuming/.vscode-server/extensions/{zixuanwang.linkerscript-1.0.4,andy9a9.vscode-devicetree-0.3.1,jnoortheen.nix-ide-0.5.13,ms-vscode.cmake-tools-1.24.42}/`。
- CMake provider 注册：安装包 `dist/main.js` 的 `registerHoverProvider(this.CMAKE_SELECTOR, ...)` 与 `registerCompletionItemProvider(this.CMAKE_SELECTOR, ...)`。
- 设备树 provider 注册：安装包 `dist/extension.js` 的 `registerDocumentLinkProvider` 与 `registerDocumentFormattingEditProvider`。
- 旧 Makefile 后端验证：`/tmp/makefile-editor-check/results.json`；此文件是过去的隔离结果，本次未重跑。
