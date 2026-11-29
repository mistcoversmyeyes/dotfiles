# VS Code 三类格式接入验收

日期：2026-10-18（北京时间）。分支 `feat/vscode-system-editing`，实现基线 `8107d2a`。**当前批准范围 Nix、CMake、Kconfig 已部署，实际内置默认 Profile / WSL 功能验收通过；设备树单独暂缓。** 首次四类接入失败和回滚留在[历史报告](vscode-system-formats-acceptance.md)。

## 实际客户端结果

| 格式 | 补全 / hover / 文档符号 | F12 | 原有 snippet |
|---|---|---|---|
| Nix：既有 Nix IDE + nil | value 候选实际接受，类型 int，value/alias 符号可见 | value → 第 3 行；alias → 第 4 行 | nix-let 实际用 Tab 展开并保存 |
| CMake：Simple LSP Client + neocmakelsp | local_echo 候选实际接受，message 文档，本地函数/宏/变量符号 | 本地函数/宏/变量、helpers.cmake 与第二层 leaf.cmake 均到正确文件/行；第二层有缓存前提 | cm-executable 实际用 Tab 展开并保存 |
| Kconfig：Simple LSP Client + kconfig-lsp | LEAF_FEATURE 候选实际接受，help 文档，TOP_FEATURE 等符号 | 变量 source 路径 → sub/Config.in 第 1 行；引用 → 第 2 行；递归 DEEP_FEATURE → deep/options 第 1 行 | kc-bool 实际用 Tab 展开并保存 |
| DeviceTree | 本轮不接入 | 首次已发现客户端兼容性失败；未声称修复 | 原配置保留 |

使用整棵仓库 fixture 的临时副本 `/tmp/vscode-three-formats-jxm86vrz`，每次一个语言根。不是空扩展 Profile，也不是原生 Linux 桌面。中文版内置 Profile 为“默认”，工作区关联逐项核对为 `__default__profile__`，UI 辅助功能树确认 remote WSL: Ubuntu。补全接受后比较文件字节，验证了实际应用；snippets 实际展开/保存。保留原 Enter/Tab 设置，本轮实际测试 Tab，不将其写成 Enter 也已测试。

CMake Tools 保留构建入口：样例从 UI 手动 Configure 后，通过已核对的 F7 Build 绑定执行 `cmake --build ... --config Debug --target all -j8 --`，实际输出退出码 0。样例为 LANGUAGES NONE，不代表真实工程编译/工具链通过。仅打开 CMake 文档时 configured.txt 不存在，手动 Configure 后出现，未自动执行项目配置。

**CMake 已知前提：** neocmakelsp 0.11.2 的变量 include 展开依赖项目 CMake 缓存，样例第二层 `${CMAKE_CURRENT_LIST_DIR}/nested/leaf.cmake` 在未配置时不能导航；手动 Configure 后 F12 通过。本地定义和样例第一层字面量 include 已在无缓存时通过。不为绕过此限制维护插件补丁或开启自动 Configure。

Kconfig 工作区外 OUTSIDE_FEATURE 的 F12 显示找不到定义，与已知边界一致；不会索引根外文件，也不计算 .config 的生效状态。

## 部署与设置差异

只部署 `~/.config/vscode-system-editing` 和 `~/.local/bin/vscode-system-editing-setup`。从 feature worktree 使用隔离 chezmoi config/state 审阅选定 diff 后 apply；未全量 apply，未修改原 chezmoi diff 配置。本轮复用已校验的固定版本安装；安装清单仅两个后端，未重新下载设备树。

目标：`~/.vscode-server/data/Machine/settings.json`。**当前七个受管路径保持生效，没有回滚本轮成功接入。**

| 路径 | 本轮实际变化 |
|---|---|
| cmake.enableLanguageServices | 原缺失 → false，关闭 CMake Tools 重复语言服务 |
| cmake.configureOnOpen | 原缺失 → false |
| cmake.configureOnEdit | 原缺失 → false |
| cmake.enableAutomaticKitScan | 原缺失 → false |
| simpleLspClient.servers.neocmakelsp | 新增固定 0.11.2，stdio，仅 cmake，formatting=false；不扫描 cmake package，关闭该后端 lint/format/snippets |
| simpleLspClient.servers.kconfig | 新增固定 0.3.4，仅 kconfig，formatting=false，zephyr_extensions=false |
| files.associations.CMakeLists.txt | 新增精确 cmake 例外；保留 *.txt→wat 与 *.asm→gas |

configure 再次执行显示 No changes，不增加备份。最终回读：去除七个受管路径后，Remote 的其余解析值与备份完全一致；Windows User settings 字节哈希不变；5 份个人 snippet 哈希及名单不变，原 Nix/Shuck/设备树/补全习惯保留。没有禁用扩展、部署本地扩展补丁或执行 Windows chezmoi apply。Remote Machine 设置对同一 WSL 其他 Profile 可见，不等于只限定 Default。

## 触发、真实负载与开销边界

