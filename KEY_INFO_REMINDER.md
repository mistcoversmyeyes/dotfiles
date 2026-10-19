# Key Info

## Current Decisions

- Windows Git Bash 已于 2026-07-23 退役；历史方案见 [docs/specs/index.md](docs/specs/index.md) 和 completed plans。
- 当前仓库是 dotfiles 的唯一版本化 source of truth；目标 HOME 不是独立维护副本。

## Apply Preconditions

- 需要 `op` 可用且已登录 1Password；缺少模板字段时应停止。
- apply 前审查 `chezmoi diff`。
- Neovim 插件在首次启动时由现有 LazyVim bootstrap 安装。

## Maintained Generated Assets

- Bash completion 的生成命令和版本记录在 `dot_config/bash/completions/README.md`。
- `dot_config/oh-my-posh/powerlevel10k_modern.omp.json` 是仓库管理的主题文件。

## VS Code 格式配置

- `vscode-system-editing-setup install` 显式安装 CMake/Kconfig 后端，`configure` 定点写入其设置和 CMakeLists.txt 精确关联；独立设备树客户端固定 0.14.2，另用 `configure-devicetree` 配置；旧通用客户端设备树 manifest 被拒绝，历史备份仍可回滚。不会随 apply／打开文件自动安装。
- 配置目标是当前 WSL Remote Machine，其他 Profile 也可读取；cmake／kconfig 使用通用客户端，设备树使用独立客户端及 devicetree 语言 ID（含 C/C++/YAML 触发）；原 dts snippets 需扩充 scope。Nix、Shuck、*.asm 与 *.txt 关联保留，新增已批准的 CMakeLists.txt 精确例外。
- 私有备份在 `~/.local/state/vscode-system-editing/backups/`；回滚使用输出的精确备份目录，不能整份覆盖之后修改的 settings。
