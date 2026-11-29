# VS Code 系统格式验收

每项用 Default Profile 的 WSL 单根窗口验证。用 `tests/fixtures/vscode-system-editing/` 的整棵副本；修改副本，不改真实项目。后端协议探针和自动测试不能代替这些操作。

## 打开样例

```sh
trial=$(mktemp -d /tmp/vscode-system-editing.XXXXXX)
cp -a tests/fixtures/vscode-system-editing/. "$trial/"
code --new-window --profile '默认' "$trial/nix"
```

中文界面的内置 Profile 名称是“默认”；英文界面为 Default。使用前核对名称，传入不存在的名称会新建空 Profile。用 globalStorage/storage.json 的工作区关联 `__default__profile__` 核对内置默认；不能只看窗口中的 Default 字样。

其余窗口分别打开 `$trial/cmake`、`$trial/kconfig`；确认左下角 WSL。每次只测一个语言并关闭其测试窗口，避免累积窗口影响观察。打开前先记录已有后端 PID；只归属新窗口的进程才是本轮开销。

## 操作与期望

声明行以仓库样例为准；修改后可用 `rg -n` 重新定位。接受候选继续使用已有 Enter／Tab 习惯。

| 格式 | 操作 | 可核对的期望 |
|---|---|---|
| Nix | 打开 basic.nix，悬停第 4 行 value；第 6 行 alias 上 F12；输入 `val` 后 Ctrl+Space；`@` | value 为第 3 行定义、alias 为第 4 行定义；候选/悬停/符号由原有 Nix IDE + nil 提供 |
| CMake | 先验证本地和字面量 include；手动 CMake Tools: Configure 生成缓存后，再验证含变量的第二层 include。CMakeLists.txt 第 11–14 行调用处 F12；悬停 message；`@`；输入 `local_`、`ext`、`leaf` 后 Ctrl+Space | local_echo 第 5 行、local_macro 第 8 行；external_echo → cmake/helpers.cmake 第 2 行；leaf_echo → cmake/nested/leaf.cmake 第 1 行；PROBE_VALUE → 根第 4 行 |
| CMake | 打开后检查 configured.txt；运行 CMake Tools 的构建入口时选择临时样例 | 仅打开文件不创建 configured.txt。手动配置/构建后才允许出现；命令行对照为 `cmake -S . -B build && cmake --build build` |
| Kconfig | TOP_FEATURE 的 LEAF_FEATURE、DEEP_FEATURE 处 F12；悬停、Ctrl+Space；`@` | LEAF_FEATURE → sub/Config.in 第 2 行；DEEP_FEATURE → deep/options 第 1 行；变量 source 可递归进入；符号与说明可见 |
| Kconfig 边界 | OUTSIDE_FEATURE 处 F12 | 位于项目根外的 outside/Config.in 不索引；这是已知边界，不应靠扩大工作区伪装通过 |
| Snippets | 三种语言用个人既有完整前缀测试；继续用 Enter/Tab 接受 | 原 snippets 不重复安装、不改前缀。补全 provider 测试不能证明 snippet 展开，须实际展开一次 |

DeviceTree 已部署官方独立客户端；实际结果与用户验收确认见[设备树验收结果](../generated/vscode-devicetree-client-acceptance.md)。项目 contexts/bindings 使用独立客户端示例，不使用历史 Simple LSP 初始化设置。

## 触发与实际负载

先用仅含 README.md 的临时单根窗口观察两个新增后端是否均未新增，再分别打开目标文件。Simple LSP Client 自身可能在其他语言时激活；后端只匹配 cmake/kconfig。关闭文件不承诺停止进程；关闭窗口后检查对应 PID 退出。

真实项目选 `~/project_ongoing`、`~/self_study` 中已有目标格式的工程根，不裁剪目录、不排除构建目录来改善数据。记录：根路径、打开文件、Default/WSL 证据、打开到首次可用操作耗时、后端 PID/RSS、短命子进程及生成文件。缺少格式或无法操作 UI 时明确填“未验证”，不要填“通过”。不清理缓存，不触碰其他窗口进程。

neocmakelsp 允许写自己的 `.cache/neocmakelsp/` 和既有 build 的 File API query、执行 cmake/编译器探测；与项目 configure 的 configured.txt 哨兵分开记录。Kconfig 会扫描工作区匹配文件；文件名过滤不等于目录排除。多根窗口不在本轮保证内。

## 回归、回滚和清理

确认 Nix/Shuck、文件关联、键位和 snippets 与快照相同。备份目录 0700、original.jsonc/journal.json 0600；只校验真实备份，不为测试反复回滚日常设置。自动化临时设置测试负责“配置 → 无关用户修改 → 回滚”和冲突拒绝。

回滚使用 `vscode-system-editing-setup rollback '/实际备份目录'`，随后重启 Simple LSP Client。只恢复本轮键；保留后来无关修改，受管键冲突时停止。关闭本轮测试窗口，确认其后端退出；保留用户原窗口和项目缓存。
