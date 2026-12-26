# 在另一台 Windows 上恢复 Ubuntu WSL 工作环境

2026-12-26 更新。dotfiles 和四个工作区父仓的主仓均在 GitHub 的 `mistcoversmyeyes` 账户下。在目标机打开 Ubuntu，选一个要继续的项目完成一次真实开发任务。**无需先开通入站 SSH。**

## 给接手者

> 请从目标 WSL 的实际状态出发，先只读盘点，说明缺什么、哪些已有内容会受影响。从 dotfiles 推导并补齐日常命令行依赖，以使用体验相近为准，工具版本无需逐一对齐。用 GitHub 父仓恢复我选定的工作区。保留本机独有内容。每完成一步就验证一次，记录手工步骤和失败原因。不要顺带重构配置体系或迁移所有项目。

目标是在少量设备之间切换工作时，能用相近的命令、工具和配置，从明确的项目版本继续。每台机器只取需要的内容。先采用手工步骤，等第二台机器验证后，再决定哪些重复操作值得自动化。

- **环境**由 chezmoi 管理配置，1Password 提供敏感值。配置引用的二进制、运行时和系统依赖需要在目标机逐项确认。独立的 `~/.agents` 仓库另行恢复。
- **工作内容**由各项目自己的 Git 仓库保存。父仓里的 `.gitmodules` 指明来源，gitlink 固定恢复提交。优先从 GitHub 获取，使用 CNB 备份前核对所需提交。
- **设备状态**留给本机。Windows 和 WSL 各有自己的 HOME、工具和认证环境。不要复制整份 HOME、SSH 私钥、known_hosts、登录态、缓存或数据库。工作目录优先放在 WSL 的 Linux 文件系统中。

2026-12-16 首次交接时已核对 32 个直属子模块和 49 个各层引用，并重新克隆四个父仓、抽查部分嵌套检出。这些检查早于主仓迁移。迁移后仍需在目标机验证所选项目能否取回指定提交并完成开发任务。[上次恢复实录](history/2026-12-17-laptop-mechrevo-wsl-recovery.md)中的旧远端仅供追溯。

## 1. 先看目标机已有的内容

在 Windows PowerShell 用 `wsl.exe -l -v` 确认发行版与 WSL 版本，进入目标 Ubuntu。以下命令在刚克隆的 dotfiles 根目录运行。

```bash
id -un
printf 'HOME=%s  SHELL=%s  distro=%s\n' "$HOME" "$SHELL" "$WSL_DISTRO_NAME"
cat /etc/os-release
df -h "$HOME"
git status -sb
git worktree list
for cmd in git chezmoi op ssh zsh tmux nvim; do
  command -v "$cmd" || echo "缺少 $cmd"
done
ls -A "$HOME"
```

检查旧名称、同名目录、软链接和隐藏目录。已有半同步工作区时，在父仓和要使用的子仓中分别执行以下检查。远端地址、文件名和凭据相关输出只在本机查看。

```bash
git status -sb --ignore-submodules=none
git remote -v
git branch -vv
git worktree list
git stash list
git submodule status --recursive
```

核对未跟踪、被忽略但有价值的文件、本地独有提交和额外 worktree。先留存独有内容并验证副本能读取。来源不同或历史分叉时，另选空目录取回云端版本，对照后再整合。避免在旧目录上批量执行 reset、clean、强制 checkout 或递归更新。

## 2. 先恢复能工作的终端

1. 用 `chezmoi source-path` 对照 `git rev-parse --show-toplevel`。普通 clone 可以直接阅读本文。如果路径不同，先检查现有 source 的分支和改动。临时使用这份 clone 时，在仓库根目录执行 `src=$(git rev-parse --show-toplevel)`，后续显式传入 `--source "$src"`。
2. 以日常 shell 的启动文件为线索补齐依赖。检查 Git、chezmoi、1Password CLI、Zsh、tmux 以及所选编辑器和项目工具链的实际路径和版本。使用 Zsh 时检查 `~/.oh-my-zsh/oh-my-zsh.sh`。仓库的[外部依赖声明](../../.chezmoiexternal.toml.tmpl)包含插件和主题，Oh My Zsh 主体需单独准备。
3. 在 WSL 内运行 `op account list`，再核实模板所需字段可读。缺少登录或字段时暂停依赖它们的目标。私下查看 diff，避免将渲染结果写入公开记录。遵守[部署边界](../../FORCE_CONSTRAIN.md)，保留主机专属配置。
4. 用 `git ls-remote --get-url work:mistcoversmyeyes/dotfiles.git` 检查本机的 `work:` 映射，并审阅 [Git URL 别名配置](../../dot_config/git/url-aliases.gitconfig)。如果模板或本机仍指向旧平台，先跳过该配置，直接使用下文的 GitHub 地址。
5. 只对确认过的目标执行 apply。以下以 Zsh 为例，每一步单独执行，先备份已有配置并审阅差异。

