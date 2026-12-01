# Git worktree cd 验收记录

日期：2026-11-21。依据：[批准设计](../../.scratch/git-worktree-cd/spec.md)。下列自动测试及审查是开发阶段的快照，范围为功能 worktree 的 source 与隔离测试环境。实际部署与人工验收另记于文末。

## 已执行验证

| 验证 | 结果 |
| --- | --- |
| `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v` | 27 项通过，无 skip；其中 9 个真实 PTY 测试方法，含双 shell 的带引号 -C、Readline 分隔符与菜单子场景 |
| `shellcheck -s bash dot_config/git-worktree/integration.sh dot_config/git-worktree/completion.bash` | 通过 |
| Bash/Zsh source 及补全脚本语法 | 通过 |
| `bash tests/test-herdr-open.sh` | `HERDR_OPEN_TESTS_OK` |
| `bash tests/verify-herdr-config.sh` | `config: ok`、`HERDR_CONFIG_OK` |
| chezmoi cat 全部五个模块文件、.bashrc 与 .zshrc | 生成成功；模块与 source 字节相同；渲染后的 shell / Python 语法通过 |
| `git diff --check` | 通过 |

现场基线：Git 2.56.1、Bash 5.1.16、Zsh 5.8.1、Python 3.12.9；ble.sh 为仓库固定的 `0.4.0-devel3+1a5c451c`。Python 仅使用标准库；这份记录不声明其他版本已经实测。现有 Windows 专属 `test-herdr-open-windows.ps1` 不属于本次 Linux/WSL 执行范围，未执行。

## 关键观察

- 真实 Git 注册记录决定导航目标；main、attached、detached、空格、中文、引号、shell 特殊字符及换行路径均在临时仓库验证。
- 无参、帮助、失效目标、内部子目录、已消失根、目录权限导致的最终 cd 失败、缺少 helper，以及已有 git alias/function 冲突都有行为断言。
- 普通 Git 与直接调用的状态、stdout、stderr 对照一致；Git alias、-c 字面值、未知前缀、后台上下文及绕过入口已检查。普通 Git 的测试用禁止调用的 python3 替身确认其不启动 Python。
- Zsh 加载本机 OMZ 的 completion 和 key-bindings，在临时 HOME 中实际触发高亮菜单、方向键、Tab 和 Shift-Tab，选中后成功导航，说明未混入 argv。
- Bash 的普通 Readline、独立 ble.sh 以及完整仓库 dot_bashrc（带现有 fzf 集成资源）分别验证。ble.sh 显示 hash / branch，同时实际插入含引号和特殊字符的路径。
- 带引号的字面 -C 路径曾在两 shell 失败；现用原生 `__git_dequote` / Zsh `(Q)` 去引号并通过对应 PTY 场景，没有 eval 路径文本。多重相对 -C 与从仓库外的导航/补全也有实际场景。
- 冷启动的 ble.sh 在键位初始化完成前可能已经画出提示符。PTY 测试使用命令往返确认就绪，再等实际异步补全完成后输入后续 &&；不通过固定 sleep 或关闭用户的真实菜单配置伪造通过。

## 独立审查与回归

整分支审查发现的生产问题已在 `c290352` 修复，并经定向复核确认可交付，最终未发现未解决的 Critical / Important：

- BLE 原始命令行词不再进入求值函数，只进行词法去引号。真实 vendor 回归曾在修前创建测试副作用文件，修后不会创建。
- 目标先对原始非空路径 stat，再按设备/ inode 身份匹配注册根，拒绝空串、missing/..、file/..，同时允许真正可遍历的 subdir/..。
- Readline 按真实替换区处理 `:`、`=`，两种路径的裸写、单引号与转义写法都能补全后实际导航，不重复绝对路径前缀。
- 原生 completer 的 124 重试状态保持；仅有原 BLE service 而 Bash progcomp 不可用时，也能委托原 service。
- 延迟加载的 fzf 前端与本模块保持单向委托，避免把指回本模块的前端当作 backend。完整启动文件中的普通 `git statu<Tab> --short` 已实际执行通过。
- 菜单测试逐步读取高亮行，断言 Down / Tab 确实切换、Shift-Tab 确实返回；原生 remove / move 各用独立终端观察菜单后关闭会话，不执行删除/移动。

## 仍然适用的边界

- 没有 ble.sh 的普通 Readline 只有路径补全，没有独立描述栏。
- 不执行任意 -C 变量/表达式的补全求值；文字路径可带引号。执行命令时由 shell 正常展开参数。
- 原生 Bash remove/move 的空格转义问题按上游基线保留；测试比较候选/委托，不实际删除或移动这些目标。
- Zsh 验证加载的是现场 OMZ 的补全与键位模块，没有加载真实 HOME 中包含秘密或其他运行时状态的完整私有启动配置。

测试可用 `CGW_TEST_ARTIFACTS=<已有临时目录>` 保存终端记录。开发期间日志位于本计划的临时 ledger 工作区；结束后清理该工作区，持续的复现依据是本仓库测试和保留的原型分支。

## 真实 WSL 环境验收

经用户授权，从完成隔离验收的功能分支部署 worktree 模块及 Bash 启动入口。Zsh 只追加相同的功能加载代码，保留当时已存在的 Herdr 加载及终端自动换行配置。新开的 Bash 和 Zsh 均通过切换目录、`cd -` 返回和补全注册检查。

维护者报告人工验收全部通过。清单覆盖 `cd` 子命令和完整路径补全、Zsh 候选元数据及高亮菜单、执行后返回原目录、拒绝子目录及无参用法、原生 `remove` / `move` 补全，以及 Bash 的路径选择和切换。

实现任务与开发阶段证据见[历史执行记录](../../.scratch/git-worktree-cd/history/2026-11-20-git-worktree-cd.md)。
