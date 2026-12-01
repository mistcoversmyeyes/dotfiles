# Architecture Map

## System Overview

```text
Git repository (chezmoi source)
├── non-sensitive source files ───────────────┐
├── 1Password-backed templates ── op ─────────┤
└── external declarations ────────────────────┤
                                              ▼
                                       chezmoi apply
                                              │
                                              ▼
                                  Linux Server / WSL / Windows HOME
```

本仓库以 chezmoi source 作为 dotfiles 的唯一版本化来源。

目标文件不作为反向 source of truth；变更应回到本仓库的 source-state。

## Source Layout

```text
dot_* / private_dot_*   chezmoi source-state 文件与目录
dot_config/             XDG 配置的 source-state
  git-worktree/         Bash/Zsh 导航分派、Python 根目录解析与补全适配
dot_oh-my-zsh/          Oh My Zsh 自定义配置与 completion
.scratch/               版本化工作规格、工单、可选计划与历史证据
docs/agents/            工单、triage 与领域文档消费规则
docs/                   仓库约束、参考资料与生成报告
scripts/                一次性仓库维护工具，不部署到 HOME
.chezmoiignore          平台 target 边界
.chezmoiexternal.toml.tmpl
                        非 Windows 平台的固定外部资源
```

Windows apply 与 Linux Server / WSL 同属可用部署流程，不再将 Windows target 整体清空。平台条件按配置表达；当前 Herdr App 配置仅管理 Windows，shell 外部依赖仍仅用于非 Windows 平台。开放部署能力不表示已有 Linux 配置已经过 Windows 兼容性验收。

`.scratch/` 的隐藏目录由 chezmoi 自动忽略，`docs/agents/` 由 `.chezmoiignore` 显式排除；两者用于仓库协作，不进入 HOME target。工作入口见 [.scratch/index.md](.scratch/index.md)。

## Cross-Cutting Constraints

仓库级强约束见 [FORCE_CONSTRAIN.md](FORCE_CONSTRAIN.md)。

## External Dependency Boundaries

- 1Password CLI (`op`)：在 apply 时提供模板所需敏感字段；缺少 item 或 field 时应失败。
- `.chezmoiexternal.toml.tmpl`：仅非 Windows 平台解析外部资源。
- Git remote：在机器之间同步 chezmoi source，不承载运行时认证状态。
- `git worktree cd`：交互式 shell function 在当前 shell 执行 builtin cd；Python 3 标准库读取 Git 的 NUL 机器格式，仅接受注册的根目录。普通 Git 原样转交，不启动 Python。
- worktree 补全：Zsh 复用已有 OMZ completion 菜单；Bash 复用原生 Git completion，有 ble.sh 时显示独立描述，普通 Readline 退化为路径候选。

## Config & Startup

`chezmoi init` 获取 source。Neovim 插件由现有 LazyVim bootstrap 在首次启动时安装，不在 `chezmoi apply` 中安装。

## Herdr App extensions

Windows 的个人 GitGraph 扩展按定制版本维护，以源码和 Git 历史为准，并以固定文件纳入 `dot_config/herdr-app/mods/git-graph/`，个人布局为 `layouts/git-campbell.json` 及预览；来源和文件指纹在 `.scratch/herdr-app-gitgraph/upstream.json`。不引入浮动下载或运行时 npm 依赖；Linux / WSL 继续忽略 App 配置，运行状态不纳管。部署、更新与卸载见 [GitGraph 维护](docs/references/herdr-gitgraph-maintenance.md)。

GitGraph 的路径与键盘浏览回归位于 `tests/herdr-gitgraph-paths.test.mjs`、`tests/herdr-gitgraph-keyboard.test.mjs`，通过真实 Git 读验证文件与 diff；键盘测试仅替换 Herdr / GPUI 宿主 API。两者由 `.chezmoiignore` 精确排除，只从仓库运行，不部署到 HOME。

GitGraph block 通过 `content.props.theme` 单独引用 `themes/vscode-dark-modern.json`；mod 只为图、列表和详情选择独立调色板。layout、终端和侧栏保留原主题；固定来源见 `.scratch/herdr-app-gitgraph/dark-modern-source.json`，本地改动与历史适配补丁见 upstream.json。mod 通过 focusable / nextCommand 接入宿主 pane.go 方向导航，沿用现有 Alt＋方向键绑定。

## Git URL Aliases

`dot_gitconfig` includes `~/.config/git/url-aliases.gitconfig`, sourced from `dot_config/git/url-aliases.gitconfig`. Fixed `github:`, `cnb:` and `cnb-mirror:` prefixes identify platform and mirror addresses; `work:owner/repo` selects the active work platform. Eligible repositories with an original GitHub origin use local remotes `origin` / `github` / `cnb-mirror`, each with its matching fetch/tracking namespace. Work branches track origin. Repositories without an original GitHub origin are not automatically normalized; unrelated upstream/platform remotes are preserved. Raw platform URLs and credentials are not rewritten.

Move the single `work:` mapping between the CNB mirror and GitHub blocks in the chezmoi source, then selectively apply the alias file. Current mirrors preserve the original owner/repo under `mistcoversmyeys/github.com/`; CNB native projects use the fixed `cnb:` prefix. Global configuration resolves addresses; per-repository push combinations are separate and deferred. No owner-specific or repository-local transition rules are retained.

`scripts/cnb_snapshot_backup.py` is a one-shot migration utility with real-Git tests. `.chezmoiignore` excludes it and its dedicated test from HOME targets; private audit/config backups remain under the Git common directory, outside source-state.

## VS Code 系统开发格式

`dot_config/vscode-system-editing/` 保存固定后端声明、定点设置合并及项目示例；`dot_local/bin/executable_vscode-system-editing-setup` 是 WSL 显式入口。chezmoi 只部署这些文件，不在 apply／编辑器开窗时安装依赖或启动后端。install 安装公开固定包，configure 定点合并 WSL Remote Machine 设置，rollback 只恢复受管键。私有备份与运行状态留在本机，不进入 source。当前交付 Nix/CMake/Kconfig；设备树使用官方独立客户端，configure-devicetree 定点迁移语言关联/编辑选项，接受 C/C++/YAML 连带触发；设计见 [格式接入规格](.scratch/vscode-system-formats/spec.md)。

## Configuration Editing Commands

`config <tool>` 是本仓库管理的 Zsh function，使用独立登记表定位受管理文件并调用 `chezmoi edit` 编辑源状态。
登记表位于 `~/.config/config-edit/registry.zsh`；Zsh 初始化时读取，普通工具查询使用内存快照，
`config reload` 或重新 source `.zshrc` 刷新，失败保留旧快照。
单候选直接编辑，多候选通过 fzf 多选；原生参数按数组完整转交，参数补全调用 `chezmoi __complete edit`。
原有 SSH/Zsh 程序保持原样，`zshrc` 也编辑 chezmoi 源文件。运行时不查询秘密，不维护 chezmoi 选项清单。

加载链为 `.zshrc → config.zsh → config_edit.zsh → registry.zsh`；补全通过已有 `$ZSH_CUSTOM/completions` 加载。
首次初始化只读取登记，不启动外部进程、枚举目录或编辑器；目录按对应工具实际编辑时枚举。
命令契约、18 个入口的覆盖范围、验证与部署边界见
[受管理配置的统一编辑入口](.scratch/managed-config-command/spec.md)。