```bash
src=$(git rev-parse --show-toplevel)
chezmoi --source "$src" diff --use-builtin-diff --no-pager "$HOME/.zshrc"
```

确认后执行 `chezmoi --source "$src" apply "$HOME/.zshrc"`，再运行同一条 diff。新开日常终端，检查启动错误、PATH、命令补全、Git 身份、编辑器和 tmux。通过 `zsh -lic 'command -v git; command -v op'` 复查登录环境。记录缺失工具的安装方式，避免把一次成功渲染当作环境已经可用。

## 3. 按需恢复工作区

下表为 2026-12-26 核对的 GitHub 快照。恢复时以远端当前版本为准，无需回退到表中提交。

| 本地目录 | GitHub 父仓 | 用途 | main 快照 | 直属数 |
|---|---|---|---|---:|
| `~/project_ongoing` | `ProjectOnGoing` | 在做的项目，也收纳暂时无法明确分类的项目 | `48dcfa3` | 6 |
| `~/project_archive` | `project_archive` | 暂停、结束或留作参考的项目 | `fb38b12` | 9 |
| `~/self_study` | `self_study` | 课程、作业、实验与自学资料 | `93f7dc8` | 15 |
| `~/self_host` | `self_host` | 自托管服务与部署配置 | `0778142` | 2 |

在 WSL 中核实 GitHub 主机身份和私有仓库读取权限。以下以活动项目为例，其余工作区按表替换仓库名和目录名。目标路径不存在或已确认是普通空目录时可以克隆。Git 会拒绝克隆到非空目录，遇到已有内容先回到第 1 节。

```bash
repo=git@github.com:mistcoversmyeyes/ProjectOnGoing.git
dest="$HOME/project_ongoing"
git ls-remote --exit-code "$repo" refs/heads/main &&
  test ! -L "$dest" &&
  git clone "$repo" "$dest"
```

若 GitHub SSH 暂时不可用，且 WSL 内的 GitHub CLI 已登录并有仓库读取权限，可改用下面的 HTTPS 命令。凭据助手仅对本次克隆生效。子模块仍使用各自的 URL，初始化前另行检查访问权限。

```bash
dest="$HOME/project_ongoing"
test ! -L "$dest" &&
  git -c credential.helper= -c 'credential.helper=!gh auth git-credential' clone \
    https://github.com/mistcoversmyeyes/ProjectOnGoing.git "$dest"
```

在确认来源正确的父仓中，用 `git config -f .gitmodules --get-regexp '\.path$'` 查看可选路径。首次只检出所需项目。已存在的子仓先完成第 1 节检查。以下命令在父仓根目录运行，将示例路径替换为列表中的实际路径。

```bash
project='替换为实际路径'
git submodule update --init -- "$project"
git rev-parse "HEAD:$project"
git -C "$project" rev-parse HEAD
git -C "$project" submodule status --recursive
```

两个提交应相同。若该路径是分类仓，进入其中再选下一级。需要整个子树且确认没有本地工作时，可对该路径使用 `git submodule update --init --recursive -- "$project"`。遇到权限或缺失提交，记录失败层级、来源与所需 SHA，单独处理。不要用 `--remote` 跳过固定版本。自托管服务的数据、秘密和启动状态另行核实。

## 4. 用一次跨机接续验收

- [ ] 新开 Ubuntu 终端，确认 shell 和常用工具可用，Git 能读取所需私有仓库。若实际使用 VS Code Remote WSL、tmux 或其他入口，在该入口再测一次。
- [ ] 打开一个真实项目，核对目标提交和工作分支。子模块常处于 detached HEAD，编辑前切换到预期分支或从确认的基线创建工作分支。完成一次项目原有的构建、测试或预览，写下命令与结果。
- [ ] 需要交接新进度时，先提交并推送子仓，再由内向外逐层提交并推送选定路径的指针。另一台机器仅在来源正确、工作已保存且可快进时更新父仓，再按记录恢复相应子模块。核对双方 SHA。
- [ ] 重开终端，复查配置 diff、仓库状态和旧文件。明确哪些变化是预期的。未提交内容、stash、额外 worktree 和仅本地存档不会由父仓自动恢复。

如需远程登录，再单独检查 WSL 的 sshd、网络模式和 Windows 入站规则。预期 WSL 端口为 `2222`。此前从源机连接超时，尚未确认目标机服务状态。保留本地控制台，核验新机主机指纹后再测试密钥登录。

将实际用到的步骤整理成 SOP，区分全新安装与已有工作区两条路径。每项记录「前置条件、实际命令、预期结果、实测结果、剩余手工项」。只公开去敏后的结论。长期自动化需求见 [DEV-08](../dev-tools-optimize/issues/08-cross-machine-dev-env-recovery.md)。

本机增量恢复案例见 [Ubuntu 22.04 WSL 实录](history/2026-12-26-ubuntu-2204.md)。

四个工作区的批量检出、排除策略与工具验证见 [2026-12-27 工作区恢复](history/2026-12-27-workspaces.md)。
