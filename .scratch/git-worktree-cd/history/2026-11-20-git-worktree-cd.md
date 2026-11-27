# Git worktree cd Implementation Plan

> Status: Completed。以下为开发阶段的历史记录，含当时的执行约定和提交编号。

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 在 Bash/Zsh 中提供当前 shell 的 `git worktree cd <path>`，并兼容原生 Git 补全和现有菜单交互。

**Architecture:** 共享 shell function 只拦截有限前缀后的 worktree cd。Python 标准库解析 Git 的 NUL 格式记录；Bash/Zsh 适配器负责描述与路径分离，其他命令交回原实现。

**Tech Stack:** Bash、Zsh、Python 3 标准库、原生 Git completion、仓库现有 ble.sh；PTY 验证使用 Python 标准库或现场已有 pexpect，不安装依赖。

**Spec:** [Git worktree cd](../spec.md)（2026-11-20 用户批准实现）。

## Global Constraints

- 仅 Linux Server / WSL；不安装或替换 Git，不向真实 HOME apply，不 merge/push。
- 导航仅允许已注册、存在且非 bare 的根目录；普通 Git 不启动 Python。
- 无参/错误参数状态 2；显式帮助状态 0；导航失败非零且不改变 cwd/OLDPWD。
- 支持前缀 -C、-c、-p/-P 及对应 pager 长选项；未知前缀原样交回 Git。
- 路径与描述分离；Zsh 不重跑 compinit、不改菜单样式或键位；Bash 无 ble.sh 时退化为路径补全。
- 原型留在独立分支，生产代码及测试从可观察契约重新建立。

## Review Focus

1. 引号、换行、中文、控制字符及恶意样式路径不能被 eval 执行；菜单说明需可打印。
2. 重复 -C、空 -C、-c 值与未知选项不能造成错误仓库导航或普通 Git 参数损坏。
3. 已消失路径和 Python/Git 失败不能因 process substitution 丢失错误而误 cd。
4. OMZ 菜单的 Tab/反向选择/方向键需真实交互证明；不只检查候选数组。
5. 惰性补全、重复加载、第三方 git 包装及 ble.sh 有无不能破坏普通 Git。

## Task 1: Registered-root navigation

**Files:** Create `dot_config/git-worktree/integration.sh`, `dot_config/git-worktree/worktrees.py`, `tests/test_git_worktree.py`.

**Interfaces:** `__cgw_parse "$@"` 在调用者局部数组 `cgw_prefix` 和局部整数 `cgw_command` 中定位命令；`git()` 仅拦截 worktree cd。`worktrees.py resolve N <N prefix args> <target>` 成功输出一个 NUL 终止的注册路径，失败不输出路径并返回非零；`records N <N prefix args>` 输出重复的 path/hash/label NUL 三元组。

- [x] 建立临时 HOME/Git 仓库的 Python unittest fixture；用 Bash/Zsh 实际 source 目标文件后运行命令。先运行 `python3 -m unittest discover -s tests -p 'test_git_worktree.py' -v`，观察缺少导航实现导致的失败。
- [x] 覆盖以下真实断言并逐组 RED→GREEN：

```python
assert run('git worktree cd "$TARGET" && printf "%s" "$PWD"').stdout == target
assert run('git worktree cd').returncode == 2
assert run('git worktree cd --help').returncode == 0
assert run('git worktree cd "$MAIN/subdir"').returncode != 0
```

- [x] 实现有限前缀 parser、普通命令原样转发、根身份匹配及 builtin cd；使用 `read -r -d ''` 的结果作为路径成功条件，不手动写 PWD/OLDPWD。
- [x] 增加并通过：空格/中文/引号/换行/符号链接、无效/已消失根、cd -、后台调用、三种绕过、Git alias、-c 保持字面参数、重复/空/缺参 -C、未知选项与缺少解析器。
- [x] 增加重复 source、已有 alias/function 冲突保护和普通 Git 不调用 Python 的探测。
- [x] 运行上述完整 unittest，Expected: PASS；提交 `feat(git): add registered worktree navigation`。

## Task 2: Completion adapters and shell startup

