# VS Code 系统开发格式语言服务接入设计

Spec status: Current

Source: `docs/specs/2026-10-17-vscode-system-formats-design.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> Status: Implemented / user-accepted 2026-10-19 — Nix/CMake/Kconfig 已完成；DeviceTree 独立客户端已部署并获用户确认验收成功。
>
> Topic: DEV-01；分支：`feat/vscode-system-editing`，目标上级：`integrate/systemetic-dev-tools-optimize`。
>
> 本文是设计规格；实际部署与验收状态见生成报告，不以本规格代替运行证据。

## 2026-10-19 DeviceTree 独立客户端修订（当前执行依据）

用户接受已测量的 C/C++/YAML 连带激活开销，并直接授权实施 `KyleMicallefBonnici.dts-lsp 0.14.2` 官方发布包。它通过原生 configuration 同步在 initialize 后传递设置，避开 Simple LSP Client 路线的初始化时序故障；不维护客户端补丁。

新增显式 `configure-devicetree`：确认 WSL 已安装固定客户端且不存在旧 Simple LSP DeviceTree 条目后，定点管理七个文件模式的 `devicetree` 关联、七个语言编辑设置和关闭格式问题诊断的开关，共十五个路径；使用已有事务备份与回滚。它不安装软件、不执行项目构建。原 `install`/`configure` 仍只负责 CMake/Kconfig，旧 manifest 防护保持有效。

语言标识由 `dts` 迁为 `devicetree`，保留原扩展启用状态、旧 `[dts]` 设置；设备树改用新客户端的格式化器，不自动保存格式化，保留现有四空格缩进显示。个人五个 DTS snippets 仅将 scope 扩为 `dts,devicetree`，内容、前缀、Enter/Tab 设置不变，单独记录备份。`*.asm`、`*.txt`、CMake 精确关联、Nix/Shuck 均保留。

全局不登记硬件、bindings 路径或项目根。递归 include 可建立临时上下文；overlay 和 bindings 组合在项目 `.vscode/settings.json` 显式登记，示例改用专用客户端配置格式。C/C++/YAML 打开可能启动同窗口的一个服务，接受此前每窗口约 75–81 MiB 后端 RSS 的测量代价；README 窗口仍应不激活。实际功能必须在内置默认 Profile 的 WSL 窗口验证，不能用临时协议探针代替 UI。

以下三类收敛和原四类设计保留为历史。上述修订覆盖历史中的“仅 dts 触发”“设备树暂缓”“继续旧格式化器”三项约束，其他保护与验收边界沿用。

## 2026-10-18 范围修订（当前执行依据）

用户已选择先完成 Nix、CMake、Kconfig，并确认新增 `CMakeLists.txt → cmake` 精确例外，保留 `*.txt → wat` 和 `*.asm → gas`。设备树单独暂缓：保留原设置，不修改其 server/诊断开关，不删除已下载文件；默认安装清单与配置只包含 CMake/Kconfig 两个后端。以下原四类设计保留为历史依据，设备树接入部分不再属于当前交付。

当前 configure 拥有七个路径：原四个 CMake 布尔开关、两个 server 子条目，以及 `["files.associations","CMakeLists.txt"]`。所有其他设置保留，Nix 只验收。旧设备树 journal 继续允许 rollback；含设备树的旧 manifest 不可用于新 configure。安装、JSONC 事务、备份、条件触发与 WSL 边界沿用原设计。

逐类在真实内置默认 Profile/WSL 中验证补全、hover、文档符号、F12、snippets 与必要构建入口；完成当前三类才能称本轮接入完成，设备树明确标为暂缓。按需触发、真实工程覆盖和测试窗口清理继续作为验收项。

验收发现的版本前提：neocmakelsp 0.11.2 对含变量的 include（含 `${CMAKE_CURRENT_LIST_DIR}`）依赖项目 CMake 缓存；需手动 CMake Tools: Configure 后使用跨此类 include 的导航。本工具不自动 Configure。当前三类的实际结果见[三类格式验收报告](../../docs/generated/vscode-three-formats-acceptance.md)。

## 原四类设计：目标与成功标准

在现有 VS Code Default Profile／WSL 工作方式中，为 Nix、CMake、设备树与 Kconfig 提供稳定的补全、说明、文档符号、定义导航及已有 snippets，同时减少与当前编辑内容无关的服务启动和重复处理。配置适用于不同项目，不将 DragonOS 路径、硬件 bindings 或工具链写成全局默认。

成功意味着：四类格式在真实编辑器客户端中按下表验收；无对应语言文档的窗口不启动本轮三个新增后端；用户原有扩展启用状态、文件关联、补全展开习惯及无关设置得到保留。后端 stdio 探针成功不能代替编辑器验收。

## 已批准范围

| 格式 | 接入路线 | 本轮验收内容 |
|------|----------|--------------|
| Nix | 保留现有 Nix IDE + nil | 纯表达式的补全、hover、`@`、F12 与现有 snippets；不引入 flake 自动归档／输入求值 |
| CMake | Simple LSP Client + neocmakelsp | 内置说明、补全、文档符号、本地函数／宏／变量及递归 include 定义；保留 CMake Tools 构建能力 |
| 设备树 | Simple LSP Client + devicetree-language-server，绑定既有 `dts` | 标准属性／引用补全、说明、符号、递归 include 定义及语义校验；项目 bindings 与 overlay 按项目补充 |
| Kconfig | Simple LSP Client + kconfig-lsp | 补全、help 说明、符号、定义及递归 source 文件解析／导航 |

- 汇编：保留现有高亮、snippets 和关联；新增语义服务暂缓。MASM PROC、跨 include 导航及 asm-lsp 的部署／协议缺口留待后续。
- 链接脚本：保留现有高亮与 snippets；原生符号、F12、跨 INCLUDE 导航留待后续。
- Makefile、Bash／Zsh／POSIX sh 和 VS Code 启动专项优化已经收尾，不重新展开。
- 不扩展到 NixOS／Home Manager、CMake 构建调试界面、Kconfig `.config` 生效状态计算，或全局硬件 SDK 安装。
- 不通过禁用现有扩展实现本轮目标，保留原启用状态；不维护本地扩展补丁、分叉客户端或常驻管理进程。
- 保留手动关联 `*.asm → gas`、`*.txt → wat`，以及现有 Enter／Tab 接受候选习惯。设备树继续使用 `dts` scope。
- 验证与部署目标为 WSL。仓库的 Linux Server／WSL 边界保持不变，禁止 Windows／Git Bash chezmoi apply。

## 方案选择与组件职责

选择复用已安装的 Simple LSP Client，而不是为每个后端增加专用客户端。它负责按语言启动 stdio 服务、交换请求、展示结果及生命周期管理；语言服务负责解析和索引；现有语法扩展与个人 snippets 保留编辑器基础体验。

Nix 使用现有专用客户端，因为已经有 nil 配置与后端证据，不为了统一外形迁移已工作的路径。CMake Tools 继续承担构建功能。设备树专用客户端虽提供上下文界面和配套语言模式，其核查版本还声明 C／C++／YAML 入口；本轮采用已经验证的核心 LSP 路线，避免扩大触发范围。

数据流：打开或恢复匹配语言的文件 → 客户端启动对应服务 → 服务解析当前工作区／上下文 → 补全、hover、文档符号、F12 或诊断结果返回编辑器。

### 触发与生命周期

| 后端 | 客户端匹配语言 | 激活后的工作 |
|------|----------------|--------------|
| neocmakelsp | `cmake` | 加载 CMake 内置信息和项目导航数据 |
| devicetree-language-server | `dts` | 建立打开文件的上下文，解析其 include；配置后合并 bindings／overlay |
| kconfig-lsp | `kconfig` | 发现工作区内匹配的 Kconfig 文件，再递归加载 source 引用 |

- Simple LSP Client 自身可以在语言事件上激活；客户端加载与三个后端进程启动是不同事件。
- 恢复上次打开的文档也是触发条件。负载验收必须区分空白／无关语言窗口与恢复相关标签页的窗口。
- 服务启动后保持运行；关闭最后一个相关文件不承诺立即退出。窗口关闭／客户端重启应结束相应进程。
- 使用当前客户端原生生命周期，不增加窗口间共享单例。不同项目窗口分别运行服务。
- 核查的 Simple LSP Client 0.1.22 以第一个 workspace folder 设置 cwd／workspaceFolder。验收以每窗口一个项目根目录为基线；多根工作区逐根独立上下文不属于该客户端的已验证能力，不通过补丁补齐。

## 配置分层与来源

| 层级 | 职责与目标 |
|------|------------|
| chezmoi source | 保存本轮安装声明、版本与校验值、通用设置片段、项目配置示例，以及显式安装／合并设置入口 |
| WSL Remote | 将后端路径、语言筛选和通用初始化选项合并到 `~/.vscode-server/data/Machine/settings.json` |
| 项目 | 在 `.vscode/settings.json` 覆盖所需设备树 server 配置，补充项目 include 路径、bindings 与 overlay 上下文 |
| 现有个人配置 | 保留本地 User 设置、Profile、个人 snippets 及无关 Remote 设置；本轮不接管整份 settings.json |

新增声明和设置片段放在 `dot_config/vscode-system-editing/`；显式入口归入现有 `dot_local/bin/` 布局。实施时同步 Architecture Map 与维护说明。本文只批准职责边界，入口参数和具体任务拆分由后续实施计划定义。

### 设置合并契约

- 以 JSONC 解析并定点修改本轮拥有的键，不整体序列化替换用户配置；保留未触及内容、注释和格式。解析错误时原文件保持不变并返回明确错误。
- `simpleLspClient.servers` 只更新命名条目 `neocmakelsp`、`devicetree`、`kconfig`；保留已有 Shuck 等其他 server 条目。重复执行应产生相同结果。
- 管理的其他键限定为本节列出的 CMake／设备树设置。Nix 本轮保留已存在的 nil、格式化及求值设置，并做验收；不把当前用户的 Nix store 绝对路径复制成跨机器默认。
- 设置入口只在 WSL 中操作默认 Code 的 Remote Machine 文件；先确认目标环境与文件位置。原文件不存在时，明确记录将创建的目标，不能把错误路径当成已有配置。它不扫描并修改 Windows User／其他 Profile／任意项目配置。
- Remote Machine 设置会被同一 WSL 环境的其他 Profile 读取。验收入口是 Default，不把文件位置宣称为“仅 Default 生效”；其他 Profile 仍遵守按语言触发。
- 项目设置优先于通用默认；项目配置示例提供满足客户端 schema 的完整 server 条目，包括 cmd、filetypes 和 initializationOptions，不依赖不完整条目通过 schema 校验。
- 设备树项目示例沿用客户端命令占位符规则；初始化选项内的路径按设备树服务自身支持的规则书写。已验证 `contexts[].dtsFile` 和 overlays 使用相对 cwd 的文件名，不将 `${workspaceFolder}` 任意嵌入这些字段。
- 设置入口不自动写入真实项目或修改项目级 Git 忽略规则。项目特有配置由维护者采用示例后纳入相应项目或本地设置。

## 各格式设置与重复工作控制

### Nix

沿用 Nix IDE + nil，保持关闭 flake 自动归档／输入求值，以及现有手动格式化策略。基础验收使用纯表达式，不为本轮创建 NixOS、Home Manager 或 flake 环境。发现原有路径失效时报告具体依赖问题，不静默迁移整套 Nix 安装。

### CMake

- neocmakelsp 通过 Simple LSP Client 限定 `filetypes: ["cmake"]`。
- 初始化参数固定使用已验证组合：`scan_cmake_in_package=false`、`semantic_token=false`、`use_snippets=false`、`format.enable=false`、`lint.enable=false`。客户端该条目的 `formatting=false`。
- `cmake.enableLanguageServices=false`，避免 CMake Tools 和新服务提供重复补全／hover。扩展保持启用，构建命令保留。
- 保留 `cmake.configureOnOpen=false`、`cmake.configureOnEdit=false`、`cmake.enableAutomaticKitScan=false`。
- 条件触发不能消除服务自身的初始化：已验证会调用 cmake --system-information 并探测编译器，可能向已有 build/ 写 File API query、关闭时写 `.cache/neocmakelsp/`。不将这些行为描述为“零工程写入”或“只读打开没有附加工作”。
- 验收使用配置执行哨兵，区分工具自身探测和执行用户项目的 configure／build。

### 设备树

- 服务仅匹配 `filetypes: ["dts"]`，不绑定 C／C++／YAML，不安装设备树专用客户端。
- 标准能力使用 `initializationOptions.settings.devicetree` 配置；全局不预置项目 bindings、include 或 overlay。
- 新后端条目的 `formatting=false`；已有格式化、高亮与 `dts` snippets 保留。
- `devicetree.diagnostics.enableSyntaxValidation=false`、`devicetree.diagnostics.enableWarnings=false`，关闭 Andy 设备树扩展的自动语法及警告检查，由新服务负责语义诊断；该扩展保留格式化、include 文档链接和显式校验命令。
- 新后端设置 `defaultShowFormattingErrorAsDiagnostics=false`，避免把原有格式偏好转化为持续诊断。文件 watchers 保持原生默认，不通过关闭必要更新来制造低开销结果。
- 新后端动态注册的语义着色／格式化限定 `devicetree` languageId，与现有 `dts` 不同；这两项不计为本轮新增能力。核心补全、hover、符号、定义与诊断已经以 dts 后端请求验证。
- 标准属性能力全局可用。项目专有属性的说明、枚举和校验依赖 bindings；本轮可用小型 Zephyr 格式样例验收，不宣称已全面支持 Linux／Devicetree-Org 实验性 bindings。

### Kconfig

- 服务仅匹配 `filetypes: ["kconfig"]`；默认关闭 Zephyr 扩展，保持标准文件名模式。
- 补全、help、文档符号及递归 source 在 workspace 内验收。越出工作区的引用不索引，保留后端原生诊断和导航边界。
- 启动后会遍历工作区发现匹配文件，包括未被 source 引用的 build/Kconfig.*；不能将文件名过滤说成目录排除，或把启动过程描述为仅解析当前文件。
- 不计算 `.config` 生效结果或增加配置选择 UI。

## 后端分发与更新

使用已经测试的固定版本作为首轮基线：neocmakelsp 0.11.2、devicetree-language-server 0.14.1、kconfig-lsp 0.3.4。nil 沿用本机安装。客户端与现有扩展版本作为验收环境记录，不禁用用户原有扩展自动更新。

- 后端运行文件放在 `~/.local/share/vscode-language-servers/` 的各服务／版本目录；不提交二进制、下载缓存、项目索引或运行日志。
- CMake／Kconfig 使用已验证兼容宿主的官方 Linux 包；设备树使用带完整性信息的 npm 发布包及通过预检的 Node 运行时。
- 安装声明记录来源和内容摘要，先下载并校验，再替换相应版本的安装目录。版本／宿主架构不受支持、校验失败或依赖缺失时失败，不覆盖可用旧版本。
- 安装及更新由用户显式执行，与 chezmoi 文件部署及编辑器打开文件分开。窗口启动路径不下载、安装、编译或查询最新版本。
- 实际运行命令与运行时路径在本机安装阶段确定；不把当前 nvm 的临时版本路径当作跨机器承诺。Node 路径变化后需重新配置并验收。
- 更新必须明确变更版本与校验信息，再复核本轮关键能力／开销，不自动用 latest 替换已测试基线。

## 备份、失败与回滚

在修改 Remote Machine 文件之前，将原文件和本轮管理键的原值／原先不存在状态保存在 `~/.local/state/vscode-system-editing/backups/<时间戳>/`。本地备份目录权限 0700、文件 0600，不纳入 chezmoi 或 Git；原文件不存在时也记录此事实。

- 合并前验证目标和可写性；落盘前检查读取后的文件未被并发修改。冲突时停止，不覆盖用户新写入的设置。
- 服务缺失、Node 不兼容、设置格式错误、启动失败分别报告具体边界；使用 Simple LSP Client 原生输出／状态入口诊断，不启动常驻恢复器。
- 回滚恢复本轮管理键的原值，原先不存在的键删除；保留之后修改的无关设置。若用户已再次改写同一受管键，应报告冲突并保留现场，不用旧快照整体覆盖文件。
- 默认回滚只恢复设置并重启客户端；后端文件可保留。清理说明只涉及本轮明确安装且不再被引用的版本目录；Nix、Shuck 和其他扩展依赖保持不动。
- 用户已有文件关联、补全按键、snippets 与扩展启用状态作为回归项核对，不将整个个人配置包纳入自动回滚。

## 验收与证据

### 行为验收

| 场景 | 通过条件 |
|------|----------|
| Nix | 纯表达式返回预期变量补全、类型说明、文档符号和定义位置；已有 snippets 能展开 |
| CMake | 内置说明和用户函数／宏／变量补全可用；`@` 和六类定义场景可用；配置执行哨兵不产生，源文件未改写；原有构建入口可用 |
| 设备树通用 | `&` 触发候选包含递归 include 标签；标准属性补全／说明、节点状态、`@`、F12、类型诊断有效；格式化／snippets 沿用原有能力 |
| 设备树项目 | 小型 binding 提供专有说明与枚举候选；错误类型有诊断；overlay 导航回原定义及修改位置 |
| Kconfig | 本地及两层 source 的符号补全／说明／F12 有效；source 变量路径导航有效；工作区外引用按已知限制处理 |
| 回归 | 现有 Shuck server 条目、Nix 路径、手动文件关联、补全接受键和其他设置保持原行为；无重复 CMake 补全／hover 及旧设备树自动诊断 |
| 配置合并 | 重复执行无差异；JSONC 注释、无关设置键和其他 server 条目保留；语法错误不写入；原值／缺失键回滚正确 |

### 触发与开销验收

- 在现有 VS Code／WSL 已运行的条件下，用 Default 打开无相关文档的窗口，确认该窗口没有新增三个后端进程。按客户端日志／窗口和 cwd 归属区分其他窗口已运行的服务，并区分通用客户端自身激活与后端进程存在。
- 分别打开各类文件，确认只启动匹配后端；恢复相关标签页时允许对应服务在窗口启动过程中运行。
- 记录从服务进程启动到功能可用的耗时、服务 RSS、临时外部进程及项目文件副作用。原始值来自相同样例和运行条件，不把 strace 耗时当正常耗时，不以 initialize 响应代替服务就绪。
- 真实负载覆盖 WSL 下 `~/project_ongoing`、`~/self_study` 中适合对应格式的现有项目；不要求每个项目包含全部四类格式，也不为了减少索引量裁剪指定测试工程。设备树专有能力没有真实项目时，用公开规则的小型 fixture 验收并标明边界。
- 测试窗口／客户端退出后检查属于该窗口的后端进程结束；保留必要证据，及时关闭测试窗口。用户日常窗口、项目、缓存和构建产物不作为测试清理目标。
- 已有后端探针只证明固定版本下的小样例能力；本轮以编辑器端到端结果作为接入完成依据，不承诺所有项目的启动开销为常数。

交付提供表格：新增后端／配置项、实际设置差异、验证结果、已知限制、备份位置与回滚方法。

## 已有证据与后续阶段

- [现有能力核查与用户选择](../../docs/generated/2026-10-09-vscode-system-format-audit.md)。
- [CMake 导航探针及初始化副作用](../../docs/generated/2026-10-09-cmake-navigation-probe.md)。
- [设备树、汇编、Kconfig 后端探针](../../docs/generated/2026-10-10-vscode-format-lsp-probe.md)。

四类接入已实施并获用户确认验收；[实施计划](history/2026-10-17-vscode-system-formats.md)已归档。实际结果和覆盖边界见[设备树验收结果](../../docs/generated/vscode-devicetree-client-acceptance.md)与[三类验收报告](../../docs/generated/vscode-three-formats-acceptance.md)。
