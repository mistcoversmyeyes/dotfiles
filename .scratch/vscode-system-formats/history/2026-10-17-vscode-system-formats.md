# VS Code System Formats Implementation Plan

Record status: Completed / user-accepted 2026-10-19

Source: `docs/exec-plans/completed/2026-10-17-vscode-system-formats.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> **历史执行记录：** 以下步骤、技能要求、命令及验证结果记录原工作流，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../../dev-tools-optimize/migration.md)。

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在现有 Default／WSL 工作方式中完成 Nix、CMake、设备树与 Kconfig 的条件触发接入，保留个人配置并提供可验证回滚。

**Architecture:** Nix 保留 Nix IDE + nil；CMake/Kconfig 复用 Simple LSP Client；DeviceTree 按 2026-10-19 修订采用官方独立客户端。chezmoi 部署声明和小型显式 setup 入口；安装、JSONC 设置合并与回滚分开执行，打开编辑器不运行安装逻辑。

**Tech Stack:** Bash 薄入口；Node.js >=20 的 ESM／内置测试运行器；jsonc-parser 3.3.1；tar 7.5.22；npm lockfile；现有 VS Code／Remote WSL。这两项 npm 依赖只供显式 setup 使用，不进入编辑器启动路径。

**Spec:** [2026-10-17-vscode-system-formats-design.md](../spec.md)，书面规格已获用户批准。

**Status:** Completed / user-accepted 2026-10-19。Nix/CMake/Kconfig 已有真实 Default/WSL 验收记录；DeviceTree 独立客户端的补全、说明、符号、递归 F12 已实测，用户接手后明确“确认成功验收”，关闭 snippets、诊断、格式化的功能验收。见[设备树验收结果](../../../docs/generated/vscode-devicetree-client-acceptance.md)与[三类验收报告](../../../docs/generated/vscode-three-formats-acceptance.md)。原计划未勾步骤保留为历史，不追认未做的测量；版本、工程覆盖、窗口交接边界按报告保留。不合并、不推送，分支与 worktree 留存。

## 2026-10-19 DeviceTree 继续实施

用户已直接授权独立客户端。此处覆盖旧 dts-only 触发和暂缓项，三类已验收项不重做接入。

- [x] 采用官方 0.14.2 VSIX，摘要固定；新增独立 configure 入口与最小设置迁移，保留旧 Simple LSP 防护；回归测试 41/41。
- [x] 定点部署并记录设置与 snippets scope 备份；不修改扩展启用状态、不全量 apply。
- [x] 真实默认/WSL 的 DTS 补全、说明、符号、递归 include、overlay、bindings 已实测；用户确认诊断、格式化、snippet 功能验收通过。其他三类设置保持不变；未额外测量的边界如实保留。
- [x] 更新报告与维护说明、独立审查与问题修正、原子提交；不合入或推送。
- [x] 用户接手剩余 UI 并明确“确认成功验收”。窗口由用户接管，未补记未观察的退出/工程测量；见[验收结果](../../../docs/generated/vscode-devicetree-client-acceptance.md)。

## 2026-10-18 三类收敛阶段（历史）

用户先后选择先交付三类、增加精确 CMakeLists.txt 例外。原 Tasks 1–3 是已执行历史，Task 4 的当前范围为 Nix/CMake/Kconfig；设备树留作独立未完成事项。下面四项完成后更新实际验收状态，不用测试工具通过替代编辑器通过。

- [x] 默认安装/配置排除设备树；增加精确关联；兼容历史回滚；39 项回归和 source 边界检查。
- [x] 只部署本轮目标，备份并合并七个受管路径；原设备树/Nix/Shuck/其他关联/snippets 不变。
- [x] 实际默认/WSL 样例逐类验证补全、hover、符号、定义、snippets；CMake 构建入口、触发/退出及现有工程负载按证据记录。
- [x] 独立代码审查、证据报告和测试窗口清理；未验证项不得标记完成。

当前收敛验收已完成。明确边界：CMake 变量 include 需手动 Configure 缓存；标签恢复实测 Kconfig；self_study 无 Kconfig 项目；短命子进程/峰值未重测。设备树仍是独立未完成事项，故保留此计划和原四类未勾项，不标记四类全部交付。

## 原始四类实施计划（历史，以上范围修订和验收结果优先）

## Global Constraints

- 分支为 `feat/vscode-system-editing`，worktree 为 `/home/yuming/.codex/worktrees/b8ae/chezmoi`；目标上级为 `integrate/systemetic-dev-tools-optimize`。不在 config-edit 分支提交、不修改全局 backlog、不 push／merge。
- “验证与部署目标为 WSL。” “禁止 Windows／Git Bash chezmoi apply。” 日常配置部署前审查选定目标的 chezmoi diff，不从 worktree 执行全量 apply。
- “不通过禁用现有扩展实现本轮目标，保留原启用状态”；“不维护本地扩展补丁、分叉客户端或常驻管理进程”。
- 保留 `*.asm → gas`、`*.txt → wat`、Enter／Tab 习惯、Nix／Shuck 配置与现有 snippets。汇编、链接脚本、Shell、Makefile 不重新实施。
- “服务仅匹配 filetypes: [\"dts\"]”；另外两个新后端分别只匹配 cmake、kconfig。Nix 不迁移现有客户端。
- 固定 neocmakelsp 0.11.2、devicetree-language-server 0.14.1、kconfig-lsp 0.3.4；nil 沿用本机安装。首轮分发只支持已验证的 linux-x64，其他架构明确失败。
- “以 JSONC 解析并定点修改本轮拥有的键，不整体序列化替换用户配置”；仅更新三个 server 条目及规格列出的 CMake／设备树设置。
- 安装目录 `~/.local/share/vscode-language-servers/`；备份 `~/.local/state/vscode-system-editing/backups/<时间戳>/`，目录 0700、文件 0600，不纳入 Git。
- 条件启动不消除 CMake 探测／缓存写入或 Kconfig 工作区扫描。多根工作区不承诺逐根独立上下文；验收基线为单项目根目录窗口。

## Review Focus

1. JSONC 的注释、CRLF、尾逗号、重复键与异常父节点：保留未触及文本；歧义／解析错误时不写文件。归属 Task 1。
2. 用户在配置后修改无关键或受管键，以及原文件不存在：回滚保留无关变更，受管键冲突时整次停止，缺失值正确恢复。归属 Task 1。
3. 下载中断、摘要不符、异常归档、旧版本已存在：仅在完整验证后发布新版本，失败保留旧安装和设置。归属 Task 2。
4. 路径含空格、错误宿主／目标、Node 路径失效：参数不经 eval，预检失败不写设置；每个命令只做声明的动作。归属 Task 3。
5. 恢复标签页、其他窗口已有服务、workspace 覆盖：按窗口归属核对后端触发，区分全局默认与项目有效设置。归属 Task 4。

---

## 文件与接口总图

| 路径 | 职责 |
|------|------|
| `dot_config/vscode-system-editing/package.json`、`package-lock.json` | setup 的固定依赖与 Node test 命令 |
| `dot_config/vscode-system-editing/settings.mjs` | JSONC 定点更新、备份事务与受管键回滚 |
| `dot_config/vscode-system-editing/install.mjs`、`servers.json` | 校验、解包及固定后端安装；不编辑 settings |
| `dot_config/vscode-system-editing/defaults.json`、`setup.mjs` | 通用设置片段和三个显式命令的编排 |
| `dot_local/bin/executable_vscode-system-editing-setup` | 通过参数数组调用已部署 setup.mjs 的 Bash 入口 |
| `dot_config/vscode-system-editing/examples/devicetree.settings.json`、`README.md` | 完整项目覆盖示例、操作与回滚说明 |
| `tests/vscode-system-editing/{settings,install,setup}.test.mjs` | 有破坏后果的安装／设置边界测试，全部使用临时目录 |
| `tests/fixtures/vscode-system-editing/` | 四类独立工作区样例及 include／source／binding 链；仅供验收 |
| `docs/references/vscode-system-editing-validation.md` | Default／WSL 客户端验收操作与预期结果 |
| `docs/generated/vscode-system-formats-acceptance.md` | 本轮实际部署差异、验收结果、备份与回滚表格 |

新增三个命令：`vscode-system-editing-setup install`、`configure`、`rollback <备份目录>`；`--help` 不访问网络、不安装依赖、不读取私人设置。安装声明不是通用插件注册系统；不增加后台自动同步、自动下载或客户端补丁。

测试库统一放在上表 config 目录。package.json 的 `test` 为 `node --test ../../tests/vscode-system-editing/*.test.mjs`；从仓库根运行 `npm --prefix dot_config/vscode-system-editing test`。测试实现导入该目录模块，用 Node 内置 assert／test；不新增测试框架。

### Task 1: JSONC 设置事务与回滚

**Files:** Create `dot_config/vscode-system-editing/{package.json,package-lock.json,settings.mjs}`；Create `tests/vscode-system-editing/settings.test.mjs`；Modify `.gitignore`，仅增加 `/dot_config/vscode-system-editing/node_modules/`。

**Interfaces:**
- `Change = {path: string[], value: JSONValue}`；VS Code 点分键本身是单个 path 元素，例如 `["simpleLspClient.servers", "devicetree"]`。
- `JournalEntry = {path: string[], before: {exists: boolean, value?: JSONValue}, after: {exists: boolean, value?: JSONValue}}`。
- Produce `planSettings(text: string, changes: Change[]): {text: string, journal: JournalEntry[]}`；纯函数，不访问文件。
- Produce `planRollback(text: string, journal: JournalEntry[]): {text: string, journal: JournalEntry[]}`；当前值等于 after 才回滚，已等于 before 则跳过，否则抛冲突；先检查全部键再生成修改。
- Produce `applySettings(target: string, changes: Change[], stateRoot: string): Promise<{changed: boolean, backupDir: string|null}>`；`rollbackSettings(target: string, backupDir: string): Promise<{changed: boolean}>`。

- [x] **Step 1: 写纯函数和文件事务的失败测试。** 下列断言分别作为命名用例，不只检查“能 parse”：
  ```js
  const original = '{\r\n// keep\r\n"editor.fontSize":16,\r\n"simpleLspClient.servers":{"shuck":{"cmd":["shuck"],"filetypes":["shellscript"]}},\r\n}';
  const changes = [{path: ["cmake.enableLanguageServices"], value: false}];
  const first = planSettings(original, changes);
  assert.ok(first.text.includes('// keep\r\n'));
  assert.deepEqual(JSONC.parse(first.text)["simpleLspClient.servers"].shuck,
                   JSONC.parse(original)["simpleLspClient.servers"].shuck);
  assert.equal(planSettings(first.text, changes).text, first.text);
  assert.throws(() => planSettings('{"cmake.enableLanguageServices":true,"cmake.enableLanguageServices":false}', changes));
  assert.equal(JSONC.parse(planRollback(first.text, first.journal).text)["cmake.enableLanguageServices"], undefined);
  ```
  测试从 jsonc-parser 导入 JSONC，并将以上断言归入 `preserves_jsonc_and_other_servers`、`is_idempotent`、`rejects_ambiguous_keys`、`restores_absent_values`。文件事务另设 `preserves_later_unmanaged_edits`、`rejects_managed_conflict_without_writes`、`detects_precommit_change`；包含 CRLF／BOM／尾逗号、servers 为 null／数组、原文件缺失、原受管键缺失、已有 Shuck 与未知 server、文件路径含空格、并发修改、重复回滚。受管路径上的重复键或非对象父节点拒绝；不为其他个人内容静默纠错。
- [x] **Step 2: 先验证失败，再加入最小依赖。** 创建只含 jsonc-parser 3.3.1 的 package.json／lockfile，`npm ci --ignore-scripts --no-audit --no-fund --prefix dot_config/vscode-system-editing`；运行 `node --test tests/vscode-system-editing/settings.test.mjs`，先因模块／接口尚未实现而失败。不要用 Solidity 扩展内的临时依赖路径。
- [x] **Step 3: 实现上列接口。** 使用 jsonc-parser 的 parseTree／错误列表、modify／applyEdits；从现有文本识别换行与缩进，按受管 path 修改，禁止整个 servers 对象替换。空变化不写设置、不新增备份。
- [x] **Step 4: 完成备份与并发检查。** 每次有差异才创建独立备份，写原文件与包含 target、原存在状态及 journal 的 journal.json。写入前再次比对读取时的文件内容／身份；同目录临时文件原子 rename，失败清理自身临时文件。拒绝非普通设置文件／符号链接，防止替换链接语义。备份 0700／0600；原不存在且回滚后只有工具产生的空对象才删除文件，有用户内容则保留。通过可控的文件变更钩子测试提交前冲突，不靠 sleep 赌时序。
- [x] **Step 5: 验证并提交。** 上述 test 文件全部 PASS；检查备份权限、原文件字节未被失败路径改变；`git diff --check`。提交本任务精确路径，消息 `feat(vscode): 添加设置定点合并与回滚`。

### Task 2: 固定版本后端安装

**Files:** Create `dot_config/vscode-system-editing/{install.mjs,servers.json}`、`tests/vscode-system-editing/install.test.mjs`；Modify config 的 package.json／lockfile，增加 tar 7.5.22。

**Interfaces:**
- `Manifest = {servers: Array<{id: string, version: string, platform: string, url: string, integrity: string, executable: string}>}`；integrity 为 `sha256-<hex>` 或 `sha512-<base64>`。
- `Installed = Record<string, {version: string, cmd: string[]}>`，三项 id 固定为 neocmakelsp、devicetree、kconfig。
- Produce `installServers(manifest: Manifest, dataRoot: string, nodePath: string, fetchBytes?: (url: string) => Promise<Buffer>): Promise<Installed>`，fetchBytes 默认使用有界 HTTPS 下载，测试注入本地字节。
- Produce `resolveInstalled(manifest: Manifest, dataRoot: string, nodePath: string): Promise<Installed>`，只校验已有标记／文件，不下载、不改设置；后续 configure 使用此接口。

- [x] **Step 1: 写失败测试。** 覆盖摘要不符、截断包、绝对／`..` 路径、归档链接、缺目标文件、下载失败、已有已验证版本、不同旧版本和中断残留 staging。断言失败后旧安装、settings 和其他目录的哈希不变；重复调用不重新 fetch 已验证版本；空格路径的 cmd 仍为参数数组。执行 install.test.mjs，确认相应接口尚缺失。
- [x] **Step 2: 添加固定声明。** 按以下来源和摘要写 servers.json，不在运行时查询 latest：

  | id／version | URL | integrity | 归档内入口 |
  |---|---|---|---|
  | neocmakelsp／0.11.2 | `https://github.com/neocmakelsp/neocmakelsp/releases/download/v0.11.2/neocmakelsp-x86_64-unknown-linux-gnu.tar.gz` | `sha256-d9e71ea1cfd6584689b4fc8e985285c30247f9af393b77cb2460a969ff79abfe` | `neocmakelsp` |
  | kconfig／0.3.4 | `https://github.com/cccheng/kconfig-lsp/releases/download/v0.3.4/kconfig-lsp-x86_64-unknown-linux-gnu.tar.gz` | `sha256-14c6a138ab4e0589103395c273a60ac4a7fc4b519e7c75f983cbefb61e40d6f6` | `kconfig-lsp` |
  | devicetree／0.14.1 | `https://registry.npmjs.org/devicetree-language-server/-/devicetree-language-server-0.14.1.tgz` | `sha512-/z3IkZh0Yda5vDr3NjOO+btNWEfYL0XbqcRXOHDdgzTRJQMQPvOPgNJ743A34KWSSj+yBpGDrDXovNRxq28oFQ==` | `package/dist/server.js` |

  三项 platform 均为 linux-x64。安装在 `<dataRoot>/<id>/<version>/`，保留归档布局；两个原生二进制 chmod 0755，设备树 cmd 为 `[nodePath, absoluteServerJs, "--stdio"]`。不要假设 kconfig-lsp 有 `--version` 参数。
- [x] **Step 3: 实现安装／解析接口。** 先校验下载字节，再用 tar 的列举接口拒绝异常成员，仅允许普通文件／目录；验证通过才解到目标根下独立 staging。文件与摘要／版本标记齐全后 rename 发布；不改变已有完整版本，失败不产生有效 installed 标记。记录入口文件摘要供 resolveInstalled 核对。下载超时 30 秒，配置请求本身没有网络行为。
- [x] **Step 4: 验证并提交。** install.test.mjs 及 Task 1 tests 全 PASS，`git diff --check`。此阶段仅临时目录测试，不向 HOME 安装。提交消息 `feat(vscode): 添加固定版本语言服务安装`。

### Task 3: setup 入口、配置片段与项目示例

**Files:** Create `dot_config/vscode-system-editing/{setup.mjs,defaults.json,examples/devicetree.settings.json,README.md}`；Create `dot_local/bin/executable_vscode-system-editing-setup`、`tests/vscode-system-editing/setup.test.mjs`。Modify `ARCHITECTURE.md`、`KEY_INFO_REMINDER.md`，记录部署与显式 setup 边界。

**Interfaces:**
- Consume Task 1 的 applySettings／rollbackSettings 和 Task 2 的 installServers／resolveInstalled，不重复实现合并或下载。
- Produce `buildChanges(defaults: object, installed: Installed): Change[]`；仅为三个 server 插入 installed.cmd，并生成受管键的 Change。
- Produce `run(argv: string[], env: object): Promise<number>`；CLI 分派 install、configure、rollback，不提供任意 target／下载 URL 的用户参数。测试通过传入 env 的 HOME／XDG 指向临时目录，不改宿主环境。另导出 `preflight(host: {platform:string, arch:string, kernelRelease:string, nodeVersion:string, nodePath:string}): void`，由 run 传入实际宿主事实，测试可直接验证非 WSL 和不支持版本。
- Bash 入口只计算 `${XDG_CONFIG_HOME:-$HOME/.config}/vscode-system-editing/setup.mjs`，用 `exec node ... "$@"` 传递参数；拒绝不存在脚本／Node，禁止 eval。

- [x] **Step 1: 写失败测试。** `--help` 离线且不创建文件；install 不改 settings；configure 不 fetch；rollback 只改备份登记的受管键；未知参数失败；非 WSL／非 linux-x64／失效 Node／缺依赖不写设置。加入空格目录、settings 路径预告、现有 Nix／Shuck／个人关联／键位不变的断言。运行 setup.test.mjs，先确认模块／接口缺失。
- [x] **Step 2: 写 defaults.json 与 buildChanges。** 以下为全部全局值；不得增加全局 bindings 或隐藏编译开关：
  - cmake.enableLanguageServices、cmake.configureOnOpen、cmake.configureOnEdit、cmake.enableAutomaticKitScan 均为 false。
  - devicetree.diagnostics.enableSyntaxValidation、devicetree.diagnostics.enableWarnings 均为 false。
  - 三个 server 的 formatting=false，filetypes 分别为 `["cmake"]`、`["dts"]`、`["kconfig"]`。
  - neocmakelsp initializationOptions：`{scan_cmake_in_package:false,semantic_token:false,use_snippets:false,format:{enable:false},lint:{enable:false}}`。
  - devicetree initializationOptions：`{settings:{devicetree:{defaultShowFormattingErrorAsDiagnostics:false}}}`。
  - kconfig initializationOptions：`{zephyr_extensions:false}`。
  用 parse 后的真实键值断言上述配置，并断言 changes 不包含 Nix、其他 server、files.associations 或键位。
- [x] **Step 3: 实现三个命令。** setup 顶层只依赖 Node 内置模块，按命令动态加载 Task 1／2 模块，保证缺依赖时 --help 仍可用。Node >=20；WSL 预检读取内核 release／WSL 环境。install 显式执行 `npm ci --ignore-scripts --omit=dev --no-audit --no-fund` 准备声明目录的固定依赖，再动态导入安装模块；不依赖编辑器扩展自带的 node_modules。configure 先检查依赖、现有后端和 Node，再只写 `~/.vscode-server/data/Machine/settings.json`，明确打印目标与备份目录；空变化打印 no changes。rollback 校验备份归属同一目标后调用 Task 1。输出错误边界及非零退出码，不输出整份原 settings。
- [x] **Step 4: 写项目覆盖示例与 README。** 示例包含完整 devicetree server（cmd、filetypes、formatting、initializationOptions），命令路径采用 Simple LSP Client 支持的 `${userHome}` 固定安装目录；Node 使用本机预检后的绝对路径并注明需替换。contexts 示例为 `cwd: "${workspaceFolder}"`、`dtsFile: "board.dts"`、`overlays: ["board.overlay"]`、zephyrBindings 相对项目 bindings 目录。提供 schema 核查步骤，避免只写初始化参数造成 required 字段警告。
- [x] **Step 5: 写明确操作／回滚说明。** 记录三个命令、依赖和后端版本、备份路径、缺键恢复及冲突行为；说明 Remote Machine 对其他 Profile 可见、单根 workspace 边界、关闭文件不会马上停服务、CMake 副作用和 Kconfig 扫描。Architecture／Key Info 只更新新来源目录与显式安装原则。
- [x] **Step 6: 验证并提交。** 全部 Node tests PASS；`bash -n dot_local/bin/executable_vscode-system-editing-setup`；用仅包含本轮 source 文件的临时 chezmoi source／state 做 Linux 渲染核对和 Windows 空 target 检查，不访问 1Password或真实 HOME。`git diff --check`。提交 `feat(vscode): 接入条件触发配置与显式 setup`。

### Task 4: Default／WSL 接入验收与交付

**Files:** Create `tests/fixtures/vscode-system-editing/` 中 `nix/basic.nix`、`cmake/CMakeLists.txt`、`cmake/cmake/{helpers.cmake,nested/leaf.cmake}`、`devicetree/{board.dts,soc.dtsi,nested/uart.dtsi,board.overlay,bindings/probe,uart.yaml}`、`kconfig/{Kconfig,sub/Config.in,deep/options}`，以及工作区外对照文件 `outside/Config.in`。Create `docs/references/vscode-system-editing-validation.md`、`docs/generated/vscode-system-formats-acceptance.md`；Modify `docs/references/index.md` 与本计划勾选状态。

**Interfaces:**
- Consume 已完成的 setup 命令及规格验收表；fixtures 复制到 `/tmp` 后使用，不把用户工程当可删除的测试文件。
- Produce 带实际时间、版本、设置差异、备份位置和通过／失败／未验证分类的验收报告。没有证据的客户端操作保持未验证，不能用之前后端探针替代。

- [x] **Step 1: 准备能查验具体结果的样例和操作表。** Nix 使用 value／alias；CMake 使用 local_echo、local_macro、PROBE_VALUE、递归 external_echo／leaf_echo，并以 configured.txt 检测误执行配置；设备树 uart0 来自两层 include，验证 & 候选、status、custom-mode 枚举／类型和 overlay；Kconfig 使用 LEAF_FEATURE／DEEP_FEATURE 和变量 source；引用 `../outside/Config.in` 的 OUTSIDE_FEATURE 验证 workspace 边界。写明各目标文件和声明行供 F12 对照；样例沿用已验证后端语法。
- [x] **Step 2: 部署前读取现场。** 核对 WSL、Default 的实际工作区关联、相关扩展版本／启用状态、Node、原 Remote 设置中的本轮键、Shuck／Nix 和指定关联／补全习惯。只输出相关键。检查既有项目级覆盖，不覆盖用户新变更；记录 baseline 和本轮预期 diff，不运行无关 Herdr 测试或清理缓存。
- [x] **Step 3: 显式部署。** 审阅本轮目标的 `chezmoi diff`；只 apply 本轮 `~/.config/vscode-system-editing` 和 `~/.local/bin/vscode-system-editing-setup`，不全量 apply；执行 install，再 configure，记录输出的实际备份。回读只比较受管值与相关回归值。失败时停止后续部署并保留原始证据；不为了通过而禁用扩展／缩小工作区。
- [ ] **Step 4: 在真正的 Default／WSL 窗口验收。** 把整个 fixture 树复制到临时目录，从 WSL 分别以 `<临时目录>/nix`、cmake、devicetree、kconfig 作为单项目根目录运行 `code --new-window --profile <内置默认的本地化名称> <该语言目录>`（中文界面为“默认”，须核对 `__default__profile__` 关联；不得误建空 Profile），核对窗口确为 WSL，再打开匹配文件；按操作表实际调用补全、hover、Ctrl+Shift+O／`@`、F12、snippets；设备树还执行旧格式化和类型错误检查。CMake 保留构建命令并仅在样例验证构建入口。不得用原生 Linux 桌面测试或空扩展 Profile 代替 Default。暂时没有操作 UI 的能力时，保留待用户体验的具体条目，不宣称验收完成。
- [ ] **Step 5: 验证触发与真实负载。** 先记录其他窗口已有进程；用仅含 README.md 的独立临时工作区检查不新增三个后端，再分别打开目标语言，按 cwd／客户端日志归属核对只启动对应服务；恢复相关标签页时记录正常触发。选择 `~/project_ongoing` 与 `~/self_study` 中实际存在对应格式的项目各至少一个，不复制裁剪工程。没有相应格式时记录缺少覆盖，不凭空新增工程或强行用其他语言替代。记录功能就绪耗时／服务 RSS／短暂子进程／文件副作用；不重做全局启动性能专项。
- [x] **Step 6: 验证可回滚与清理。** 先在 Task 1 临时设置上完整验证 configure → 用户无关变更 → rollback；对真实设置只确认备份权限和回滚指令可解析，不为测试来回切换日常设置。关闭属于测试的窗口，核对其后端退出；不停止用户其他窗口服务，不删除项目／构建缓存。报告中保留 CMake 缓存／File API 行为与 Kconfig 扫描范围，不将它们误列成测试污染。
- [ ] **Step 7: 形成可审阅交付并提交。** 按规格要求给出表格：新增后端、实际设置差异、验收结果、限制、备份和回滚命令；原始证据留在 `~/.local/state/vscode-system-editing/acceptance/<时间戳>/`，私人设置不提交。只在所有必要验收通过后标记完成；未通过／未验证项明确保留。检查相对链接、`git diff --check`，提交 `docs(vscode): 记录客户端接入验收与维护方法`。完成后的合入仍需用户明确授权。

## 实施前自审与交接

四任务依赖为 Task 1 → Task 2 → Task 3 → Task 4；Task 2 的安装逻辑本身不依赖设置合并，顺序用于限制现场变更。每任务都有自己的测试／验证结果及原子提交，不要求每个测试断言各建一个任务。

规格的范围／触发、配置分层、各格式参数、安装固定版本、备份回滚与客户端验收，分别落在 Task 1–4。Review Focus 的五项条件均已分配给相应任务。文档是待执行计划；复选框均应保持未勾选，不能把计划检查算成实现测试通过。

用户已选择主线程逐任务实施并在末尾做独立审查。Tasks 1–3 已实施；Task 4 按现场证据记录验收边界。

参考：[jsonc-parser](https://github.com/microsoft/node-jsonc-parser) 提供定点编辑 API；[node-tar](https://github.com/isaacs/node-tar) 提供归档列举／解包 API。依赖版本以实施时生成并审查的 package-lock.json 固定，不沿用这些仓库 main 的隐式更新。
