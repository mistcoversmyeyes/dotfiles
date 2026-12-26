# `laptop-mechrevo-wsl` 环境恢复实录、经验调整与跨会话交接

- **初稿记录**：2026-12-17（`laptop-mechrevo-wsl` 实机恢复当天）
- **修订定稿**：2026-12-19 15:11 +08:00
- **对应交接基线**：[handoff.md](../handoff.md) · **长期工单**：[DEV-08](../../dev-tools-optimize/issues/08-cross-machine-dev-env-recovery.md)
- **说明**：当前机器实时状态（已装软件、服务运行态、已检出子模块等）可直接 SSH 到本机查看，本文只保留 **SSH 看不到** 的会话决策、已消失的排障现场、经验教训与面向 SOP 的调整建议。所有敏感信息均已脱敏；动手前请核实当前分支与工作树状态。

> 2026-12-26 更新：主仓已迁至 GitHub。下文的 GitLab 地址、命名空间和认证方式记录当时的操作。新机器请按[当前交接文档](../handoff.md#3-按需恢复工作区)选择仓库。

---

## 一、本会话关键决策与长期约定（SSH 无法直接获知）

1. **dotfiles 源仓与远端约定**：
   - 本机原 `~/.local/share/chezmoi` 曾指向旧 GitHub 源（52 条本地旧历史），本轮已重置并对齐 GitLab `origin/main`（`bf05cba`）。
   - GitLab 远端路径首段 namespace 确为 `mistcoversmyeys`（与后段 `mistcoversmyeyes` 少一个 `e`），已向用户确认非拼写错误，勿擅自改写。
2. **旧工作区与本机旧配置的取舍**：
   - 原 `~/project_ongoing`（旧 GitHub 源，曾领先 1 个未推送提交 `8a43b77 chore(submodules): remove claude-code-source` 及 `OpenClaw` 指针改动）与断链的 `~/project_archive`，已按用户决策**完全覆盖重建**，不再保留旧副本；`~/SCUT` 明确保留。
   - 原 `~/.ssh/config`（含本机旧 `aliyun-lab`、`Mcp-Server-SelfHost` Host）按用户要求直接以仓库版本覆盖，旧文件备份为 `~/.ssh/config.bak`（去留待定）。
   - 未跟踪文件 `dot_oh-my-zsh/custom/completions/_git-lfs` 为重置前即存在的本地遗留，刻意未混入文档提交，待后续单独确认归属。
3. **用户显式工作流偏好**：
   - **0-CV 单入口脚本**：凡涉及 `sudo` 或人工交互的步骤，必须打包为单个幂等脚本由用户一条命令执行，不提供多段复制粘贴命令。
   - **1Password CLI 探测口径**：**以后默认使用 `op account list` 探测** 1Password CLI 桌面集成状态，不使用 `op whoami`。
   - **子模块初始化策略**：小仓库全部初始化，大仓库与外部仓显式提供体积清单让用户挑选（不自动全量递归）。
   - **本机命名与端口**：Herdr machine 命名为 `laptop-mechrevo-wsl`，SSH 端口参照 `laptop-rog-wsl` 统一使用 `2222`。

---

## 二、实战验证的恢复顺序与流程调整建议（供修订 `handoff.md` / SOP）

本轮从“已有半同步 WSL + 全新 Windows Herdr”起点推进，验证出更顺滑的依赖顺序：

```text
Stage 0: 对齐 dotfiles 源仓 (origin/main)
  └─▶ Stage 1: 完整终端模拟器闭环（Windows Herdr + WSL 接入 + 1Password CLI/SSH Agent）
        └─▶ Stage 2: dotfiles 分层 apply（先非敏感，后敏感模板）+ WSL CLI 工具与 env var 补齐
              └─▶ Stage 3: 父仓覆盖克隆 + 按体积分层初始化子模块 + 项目级工具链与 HOME 清理
                    └─▶ Stage 4: 真实项目构建/测试与跨机回传验收
```

建议对 [handoff.md](../handoff.md) 做以下 6 项调整：

1. **明确 Herdr 接入分工（`--via wsl.exe` vs `sshd:2222`）**：
   - 本轮先跑通 `sshd:2222` SSH Host，随后用户实测发现纯 SSH 入口缺少 WSL 启动环境（`WSL_INTEROP`、代理与 Windows PATH），最终改用 `--via wsl.exe` + `systemctl --user import-environment`。
   - 完整步骤与回退方案见 [2026-12-17-wsl-machine.md](../../herdr-app/history/2026-12-17-wsl-machine.md)（不在此重复）。
   - **分工结论**：本机 Windows Herdr 日常接入优先 `--via wsl.exe`；`sshd:2222` 保留为跨机远程 SSH 入口。
2. **交接前增加子模块 gitlink 与远端活跃分支核对**（见第三节“关键问题 1”）。
3. **人机交互步骤改为单一入口 0-CV 幂等脚本**（含 `EUID != 0` 保护、显式 D-Bus 环境变量、已就绪项自动跳过、脱敏验收）。
4. **dotfiles 按「非敏感 → 敏感」两批 apply**：全仓仅 `dot_oh-my-zsh/custom/config/private_config.zsh.tmpl` 与 `dot_config/opencode/private_opencode.json.tmpl` 依赖 `onepasswordRead`，其余 WSL 与 Windows 配置无需等待 1Password 就绪即可先行审 diff 并部署。
5. **子模块先查远端体积再分层初始化**：用 `GITLAB_TOKEN` / GitHub API 先拉取各子模块体积，小仓并发初始化，大仓列清单勾选。
6. **用户态工具链安装器一律 `--no-modify-path`**：`uv`、`rustup` 等避免改写受管 shell 配置，复用 dotfiles 已有 `PATH` 与 `~/.cargo/env`。

---

## 三、已消失的排障现场与实测踩坑

### 关键问题 1：父仓 gitlink 与 worktree / 远端活跃分支脱节（`DragonOS` 案例）
- **现象**：恢复 `DragonOSDev/DragonOS` 后检出 2026-06-11 的 `07bb11f5`，第一眼像漏提交。
- **已查明根因**：源机日常在独立 `git worktree` / 特性分支开发，主工作树停留在旧提交；12-16 建父仓基线 `dd61c66` 时直接记录了主工作树 `HEAD`。实际最新代码全在 GitLab 远端分支（`origin/master` 领先 424 个提交、`origin/integration/lmbench` 等在 10-31），**并非代码丢失**。
- **流程改进**：源机交接前对每个子模块对比 `HEAD` 与 `origin/HEAD` 及最近活跃远端分支；目标机开工前先用 `git for-each-ref --sort=-committerdate refs/remotes/` 核对分支再切出工作分支。

### 1. 1Password 服务与 CLI 桌面集成
- **`1password.service` 报 `203/EXEC`**：WSL 未装官方 Linux `1password` apt 包（`/opt/1Password/1password` 缺失）。
- **`op` 报 `connecting to desktop app: read: connection reset`**（现场已清理，易复发于旧机）：旧版手工下载的 `~/.local/bin/op` 缺少 `setgid onepassword-cli` 且在 `PATH` 中遮蔽 `/usr/bin/op`。必须装官方 `1password-cli` apt 包并删除 `~/.local/bin/op`。
- **CLI 探测**：桌面集成下 `op whoami` 不触发弹窗且返回 `account is not signed in`，统一改用 `op account list`。
- **`systemctl --user` 报 `Failed to connect to bus: No medium found`**：非 login shell 或脚本前误加 `sudo` 导致缺环境变量；自动化脚本必须显式导出 `XDG_RUNTIME_DIR="/run/user/$(id -u)"` 与 `DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"` 并禁止 root 运行整脚本。

### 2. WSL `sshd`（2222）与 Herdr `gg` 运行态
- **Ubuntu 24.04 `ssh.socket` 坑**：默认 `ssh.socket` 固定占 22 端口，忽略 `/etc/ssh/sshd_config.d/*.conf` 的 `Port 2222`；且首次装完 `openssh-server` 跑 `sshd -t` 会因缺 `/run/sshd` 失败。解法：`sudo install -d -m 0755 /run/sshd` → `sudo sshd -t` → `sudo systemctl disable --now ssh.socket` → `sudo systemctl enable --now ssh.service`。
- **`gg` 报 `herdr-app.sock` `os error 10061`**：本轮已实测确认 `gg` 的 WSL 脚本与 Windows `git-graph` / `git-graph-shell` mods 可 100% 从 dotfiles 还原且 `herdr-app check` 全通过；`10061` 纯属休眠唤醒或实例切换导致的 stale socket，重开 Herdr App 窗口即可重建（`herdr-core` 保活终端）。

### 3. `chezmoi` 跨 WSL / Windows 应用边界
- **`chezmoi apply --verbose` 阻塞**：`chezmoi.toml` 配了 `diff.command = "code --wait --diff -n"`，`--verbose` 会逐文件拉起 VS Code 等待关闭。批量 apply 勿加 `--verbose`，审 diff 显式加 `--use-builtin-diff`。
- **禁止整 HOME 裸跑 `chezmoi apply`**：仓库根 `docs/`、`tests/`、`*.md` 未在 `.chezmoiignore` 中排除，必须显式传入目标路径。
- **Windows 侧定向 apply**：`winget install twpayne.chezmoi` 后可用 `--source '\\wsl.localhost\Ubuntu\home\yuming\.local\share\chezmoi'` 复用 WSL 单一源仓，定向对 `C:\Users\Yuming\.config\herdr-app\*` 执行 `diff` / `apply --parent-dirs` / `verify`。
- **权限位 diff 噪音**：WSL 默认 umask 下，`chezmoi diff` 对 `.bashrc`/`.profile`/`.zshrc`/`.cargo/config.toml` 会报 `100644` vs `100664` 纯权限差异，审 diff 时需与内容改动区分。

### 4. Rust 工具链与 `~/.agents`
- **Rust**：走 `rsproxy.cn` 镜像 + `rustup-init --no-modify-path` 恢复 `stable`（含 `rust-src`/`rust-analyzer`），保持 `~/.cargo/config.toml`（`rsproxy-sparse`）零改动；项目特定 nightly（`DragonOS` / `DADK` / `asterinas`）交由各仓 `rust-toolchain.toml` 按需拉取。
- **`~/.agents`**：`git pull --ff-only` 后若新增子模块（如 `plugins/harness-forge`），需补跑 `git submodule update --init --recursive`，否则 `skills/` 软链悬空。

---

## 四、下个会话待推进事项（流程与决策，非机器快照）

1. **文档与 SOP 调整**：按本文第二节修订 [handoff.md](../handoff.md) 或沉淀为可复用 SOP，并更新 [DEV-08](../../dev-tools-optimize/issues/08-cross-machine-dev-env-recovery.md) 的设计边界。
2. **闭环验收**：完成 [handoff.md](../handoff.md) 第 4 节的实机验收（重开 Herdr 窗口验 `gg` + 选一个真实项目完成构建/测试与“子仓→父仓”回传闭环）。
3. **遗留确认**：决定 `dot_oh-my-zsh/custom/completions/_git-lfs` 与 `~/.ssh/config.bak` 的去留；按开工项目补齐剩余工具链（具体缺失项直接 SSH 探测即可）。

### Suggested Skills
- `mattpocock-skills:productivity:writing-for-agents`：修订 `.scratch/wsl-workspace-recovery/handoff.md` 或撰写正式 SOP 时使用。
- `mattpocock-skills:engineering:code-review`：合入 `main` 前按仓库 Standards 与 Spec 核对。
- 仓库约束：`docs/constraints/BRANCHING.md`、`docs/constraints/COMMIT.md`、`docs/agents/issue-tracker.md`。
