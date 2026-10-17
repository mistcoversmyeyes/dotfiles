# Neovim 版本基线

当前验证平台：WSL Ubuntu，Linux x86_64、glibc 2.35。配置以 Neovim **0.11.4** 为宿主基线；chezmoi 不负责安装或替换 Neovim 二进制。

| 组件 | 固定版本 | 维护位置 |
|---|---|---|
| Neovim | 0.11.4（部署前提） | 系统安装，由用户管理 |
| LazyVim | `83d90f339defdb109a6ede333865a66ffc7ef6aa` | `lua/plugins/treesitter.lua` + `lazy-lock.json` |
| nvim-treesitter | `17885756e63df73ed90db62e4630f744ceda6514` | 同上，旧 main API，不使用 legacy master |
| tree-sitter-cli | 官方预编译 0.25.10 | `lua/config/mason_tree_sitter.lua` |
| 其余插件 | 保留本轮开始时的提交 | `lazy-lock.json` |

## 安装与恢复

1. 准备 Neovim 0.11.4、C 编译器（`cc`）、`curl`、`tar`、`gzip`、`git`。Linux / WSL apply 配置后启动 Neovim。
2. 新机器由 LazyVim 按正常流程安装缺失 CLI、编译语言解析器。Mason 优先使用本地 Lua registry 中的单个官方包声明，其他工具仍使用上游 registry；不增加安装器插件或启动时版本探测子进程。
3. 已有机器迁移：先备份配置、Tree-sitter 插件提交、Mason CLI 包与解析器目录；用 `:Lazy restore` 恢复锁文件。已有 CLI 不会被自动降级，需在 Mason 中卸载 `tree-sitter-cli`，再执行 `:MasonInstall tree-sitter-cli`。若命令尚未注册，先打开 `:Mason`。
4. `:TSUpdate` 按固定插件内的语言修订重新构建解析器。CLI 使用官方二进制；语言解析器仍按插件的正常流程在本机编译，生成物不纳入 chezmoi。

本地包声明只提供 Linux x64 / ARM64 官方资源；已下载检查两种压缩包，执行验证仅覆盖 x64。没有承诺其他架构或所有 Linux 发行版的二进制兼容性。

## 升级与回滚

LazyVim 与 nvim-treesitter 使用 `commit` + `pin=true`，常规 `:Lazy update` 跳过它们。Mason 默认无版本安装使用本地包声明；显式版本安装可以覆盖版本选择，因此不要对这套基线单独执行 CLI 升级。

升级时把 Neovim、LazyVim、nvim-treesitter、CLI 视为一个组合：在隔离 XDG 环境验证全部 ensure_installed 语言、查询、常用文本操作和 IME 测试，再修改固定值。锁文件用于恢复其余插件；不对其手动更新操作作额外限制。

回滚时核查是否存在部署后的用户改动，再恢复备份配置、CLI 包和插件提交；解析器及查询应与恢复的插件提交配套。不要只换一个 `.so` 或只换 CLI。

本轮证据见 [兼容性验证](../generated/2026-10-17-nvim-treesitter-compatibility.md)。

上游资料：[固定提交的插件要求](https://github.com/nvim-treesitter/nvim-treesitter/blob/17885756e63df73ed90db62e4630f744ceda6514/README.md)、[官方 CLI 发布](https://github.com/tree-sitter/tree-sitter/releases/tag/v0.25.10)、[Mason registries](https://github.com/mason-org/mason.nvim#registries)。
