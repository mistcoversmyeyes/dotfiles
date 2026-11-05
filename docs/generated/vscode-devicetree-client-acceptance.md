# DeviceTree 独立客户端部署与验收结果

日期：2026-10-19。用户直接授权独立客户端实施，随后接手剩余 UI 验收，并明确回复“确认成功验收”。**DeviceTree 功能验收通过，Nix/CMake/DeviceTree/Kconfig 四类接入完成。** 下表区分 Agent 实测与用户确认，保留已记录的版本和覆盖边界。

## 交付与实际差异

| 项目 | 当前结果 |
|---|---|
| 客户端 | WSL 默认扩展登记安装官方 `KyleMicallefBonnici.dts-lsp 0.14.2` VSIX，未修改发布包；其他扩展保持启用 |
| 语言关联 | 七个设备树模式 → devicetree；原 *.txt→wat、*.asm→gas、CMakeLists.txt→cmake 保留 |
| 编辑选项 | 七个 [devicetree] 叶子键：snippet 排序、可见、Tab、专用格式化器、保存不格式化、四空格显示；保留原 Enter 接受习惯 |
| 诊断 | defaultShowFormattingErrorAsDiagnostics=false，保留语义诊断 |
| Snippets | Windows VS Code 用户文件中五个 DTS scope 改为 dts,devicetree；正文、前缀和全部其他 snippets 值相同 |
| 设置范围 | 新入口共十五个受管路径，其他 Remote Machine 值与部署前一致；独立定点备份可回滚 |
| 项目配置 | 不写全局硬件/bindings；项目样例登记主 DTS、overlay、Zephyr bindings |
| 性能 | 接受 C/C++/YAML 连带激活；此前样本约 75–81 MiB 后端 RSS、约半秒首次服务准备，详见独立开销报告；不是全窗口启动或冻结时长 |
| 自动测试与审查 | 42/42；独立审查发现 BOM/空/缺失文件预检问题，已 RED→GREEN 修正；维护文档旧范围已同步 |

## 本轮真实界面证据

Windows VS Code 1.131.0 前端，WSL Ubuntu，工作区关联 `__default__profile__`，不是空 Profile 或原生 Linux 桌面替代。

| 能力 | 证据与状态 |
|---|---|
| 文档符号 | Ctrl+Shift+O 列出 34 个结果，包含 chosen、stdout-path、uart0 等；通过 |
| F12 递归与 overlay | uart0 显示定义(3)：board.dts、board.overlay、nested/uart.dtsi；board→soc→nested 两级 include；通过 |
| Binding hover | nested/uart.dtsi 的 custom-mode 显示 STRING / binding string / Probe custom mode explanation；通过 |
| 标准属性补全 | Trigger Suggest 候选 status；Enter 接受并保存，临时源文件 sta 实际变为 status；通过 |
| Snippet 展开 | scope/正文/前缀核对由 Agent 完成；实际展开由用户确认验收通过 |
| 语义诊断 | 服务与问题显示由 Agent 观察；缺失 label 的具体诊断行为由用户确认验收通过 |
| 格式化 | 配置指向新客户端，保存不自动格式化；实际操作由用户确认验收通过 |
| 标签恢复、项目覆盖、真实工程 DTS | 未单独记录逐项测量；用户已确认本次交付验收成功，不据此声称任意 Linux/Zephyr 工程均已验证 |
| 其他三类回归 | 配置值完整保留，原三类真实验收报告继续有效；本轮没有重跑其完整界面测试 |

UI 助手早期遭遇窗口前台限制和快速打开输入时序问题，误输入仅发生于临时样例；还原 board.dts 后完成上述有效操作。失败尝试也保留原始证据。不改按键，不用模拟协议结果替代上述 UI 观察。停止自动 UI 后，测试窗口交给用户，尚有临时未保存输入，可自由清空；这是主动交接，不声称已清理或后端已退出。

## 用户验收清单（已确认通过）

交接时窗口为 `/tmp/dts-accept-1792340334`，WSL: Ubuntu，语言为 devicetree。所有文件均为临时副本。用户接手后确认验收成功；窗口保留给用户，不继续自动操作，也不补写未观察的进程退出结果。

| 验收项目 | 操作 | 期望 |
|---|---|---|
| Snippet | snippet.dts 清空后输入 dt-node，按 Tab；也可从候选按 Enter | 展开节点模板，Tab 在 label/device/address 等占位符间跳转 |
| 诊断 | 打开 error.dts 的 missing_label | 提示无法解析引用；改为有效定义后诊断随编辑更新 |
| 格式化 | format.dts 使用现有 Ctrl+Alt+F | 单行节点变为正常缩进；普通保存不会自动格式化 |
| 日常工程 | 打开实际 DTS；有 overlay/bindings 时参考项目配置示例 | 项目内补全、hover、F12 与组合上下文一致 |

Ctrl+Space 可能被 Windows 输入法拦截，测试已用命令面板 Trigger Suggest 触发，未修改用户快捷键。服务原生的 F12 可包含修改同一节点的多处定义；需要最初声明可使用 Go to Declaration。

## 备份与回滚

机器设置备份：`/home/yuming/.local/state/vscode-system-editing/backups/2026-10-18T16-18-07.433Z-9Xs7dv`，0700 目录、0600 文件。回滚仅恢复新增十五条路径，用户随后修改受管路径则停止，其他设置保留：

```sh
vscode-system-editing-setup rollback '/home/yuming/.local/state/vscode-system-editing/backups/2026-10-18T16-18-07.433Z-9Xs7dv'
```

Snippets 备份：`/home/yuming/.local/state/vscode-system-editing/acceptance/devicetree-2026-10-18T16-18-17.001Z/snippets-backups/2026-10-18T16-18-17.021Z-XxHNnw`。其目标为 Windows User/snippets/systems-development.code-snippets，仅恢复 journal 中的五个 scope；需要回滚时在 WSL 显式调用相同事务 API：

```sh
node --input-type=module -e 'import {rollbackSettings} from "/home/yuming/.config/vscode-system-editing/settings.mjs"; await rollbackSettings("/mnt/c/Users/26677/AppData/Roaming/Code/User/snippets/systems-development.code-snippets", "/home/yuming/.local/state/vscode-system-editing/acceptance/devicetree-2026-10-18T16-18-17.001Z/snippets-backups/2026-10-18T16-18-17.021Z-XxHNnw");'
```

需要彻底撤回独立客户端时，在 WSL 默认窗口扩展面板卸载 KyleMicallefBonnici.dts-lsp；不要删除旧 Andy 扩展。真实设置只校验回滚规划，不为测试来回切换日常配置。

原始证据：`/home/yuming/.local/state/vscode-system-editing/acceptance/devicetree-2026-10-18T16-18-17.001Z`。包含每次 UIA 观察、两处备份、迁移 journal、机器设置差异核对、部署前 snippets；私人内容不提交。源码分支 feat/vscode-system-editing，无 push/merge。2026-10-19 用户确认后关闭本次功能验收，计划归档到 completed；分支/worktree 保留，未合并或推送。
