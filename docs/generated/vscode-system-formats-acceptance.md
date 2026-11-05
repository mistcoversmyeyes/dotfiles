# VS Code 四类格式接入验收

> 本文保留首次失败与回滚的历史。用户随后批准缩小范围并增加精确关联；当前部署状态见[三类格式验收报告](vscode-three-formats-acceptance.md)，不能用本文的历史回滚状态判断当前现场。

日期：2026-10-18（北京时间）。分支：feat/vscode-system-editing；实现基线 9bb2836。**Tasks 1–3 已实现；Task 4 未通过，已回滚真实设置，不能宣称接入完成。**

## 当前交付状态

| 项目 | 实际结果 |
|---|---|
| 自动测试 | 35/35 PASS（含独立审查补充的两项回归），覆盖 JSONC 定点编辑/冲突/回滚、固定摘要安装、CLI 边界；不代替客户端功能验收 |
| 隔离渲染 | Linux 15 个 managed 条目，defaults 字节一致；Windows 0 个 target；未执行 Windows apply |
| 安装 | 显式部署 setup 文件并安装三个固定后端，下载摘要及安装文件校验通过；安装文件保留 |
| 实际设置 | 曾定点写入六个开关和三个 server；因客户端失败已全部回滚，原缺失状态正确恢复 |
| 保留项 | 原 Nix、Shuck、editor 设置、*.asm→gas、*.txt→wat 与所有个人 snippets 哈希保持；无扩展被禁用 |
| 备份 | `/home/yuming/.local/state/vscode-system-editing/backups/2026-10-17T17-51-02.212Z-TdGtxi`，目录 0700，original.jsonc/journal.json 0600 |
| 私有证据 | `/home/yuming/.local/state/vscode-system-editing/acceptance/2026-10-17T17-48-55.421Z`；包含 baseline、diff、进程采样和设备树错误日志，不提交私人设置 |

## 版本与客户端结果

VS Code 1.131.0（e4c7e7b1d6）、Simple LSP Client 0.1.22、CMake Tools 1.24.42、Nix IDE 0.5.13、Andy DeviceTree 0.3.1。Node 24.8.0；WSL2 Linux x86_64。Kconfig 语法扩展 luveti.kconfig 1.0.3 位于 Windows 扩展目录。

| 格式 / 后端 | 实际窗口结果 | 功能验收边界 |
|---|---|---|
| Nix / 既有 nil | 保留原安装和设置 | 本轮未验证补全、hover、F12、符号和 snippets；采样器只追踪三个新增服务，不能由空结果判定 nil 没启动 |
| CMake / neocmakelsp 0.11.2 | CMakeLists.txt 被用户 *.txt→wat 识别为 WebAssembly Text Format，客户端日志为 No matching LSP servers | 请求用户决定是否增加精确的 CMakeLists.txt→cmake 例外；当前没有改文件关联。样例命令行 configure/build 成功，但不等于 CMake Tools UI 构建通过 |
| DeviceTree / devicetree-language-server 0.14.1 | 客户端日志确认启动后立即因 Unhandled method workspace/diagnostic/refresh 退出（code -32601） | 失败；无可用的现有配置开关修复，未维护本地补丁。标准/项目 binding、诊断、F12 与旧格式化共存均未通过本轮验收 |
| Kconfig / kconfig-lsp 0.3.4 | 目标文件打开后新增对应进程；末次采样 RSS 4736 KiB（约 4.6 MiB）；关闭窗口后退出 | 只证明触发与退出，未验证补全、hover、符号、F12 和 snippets |

未执行真实工程性能测试。库存盘点：project_ongoing 中发现 CMake 11、Nix 31、Kconfig 1663、DTS 2772 个路径；self_study 中 CMake 129、Nix 2 个路径，未发现 Kconfig/DTS。这是盘点结果，不是性能数据，不以裁剪工程替代真实负载。

## 实际尝试的设置差异（已回滚）

