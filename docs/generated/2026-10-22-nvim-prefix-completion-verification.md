# Neovim 全局前缀补全迁移验收

日期：2026-10-22。工作分支：`feat/nvim-editing-experience`。用户已批准从 Blink 切换到 LazyVim 官方 `coding.nvim-cmp` Extra，并继续真实 HOME 的 apply → 试用反馈迭代。

## 行为与实现

| 项目 | 结果 |
|------|------|
| 候选匹配 | LSP、snippets、路径、buffer、Ex 命令与搜索词补全统一连续前缀匹配；关闭 fuzzy、partial、prefix-unmatching，英文字母忽略大小写 |
| 匹配文本 | 使用服务端 filterText／候选词；显示标签可以带类型、签名或前导空格。路径按当前目录项名称匹配；空前缀允许请求候选 |
| 接入 | 官方 `coding.nvim-cmp` Extra，沿用原生 vim.snippet 和 friendly-snippets；新增 cmp-cmdline 配置 `:`、`/`、`?` 的候选来源 |
| 插入模式按键 | Tab／Enter 接受已选项；有下一占位符时 Tab 先撤销预览再跳转，Shift+Tab 同理向前返回；Enter 在占位符中仍可接受补全 |
| 命令行按键 | 使用 nvim-cmp 标准 cmdline preset；Tab 选择／轮换候选，Enter 执行命令或搜索。匹配限制与插入模式相同 |
| 加载 | InsertEnter 或 CmdlineEnter 触发；空窗口未加载 cmp／Blink，首次直接进入 `:` 也可补全 |
| 维护边界 | 仅使用公开配置及 API，无上游插件补丁；原有 LSP、手动格式化、Rust stable RA、工具链、IME 与 Tree-sitter 配置不变 |

六个新增上游依赖：nvim-cmp、cmp-nvim-lsp、cmp-buffer、cmp-path、cmp-cmdline、nvim-snippets。lazy-lock.json 固定实际验收的 commit；其他已有活跃插件锁定项逐一比对相同。Blink 从配置／lock 中移除，HOME 中原目录保留供回滚，不再激活。全部为上游 Git 仓库下载，未本地编译、未升级 Neovim 或系统库。

## 复现与验证

- RED：原 Blink 配置输入 `main`，实际候选包含 main、concat_idents、relm-async-factory、impl-trait 等，前缀断言失败。
- RED：仅依赖 Extra 默认 InsertEnter 时，新开编辑器直接输入 `:tab` 不会加载引擎；新增 CmdlineEnter 后通过。
- GREEN：仓库集成测试 `python3 tests/test-nvim-completion.py --extra-plugins /tmp/nvim-prefix-PGhPKQ/downloads --keep`，最终 30 项通过。临时证据：`/tmp/nvim-completion-habkatvd`；脚本不下载或更新插件，默认隔离配置、状态和缓存，仅复用已有运行时。

| 30 项中的覆盖范围 | 实际场景 |
|------------------|----------|
| 激活 | 空窗口无引擎；未先进入插入模式也能补全 Ex 命令；最终只有 nvim-cmp 激活 |
| snippets | Rust ma → main 收窄、退格恢复 match；mian 不误匹配 main；MAIN 可匹配 main；fn 函数模板 |
| 其他来源 | buffer 的 mainBuffer／mapBuffer，排除 remainBuffer；文件与目录项前缀、退格恢复、带空格目录；Ex 命令、Ex 路径与搜索词候选 |
| 按键 | C/C++/Rust 的 Tab／Enter 展开相同；正反向占位符切换；有选中预览时保留原输入；Enter 仍接受；普通文本缩进／换行 |
| 原生搜索 | 实际执行 `/^ma` 与 `?^ma`，断言命中行及搜索寄存器；未被候选预览改写 |
| 真实 LSP 菜单 | clangd 返回 mainValue／mapValue，菜单保留 ma 前缀项；断言来源为 nvim_lsp，不把 buffer 词语算作 LSP 成功 |

其他语言服务隔离回归：C/C++ 24、Rust 19、公共 7 项通过，包括跨文件定义／引用、补全原始请求、符号、重命名、手动格式化、Rust 过程宏／构建脚本与保存策略。日志位于 `/tmp/nvim-prefix-PGhPKQ/{cpp,rust,generic}-regression.log`。未修改业务工程或执行它们的构建脚本。

测试使用真实插件和按键输入。nvim-cmp 会刻意忽略多字符粘贴触发，测试因此逐字符输入，不以一次注入整词替代真实键入。此前 Tab 回归测试会先收起菜单，本次保留菜单并手动选中预览后再验证，覆盖用户遇到的抢占场景。

LuaLS 在本次合成 locals/字段夹具的原始 completion 返回为空：使用旧 Blink 配置重跑也同样为空，因此未把它计为迁移成功，也未为此修改 LuaLS。其他 LuaLS documentSymbol 等公共回归已通过；这不是“所有语言服务器的所有功能全部验收”的声明。原始对照日志：`/tmp/nvim-prefix-PGhPKQ/{lsp,lua-baseline}.log`。本次已验证统一匹配规则作用于实际 clangd LSP 来源。

## 部署与回滚

HOME 备份目录：`~/.local/state/nvim-editing-backup/20261022T093727Z-prefix-completion`。manifest 记录三份旧配置的路径／哈希、旧插件 HEAD 和六个新增插件位置。安装前确认 HOME 配置与上次批准版本一致；未覆盖手工修改。

真实 HOME 部署完成：仅 apply lazyvim.json、lazy-lock.json、lua/plugins/completion.lua。`python3 tests/test-nvim-completion.py --live --keep` 使用真实安装目录（没有 dev 路径覆盖），30 项通过，证据目录 `/tmp/nvim-completion-1jnjfb3x`，日志 `/tmp/nvim-prefix-PGhPKQ/home-tests-final.log`。三份配置逐字节与 feature source 相同；所有部署前已有插件 HEAD 与备份 manifest 相同。六个新增目录均与 lock commit 相同。

独立只读审查无 Critical／Important。两项 Minor 已落实：测试额外插件目录优先于已安装同名目录，避免未来验收被旧版本掩盖；补充实际执行的正反向正则搜索测试。没有做启动或补全延迟对比计时；不把按需激活检查写成性能提升。未测试实体终端／输入法联动，沿用已有配置。

回滚：从备份 `files/` 恢复 lazyvim.json、lazy-lock.json 和 lua/plugins/completion.lua，并同步回滚 feature source，重新启动 Neovim。旧 Blink 目录仍在；新增六个目录可留存，不会被旧配置加载。不要在不核对后续使用情况时直接删除目录。

本分支未合入／推送。默认 chezmoi source 位于另一个 checkout；日后完整 apply 前应核对 source 分支，避免以旧配置覆盖本轮 HOME 试用状态。

## 参考

- [LazyVim 官方 nvim-cmp Extra](https://www.lazyvim.org/extras/coding/nvim-cmp)
- [nvim-cmp matching 配置](https://github.com/hrsh7th/nvim-cmp/blob/main/doc/cmp.txt#L530)
- [nvim-cmp 来源、过滤与按键 API](https://github.com/hrsh7th/nvim-cmp/blob/main/doc/cmp.txt)