**Files:** Create `dot_config/git-worktree/completion.bash`, `dot_config/git-worktree/completion.zsh`; modify `dot_bashrc`, `dot_zshrc.tmpl`; extend `tests/test_git_worktree.py`; create `tests/test_git_worktree_pty.py`.

**Interfaces:** 使用 Task 1 的 `__cgw_parse` 定位补全命令，records 三元组提供插入值和独立显示元数据。Bash 保存/委托原 Git 补全 service；Zsh 保存/委托现有 `_comps[git]`，不初始化新的 completion 系统。ble.sh 的 `ble/cmdinfo/complete:git` 对 cd 路径 yield 独立 description，普通 Git 回到原 service 或 ble progcomp。

- [x] 先写缺少 cd 补全的失败测试，用真实终端输入 `git worktree c<Tab>` 与完整路径前缀；Expected: FAIL（新增子命令/路径尚不可补全）。
- [x] 实现 Bash service 包装，兼容原生 completer 的惰性加载；其他 worktree 子命令仍委托原生。
- [x] 实现 Zsh 的 `_wanted ... compadd -ld`，只注册 cd 候选，保持已有 OMZ 样式与键位。
- [x] 用本机固定 ble.sh 验证接口后实现描述适配；不把说明拼入 COMPREPLY，不全局覆盖用户菜单样式。
- [x] 将加载语句接入现有 shell 启动文件，普通非交互 shell 不自动启用；重复加载幂等，启动依赖缺失时普通 Git 仍可用。
- [x] 运行 `python3 -m unittest discover -s tests -p 'test_git_worktree*.py' -v`；在临时 HOME 的 OMZ 菜单中 Tab、Shift-Tab、方向键选择路径并执行，验证实际 cwd、hash/branch 描述和没有污染 argv。另验多重 -C、原生 remove/move、Bash Readline 及 ble.sh。Expected: PASS；提交 `feat(git): integrate native shell worktree completion`。

## Task 3: Integration acceptance and documentation

**Files:** Create `dot_config/git-worktree/README.md`; update `ARCHITECTURE.md`, `FORCE_CONSTRAIN.md`, `KEY_INFO_REMINDER.md`, design spec/index; complete/archive this plan.

**Interfaces:** 文档记录 Task 1/2 的实际支持范围及加载入口，描述验证命令与依赖退化，不将未测版本当作支持声明。

- [x] 执行 shell/Python 语法、shellcheck、chezmoi source/render 检查；使用临时 destination，不解析真实秘密模板。
- [x] 执行新测试与仓库既有 `bash tests/test-herdr-open.sh`、`bash tests/verify-herdr-config.sh`；平台专属 PowerShell 测试仅在可用平台执行，缺项如实记录。
- [x] 文档写入部署/卸载步骤、冲突和依赖诊断、Bash 描述退化、Git 全局选项边界；更新架构中的 source layout 与依赖。
- [x] fresh-context reviewer 只读比较整个实现分支与批准 spec；修复重要问题，每项以可复现失败→通过证明；没有用户授权的部署副作用。
- [x] 提交验证记录，将计划移至 `docs/exec-plans/completed/`。Expected: 当前功能分支 clean，测试通过，原型与真实 HOME 保持原样。

## Completion evidence — 2026-11-21

- Task 1: `e150ddd` — registered-root navigation with failing-first shell behavior tests.
- Task 2: `35b91a4` — completion/startup integration; expanded acceptance exposed additional edge cases, resolved in `c290352`.
- Final full unittest discovery: 27 tests, no skips, all passed (17.498s); existing Herdr tests, shellcheck, syntax and chezmoi render comparisons passed.
- Independent review findings were reproduced before fixes. Final targeted re-review found no remaining Critical/Important.
- Ruling: use a command round trip for ble.sh readiness, retain native lexical dequoting instead of expression evaluation, preserve one-way late frontend delegation, and observe menu highlighter transitions rather than accepting any final path.
- At the end of development, source was complete and the prototype branch was retained. See the [acceptance record](../../../docs/generated/git-worktree-cd-verification.md) for the subsequent WSL deployment and manual acceptance. See the [migration record](../migration.md) for original task numbers and rebased commits.
