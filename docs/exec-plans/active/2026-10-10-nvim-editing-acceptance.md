# Neovim 编辑体验：实际验收记录

日期：2026-10-10。执行分支：`feat/nvim-editing-experience`。对应 [设计规格](../../specs/2026-10-10-nvim-editing-experience-design.md) 与 [实施计划](2026-10-10-nvim-editing-experience.md)。

## 当前进度

- 已执行：输入法工具只读盘点与源码核查，及隔离环境下的 23 个编辑断言。
- 尚未执行：三个真实终端按键、显示、Windows 双向剪贴板，以及实际输入法切换。
- 未创建 `ime.lua`／`ime_backend.lua`，未接入事件，未安装插件、更新 lock 或 apply 真实 HOME。
- 输入法 [前置报告](../../generated/2026-10-10-nvim-ime-backend-verification.md)：没有满足既定模式与目标保护要求的已验证后端；Task 2/3 等待前置解决。

## 已有自动化证据

[隔离编辑结果](../../generated/2026-10-10-nvim-editing-probe.log)（仅将终端 CRLF 转为 LF；原始输出保留于 `/tmp`）包含 23 个通过断言：正文和 Lua fenced block 注释／取消、单行和多行复制、普通与可视模式移动、选区保留、单行和多行缩进、中文字符／选区删除、中文匹配移动。

使用同一份 `/usr/bin/nvim` AppImage 临时解包运行，`-u NONE -i NONE -l`；手工加载本机已安装 LazyVim 的 options/keymaps、ts-comments 及 Tree-sitter 解析器。Lazy 插件管理器未完整启动；没有下载插件、语言服务或 parser。XDG 路径在 `/tmp`；clipboard 设为空，以避免改动用户剪贴板。

此证据验证文本变换及源映射，不代表真实完整 LazyVim 启动、物理键传递、剪贴板、输入法或主观顿挫验收。临时探针在 `/tmp/nvim-editing-probe-20261010/`，不作为仓库永久回归测试。

## 三终端：现阶段可做的检查

每个终端单独打开 `/tmp/nvim-editing-practice.md`，按 [速查](../../references/nvim-editing-quick-reference.md) 的练习操作；只用临时文件。没有输入法自动切换时先手动切英文。

| 检查 | Windows Terminal | WezTerm | VS Code 集成终端 |
|------|------------------|---------|-----------------|
| 默认 `nvim` 能启动、记录版本 | 待测 | 待测 | 待测 |
| 正文与 Lua 代码块的 gcc／gc 可逆 | 待测 | 待测 | 待测 |
| 单／多行复制、u／Ctrl+r | 待测 | 待测 | 待测 |
| 普通／插入／可视模式 Alt+j/k | 待测 | 待测 | 待测 |
| 选区缩进并保留选择 | 待测 | 待测 | 待测 |
| 中文长行折行、j/k 与字符删除 | 待测 | 待测 | 待测 |
| `/`／`?` 接受／取消和 n／N | 待测 | 待测 | 待测 |
| Windows 中文多行 → Neovim `"+p` | 待测 | 待测 | 待测 |
| Neovim `"+yy` → Windows 应用 | 待测 | 待测 | 待测 |

剪贴板验证用自造的两行中文文本，粘贴回另一 Windows 应用，比较字符和换行。若失败，在 Neovim 记录 `:checkhealth vim.provider` 与 `:set clipboard?`，不以假 provider 的结果代替。

## 后端与事件接入后才能做的检查

| 检查 | 当前状态 |
|------|----------|
| 中文提交 → Esc → 立即 j／gcc／yyp | 等待后端 |
| 有候选时第一次 Esc 取消，第二次实际退出 | Windows Terminal 的原始字节证据已在 spec；Neovim 和另两个终端待测 |
| Enter 在插入、搜索候选与实际模式的作用 | 等待后端与实际按键 |
| i／a／o 恢复插入记忆，跨文件隔离 | 等待实现 |
| 搜索首次继承与独立记忆；接受／取消 | 等待实现 |
| `:` 默认英文，手动中文路径不污染其他记忆 | 等待实现 |
| Ctrl+O 暂时普通、Ctrl+C 退出插入 | 等待实际事件验证 |
| buffer 关闭重开、同文件多窗口、临时 buffer | 等待实现 |
| 缺后端／读取失败／设置失败只提示一次 | 等待实现 |
| 快速切模式，切应用／窗格不误切 | 原 spec 的后端准入条件，尚未满足 |
| 每终端 20 次切换，读取／设置中位数及最大值 | 等待后端；5 次布局读取不能替代 |
| 用户确认立即执行命令，没有明显顿挫 | 等待人工体验 |

## 部署与回滚

目前仅文档与证据，产品配置 diff 为空；无需 HOME 备份或回滚。后续产生可审查产品改动后，再列出精确文件、source／target、备份、dry-run 与回滚，获取真实 HOME apply 的单独授权。未获 merge／push 授权。
