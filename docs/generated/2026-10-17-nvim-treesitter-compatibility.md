# Tree-sitter 兼容性修复验证

日期：2026-10-17。工作分支：`feat/nvim-editing-experience`。

## 故障与范围

原 CLI 0.26.8 在 glibc 2.35 上执行失败：`GLIBC_2.39 not found`，导致启动时安装 diff 等解析器报错。测试官方 0.26.1 也失败；官方 0.25.10 可以执行。用户批准固定兼容的较旧插件组合、使用官方预编译 CLI 并 apply 到 HOME，不维护本地编译的 CLI 或上游补丁。

保留 Neovim 0.11.4 与当前 LazyVim，nvim-treesitter 固定为 `17885756e63df73ed90db62e4630f744ceda6514`，CLI 默认安装来源固定 0.25.10。配置及维护步骤见 [版本基线](../references/nvim-version-baseline.md)。

## 隔离验证

XDG config/data/state/cache 位于 `/tmp/nvim-ts-compat-20261017`，新安装探针位于 `/tmp/nvim-ts-fresh-20261017`。复用已有插件源码；Tree-sitter 使用独立官方克隆和固定提交。输入法使用假后端，不向 Windows 发送按键。AppImage 通过 extract-and-run 绕过沙箱的 FUSE 限制。

| 检查 | 结果 |
|---|---|
| Mason 默认来源回归 | 修改前断言 CLI 来源漂移失败；修改后来源为官方 0.25.10 |
| 缺失 CLI 的新环境 | 调用 LazyVim 原生 ensure_treesitter_cli，自动安装并运行 0.25.10，通过 |
| 23 种 ensure_installed 语言 | 全部安装、动态加载、构建空输入语法树、加载 highlights 查询，通过 |
| 查询依赖 | 安装器报告 27/27（包含依赖）；首次 TypeScript 下载 TLS EOF，重试成功 |
| 真实文本高亮 | diff、POSIX sh、Lua、中文 Markdown 语法树无错误，高亮器成功启用 |
| 中文集成 | `LOCALIZATION_INTEGRATION_OK`；中文提示／帮助、ygg、yyp、gcc 行为通过 |
| IME 回归 | 11 状态 + 7 后端 + 12 事件，共 30 项通过 |
| Herdr 回归 | `HERDR_OPEN_TESTS_OK` |
| 配置格式 | 三个新增 Lua 文件 stylua --check；git diff --check 通过 |

语言：bash、c、diff、html、javascript、jsdoc、json、lua、luadoc、luap、markdown、markdown_inline、printf、python、query、regex、toml、tsx、typescript、vim、vimdoc、xml、yaml。

本轮不替换 Neovim 二进制，不改输入法、终端、字体，不测量或声称启动性能提升。自动化验证不代替用户在物理终端重新启动后的视觉体验验收。

## HOME 部署

部署前再次确认 HOME 锁文件与前次部署一致、新增配置路径不存在、插件 tracked 文件没有修改。完整备份：`/home/yuming/.local/state/nvim-editing-backup/20261017T044534Z-treesitter`（配置、插件含原解析器、CLI 包、site 目录和 manifest）。

使用显式 feature worktree 来源、`--exclude scripts` 只 apply 四个配置文件；通过 Mason `force=true` 安装本地声明的官方 CLI，再用 Lazy 原生 restore 只恢复 nvim-treesitter，安装全部解析器。其他插件未更新，Neovim 二进制未替换。

部署后 source/HOME 四文件逐字节一致，Mason receipt 来源为 v0.25.10，插件 HEAD 为固定提交。真实 HOME 中 23 种语言动态加载／查询检查通过；再次启动完整配置，四类真实文本高亮与中文集成回归通过，等待初始化后没有重新启动解析器安装或 GLIBC 报错。详见 [部署清单](2026-10-17-nvim-treesitter-deployment.json)。测试输入法为假后端；用户需要重新启动日常 Neovim 验收界面，未关闭或重载用户现有编辑器进程。

回滚：核对 manifest 中的部署后 hash 与当前用户改动，再恢复备份的 `config/lazy-lock.json`，删除本次三个新增 Lua 文件；恢复原插件目录、CLI 包及 `site` 快照，确保 Mason 的 bin symlink 指向包内二进制。回滚会恢复原来有 GLIBC 问题的版本，仅用于还原现场。

改动保存在 `feat/nvim-editing-experience`，未 merge／push；默认 chezmoi source 仍为另一个 feature 分支。未合入前，普通全量 apply 可能恢复旧锁文件，应继续使用本 feature worktree 作为显式来源。
