# git worktree cd

Linux Server / WSL 的交互式 Bash、Zsh 集成。一次加载后：

```sh
git worktree cd /absolute/path/to/worktree
git -C /path/to/repo worktree cd ../another-worktree
git worktree cd --help
```

目标必须是所选仓库已注册、存在且非 bare 的 worktree 根目录，包含 main 和 detached worktree。相对路径以 Git 的有效 `-C` 位置解释；指向根目录的符号链接按物理身份匹配，最终进入 Git 登记的路径。子目录、分支简称和任意其他目录不会被当作导航目标。

执行的是当前 shell 的 `builtin cd`：`&& pwd` 立即看到目标，`cd -` 可以返回。无参数/参数数量错误返回 2，显式帮助返回 0；验证或 cd 失败返回非零，cwd / OLDPWD 保持原样。

## 补全

输入 `git worktree cd ` 后按 Tab，插入完整路径。菜单额外显示 9 位 commit hash、`[branch]` 或 `(detached HEAD)`；说明文字不进入命令参数。

- **Zsh + OMZ**：沿用现有 compinit、菜单样式、Tab、Shift-Tab 和方向键，保留高亮菜单选择。模块只提供候选与描述，不重初始化 completion 或改键位。
- **Bash + ble.sh**：使用现有菜单的独立候选数据和显示文本；不全局改变菜单样式，也不更换行编辑器。
- **普通 Bash Readline**：提供路径补全，不提供独立说明栏。需要系统 Git completion 或现有 function completer；没有可用原生补全时，导航命令仍可用。
- `remove`、`move` 等命令继续由原生 completer 处理。已知本机原生 Bash helper 对带空格路径插入未转义空格；本模块没有顺手修改该上游行为，执行前仍需检查参数。

导航前缀支持 `-C <dir>`、`-c <key=value>`、`-p` / `--paginate`、`-P` / `--no-pager`。重复相对 -C 与空 -C 均支持。补全支持带引号的字面 -C 路径，使用各 shell 的原生去引号操作，不执行命令替换或复制完整 shell 表达式求值；对 -C 中变量/表达式的补全不作承诺，实际执行仍遵循 shell 的正常参数展开。

未知全局前缀直接交给原生 Git，因此该写法不会启用 cd 扩展。`--git-dir`、`--work-tree` 等选项用于普通 Git 时保持原样。Git 本身不接受 `-Cdir`、`-ckey=value`，本模块也不增加这些写法。

## 接入与人工部署

`~/.config/git-worktree/` 中的 `integration.sh` 安装有限分派的 git function，Python 标准库脚本负责 NUL 格式记录与路径验证；另两个文件提供 shell 补全。

仓库的 `.bashrc` 在最终 ble-attach 之前加载模块，避免过早进入行编辑器。`.zshrc` 在 OMZ 与用户配置之后加载模块。Bash 的原生 Git completion 保留惰性加载；Zsh 使用已有 completion 服务。重复加载不会叠加 wrapper。

从功能 worktree 部署时，先人工检查仅这些目标的 diff，再按已授权范围 apply：

```sh
chezmoi --source /path/to/chezmoi diff ~/.config/git-worktree ~/.bashrc ~/.zshrc
```

apply 完成后开启新 shell。仓库 Bash 启动文件有重复加载保护，仅 source 已加载的 `.bashrc` 不保证激活新增配置。卸载时先从 source 移除两个启动入口，人工检查 diff/apply 后开启新 shell，即不再加载功能。从 source 删除普通文件不保证移除已部署副本；目标模块目录的清理需单独人工确认。

本功能的开发与验收不会自动 apply 到真实 HOME，也不会 merge/push。

## 诊断与绕过

- Python 3 或解析脚本不可用：普通 Git 仍可用，新增导航报告不可用。
- 已有 git alias/function：不静默覆盖；启动时报告 conflict。先在 source 中决定如何整合已有包装。
- 不支持的 Bash completer 注册（例如外部 `complete -C`）：保留原注册，报告无法包装；导航仍可用。
- 普通 Git 命令不启动 Python，不枚举 worktree，也不复制 Git alias 展开逻辑。
- `command git ...`、`env git ...` 或绝对 Git 路径绕过 function。`git worktree cd` 是 shell 集成，因此绕过后收到原生 Git 的未知子命令错误是正常行为。

## 验证

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_git_worktree*.py' -v
shellcheck -s bash dot_config/git-worktree/integration.sh dot_config/git-worktree/completion.bash
```

行为测试使用真实 Git、临时 HOME 和独立临时仓库。PTY 验收使用现场已有的 pexpect、OMZ 和固定 ble.sh；缺少这些可选验收依赖时会明确 skip，不声称已经验证其 UI。默认读取当前用户的 OMZ / ble.sh，也可用 `CGW_TEST_OMZ`、`CGW_TEST_BLE` 指定位置。可设置 `CGW_TEST_ARTIFACTS` 指向已存在的临时目录保存终端记录。

已验证的 shell/Git/ble.sh 版本及最终结果见[验收记录](../../docs/generated/git-worktree-cd-verification.md)。本地原型与证据继续保留在 `prototype/git-worktree-cd` 分支。
