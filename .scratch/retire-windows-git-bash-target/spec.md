# Windows Git Bash 部署目标退役设计

Spec status: Partially superseded

2026-11-09：用户决定[全面放开 Windows apply](../windows-apply/spec.md)。下文关于“Windows 不再是部署目标”“禁止 apply”和“Windows target 为零”的结论已被取代；Git Bash 交互美化配置退役及原远端操作记录继续保留。下文是原设计记录，不要求撤销已完成的远端退役。

Source: `docs/specs/2026-07-23-retire-windows-git-bash-target-design.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

## 背景

本仓库曾尝试用同一份 Bash 配置覆盖 Linux/WSL 与 Windows Git Bash。实际使用表明，Git for Windows 的 MSYS 进程启动与文件系统访问成本会放大补全、语法高亮和 prompt 渲染延迟。即使设置专用低延迟分支，Windows 端仍需要持续维护平台判断与功能降级，不符合 Windows 低频使用场景的投入收益。

因此，本仓库彻底停止支持 Windows Git Bash，将部署目标收缩为 Linux Server 与 WSL。

## 目标

1. Windows 不再是 chezmoi 部署目标，Windows 数据上下文不产生任何 target。
2. 共享 Bash 配置只面向 Linux Server 与 WSL，不再包含 MSYS/Git for Windows 兼容分支。
3. `laptop-rog` 保留 Git Bash 作为 Windows OpenSSH 默认 shell，但使用 Git for Windows 原生交互体验，不再加载本仓库部署的 Bash 美化配置。
4. 历史跨平台设计文档继续保留，但明确标记为已废弃，避免被误认为当前架构。

## 非目标

- 不再优化、测试或修复 Windows Git Bash 的 prompt、补全、语法高亮、inline history suggestion、fzf 或 ble.sh。
- 不为 Windows 建立另一套 dotfiles、模板或安装脚本。
- 不恢复 PowerShell 为 `laptop-rog` 的 OpenSSH 默认 shell。
- 不删除 Git for Windows、chezmoi 程序或远端 chezmoi source。
- 不改变 Linux Server / WSL 当前 Bash 交互功能。

## 仓库变更

### 支持边界

`AGENTS.md` 将支持范围声明为 Linux Server / WSL。Windows 明确为不受支持且不允许 apply 的平台。

### Windows target

`.chezmoiignore` 在 Windows 数据上下文中忽略全部文件，不再保留 `.bashrc`、`.config/bash/**` 或 Oh My Posh 主题 allowlist。

`.chezmoiexternal.toml.tmpl` 继续只在非 Windows 平台解析外部依赖，因此 Windows 不下载 ble.sh、Oh My Zsh 或其他 externals。

### Linux Bash 配置

`dot_bashrc` 删除：

- Windows OpenSSH 的 `LANG=C.UTF-8` 初始化；
- `/mingw64/...` Git completion 探测；
- Git Bash 静态 prompt 分支；
- MSYS filename highlighting 降级；
- MSYS command face fallback；
- 跳过 Oh My Posh 的 MSYS 条件。

删除后，配置直接表达 Linux Server / WSL 行为，不保留休眠的 Windows 兼容代码。

### 历史文档

以下文档在开头增加“已废弃”说明，并指向本设计：

- `.scratch/cross-platform-bash-dotfiles/spec.md`
- `.scratch/git-bash-performance-profile/spec.md`
- `.scratch/cross-platform-bash-dotfiles/history/2026-07-21-cross-platform-bash-dotfiles.md`

历史文档不删除，以保留方案演进与远端操作记录。

## 远端退役

对 `laptop-rog` 执行以下边界明确的操作：

1. 直接删除 Git Bash HOME 中的 `~/.bashrc` 与 `~/.config/bash`，不创建备份，使新 SSH 会话不再加载 ble.sh、补全、fzf 集成或自定义 prompt。
2. 仅当本仓库部署的 Oh My Posh 主题没有被 PowerShell 或其他 shell 引用时才删除；存在共享引用时保留，避免误伤非 Bash 配置。
3. 不修改现有 `.bash_profile`；它在找不到 `.bashrc` 时应保持静默。
4. 不修改 Windows OpenSSH `DefaultShell`，新 SSH 会话仍进入 Git Bash。
5. 保留远端 chezmoi source，仅停止后续 Windows apply；避免进行无关的破坏性清理。

## 验证

### 仓库与 WSL

- `bash -n dot_bashrc` 通过。
- 仓库除历史文档与工具自身生成的 platform completion 数据外，不再包含 Git Bash/MSYS 支持逻辑。
- Windows chezmoi 数据上下文的 managed target 数为零。
- WSL 新交互 Bash 能加载现有 ble.sh、History-only 灰色 suggestion、Alt+L、completion 与 Oh My Posh。

### laptop-rog

- 新建 SSH 会话仍进入 Git Bash。
- prompt 为 Git for Windows 原生 prompt，不加载 Oh My Posh 或 ble.sh。
- `~/.bashrc` 与 `~/.config/bash` 不再是 live 配置。
- `ssh laptop-rog 'printf ok'` 只输出 `ok`。
- `~/.bashrc` 与 `~/.config/bash` 未建立备份，不能从远端备份目录恢复。

## 回滚

仓库变更可以通过对应 Git 提交回滚。远端配置按用户要求直接删除且不建立备份；如需恢复，只能重新从旧提交部署。OpenSSH 默认 shell 未变化，无需回滚注册表。
