# Spec Index

| Doc | Status | Description |
|-----|--------|-------------|
| [2026-10-25-cnb-lfs-snapshot-backup-design.md](2026-10-25-cnb-lfs-snapshot-backup-design.md) | Implemented | 三个私有镜像，10 分支/11 LFS 对象独立恢复通过；源 remote/LFS 配置保持不变 |
| [2026-10-24-github-cnb-repository-backup-design.md](2026-10-24-github-cnb-repository-backup-design.md) | Implemented | 全局别名已部署；45 个符合原 GitHub-origin 条件的就绪仓库统一 origin/github/cnb-mirror；其他来源及未就绪镜像跳过 |
| [2026-10-17-vscode-system-formats-design.md](2026-10-17-vscode-system-formats-design.md) | Implemented / user-accepted | Nix、CMake、DeviceTree、Kconfig 四类已完成；DeviceTree 剩余界面功能由用户确认验收 |
| [2026-08-17-herdr-wezterm-cli-launcher-design.md](2026-08-17-herdr-wezterm-cli-launcher-design.md) | Current | Herdr 专用 WezTerm、目录级 named session 与 `herdr-open` CLI 启动设计 |
| [2026-10-07-managed-config-command-design.md](2026-10-07-managed-config-command-design.md) | Implemented (topic) | 个人 Zsh 配置编辑入口；18 个登记、reload、fzf 多选及原生补全已验证；尚未合入或部署 |
| [2026-07-23-retire-windows-git-bash-target-design.md](2026-07-23-retire-windows-git-bash-target-design.md) | Current | Windows Git Bash 部署目标退役设计 |
| [2026-07-22-git-bash-performance-profile-design.md](2026-07-22-git-bash-performance-profile-design.md) | Deprecated | 退役前的 Git Bash 低延迟分支设计 |
| [2026-07-20-cross-platform-bash-dotfiles-design.md](2026-07-20-cross-platform-bash-dotfiles-design.md) | Deprecated | 退役前的跨平台 Bash dotfiles 设计 |