README-only 默认/WSL 窗口观察期间未新增 nil/neocmakelsp/kconfig；分别打开语言样例只新增对应服务。恢复已有 Kconfig 标签页（启动不带文件参数）也会启动对应后端，实际 UI 已验证。Nix/CMake 的标签恢复未单独再测，不将 Kconfig 的结果扩写为三者均已实测。关闭样例和真实项目测试窗口后，其后端退出；关闭最后一个标签页不保证停服务。

| 完整真实项目根（~ 下） | 打开文件 | 文档符号数 | 后端 RSS 采样 | CLI 到首次观察到符号 |
|---|---|---:|---:|---:|
| project_ongoing/bionic-benchmark | third_party/aosp/external/google-benchmark/CMakeLists.txt | 148 | 16.9 MiB | 13.31 s |
| self_study/multimedia_learning_hands_on | CMakeLists.txt | 4 | 14.9 MiB | 11.58 s |
| project_ongoing/yczl-project | flake.nix | 13 | 7.5 MiB | 12.01 s |
| self_study/openCamping/2025s-rustling-mistcoversmyeyes | flake.nix | 27 | 7.6 MiB | 12.60 s |
| project_ongoing/DragonOSDev/linux | init/Kconfig | 221 | 77.6 MiB | 12.76 s |

这些时间包含 Code CLI、窗口准备、PowerShell/UIAutomation 启动及轮询开销，**不是纯 LSP 初始化时长、日常窗口启动时长或优化收益**。RSS 是后端单点采样，不是峰值或整个 Extension Host 的内存。真实项目只验证语言识别/文档符号和触发退出；完整 provider 操作在样例验证，不声称对每个真实项目重复完成全表。

未清缓存、裁剪项目或添加排除项。所有被测真实源文件哈希不变；bionic-benchmark 出现后端自有 `.cache/neocmakelsp/`，保留。观察的 build/CMakeCache.txt 和 File API query 路径在这些项目未新增；这不是全目录零写入保证。neocmakelsp 可以运行 cmake/编译器探测并写自己的缓存或已有 build 的 File API query。当前轮未重做短命子进程追踪或峰值测量，历史探针证据不冒充本轮数据。self_study 未发现 Kconfig 项目，明确缺少该组合覆盖。通用客户端仍以首个 workspace folder 为上下文，多根逐根独立不在保证内。

前次真实负载尝试因标题变化/焦点导致 UI 驱动失败，记录保留。改为稳定 HWND 并仅操作新建窗口后，上表重试通过；没有更改语言服务或项目配置来修饰结果。asterinas 的既有/归属不确定窗口和 nil 进程保持，未计作本轮新窗口开销，也未关闭它。

## 版本、回归与独立审查

WSL2 Linux x86_64，内核 6.6.87.2-microsoft-standard-WSL2；Node 24.8.0；VS Code 1.131.0（e4c7e7b1d6）；Simple LSP Client 0.1.22、CMake Tools 1.24.42、Nix IDE 0.5.13、Andy DeviceTree 0.3.1；nil 2026-07-23，neocmakelsp 0.11.2、kconfig-lsp 0.3.4。设备树版本列出仅为现场信息，不表示本轮接入它。

- 完整工具回归 39/39 通过：设置定点编辑/并发/冲突/回滚、摘要安装、CLI/宿主和 source 依赖边界。
- 新增回归已观察 RED，再实现三类收敛/精确关联/旧 journal 兼容并转 GREEN。任意含设备树的 manifest 在 configure 写入前拒绝。
- 独立审查覆盖 `89d2a3d..8107d2a`：无 Critical/Important，独立重跑 39/39；一项 Minor 为 KEY_INFO 旧范围描述，已同步。审查不代替 UI 或性能验收。
- `bash -n`、`git diff --check` 和本轮文档相对链接检查随最终文档提交运行。

## 证据、清理与回滚

私有原始证据：`/home/yuming/.local/state/vscode-system-editing/acceptance/2026-10-18T09-43-45.611Z`。包含 baseline、diff、版本、UI 操作树、实际结果报告、CMake Build 输出截图、真实负载首次失败/重试、最终配置回归；私人配置和 UI 内容不提交 Git。

本轮测试窗口均已关闭，专属语言服务退出；保留上述 asterinas 窗口/进程和项目缓存。Windows 临时截图已删除，只有私有验收目录留存副本。没有创建额外测试 Profile；前轮误建的空 Default 已清理。

| 项目 | 实际位置/操作 |
|---|---|
| 当前备份 | `/home/yuming/.local/state/vscode-system-editing/backups/2026-10-18T09-45-44.947Z-vdXcT5` |
| 权限 | 目录 0700；original.jsonc、journal.json 为 0600，最终回读核对 |
| 回滚 | `vscode-system-editing-setup rollback '/home/yuming/.local/state/vscode-system-editing/backups/2026-10-18T09-45-44.947Z-vdXcT5'` |
| 回滚边界 | 只恢复本轮七个路径；保留后续无关修改；受管值冲突整次停止。历史设备树 journal 仍兼容 |

当前成功配置保持生效，不为验收反复回滚真实设置。用户若回滚，随后重开窗口/重启 Simple LSP Client。设备树后续需要独立解决客户端兼容并做真实 UI 验收，不将三类交付改写成原四类全部完成。