| 受管键 | 尝试值 | 当前 |
|---|---|---|
| cmake.enableLanguageServices / configureOnOpen / configureOnEdit / enableAutomaticKitScan | false | 恢复原缺失值 |
| devicetree.diagnostics.enableSyntaxValidation / enableWarnings | false | 恢复原缺失值，原扩展诊断保留 |
| simpleLspClient.servers.neocmakelsp | 固定后端，stdio，filetypes=[cmake]，formatting=false | 删除本轮新增条目 |
| simpleLspClient.servers.devicetree | 固定 Node/后端，--stdio，filetypes=[dts]，formatting=false | 删除本轮新增条目 |
| simpleLspClient.servers.kconfig | 固定后端，filetypes=[kconfig]，formatting=false | 删除本轮新增条目 |

README-only 的真实默认/WSL 窗口在约 14 秒观察期内未新增三个服务；这只是观察期内的负例，不是长期零开销保证。各窗口使用独立语言目录，未修改任何真实工程排除项。CMake 样例仅打开时无 configured.txt；但当时文件为 WAT，这不证明 neocmakelsp 本身的副作用边界已通过。命令行显式 configure 时产生该哨兵，随后删除本次样例生成的哨兵。

## 现场修正与清理

中文版内置默认 Profile 名为“默认”。计划原 `--profile Default` 误建空 Profile，导致最初窗口缺少 WSL 扩展；这批数据无效。核对安装版主进程源码和中文本地化后改为 `--profile 默认`，并检查工作区关联为 `__default__profile__`、辅助功能树显示 remote WSL: Ubuntu。误建的空 Profile 已通过 VS Code 自带删除入口移除；只清理其本次残留目录，未删除其他 Profile。

所有本轮测试窗口已按唯一标题关闭，Kconfig 服务退出；未终止用户其他窗口进程。临时样例位于 `/tmp/vscode-system-acceptance-20261018`，可继续复现。最终三个新后端进程均为零；无特征名称测试/差异窗口残留。无缓存清理、无 Windows chezmoi apply、无扩展本地补丁或停用。截图临时文件已删除。

原配置的 diff.command 为 code，args 为 --wait --diff -n；初次 diff 等待 GUI 关闭，45 秒内未结束。因此使用逐文件核对与实现源码字节一致的 feature-only 临时 chezmoi source、隔离 config/state，审查递归 diff 后只 apply 两个获批目标。未全量 apply；未修改真实 chezmoi 配置。

## 后续门槛和回滚

真实设置已恢复。以下命令针对本轮备份再次运行应为 no changes；当前 configure 已在写入前拒绝固定的已知失败组合；install 和 rollback 仍可用：

```sh
vscode-system-editing-setup rollback '/home/yuming/.local/state/vscode-system-editing/backups/2026-10-17T17-51-02.212Z-TdGtxi'
```

继续实施前需解决设备树客户端兼容性、确认 CMake 精确文件名例外，再按[操作表](../references/vscode-system-editing-validation.md)完成四类 UI 功能、snippets、设备树项目覆盖、恢复标签页和真实工程负载测试。不得把后端协议探针改写为客户端通过记录。

## 独立审查与修复

审查范围 9bb2836..3b9d08a，独立 reviewer 确认两项 Important，无 Critical/额外 Minor。两项先写回归并观察失败，再修复：configure 拒绝已知不兼容 DeviceTree 0.14.1，且 settings/备份不变；chezmoi 显式排除本工具 source 内的 node_modules，带运行时依赖的隔离 managed/apply 仍只部署声明（Windows 仅 managed 检查，不 apply）。修复后完整测试 35/35 PASS。

本次决定与边界：回滚 journal 加 createdParents 以保留原有空对象（错误会误删/残留空容器）；GUI diff 改为字节核对的临时 source 文本审阅（错误会使 source 行为不一致，已加 source 依赖回归）；中文内置 Profile 用“默认”并核对内部 ID（错误会测错 Profile）。替代客户端/精确关联由用户选择（代价是延期接入）；UI/真实负载保持未验证（代价是仍有运行时未知项）；多根/汇编语义/Nix 迁移不扩大范围（代价是这些能力继续受原边界限制）。
