# Neovim 通用编辑能力验收

日期：2026-10-20。分支：`feat/nvim-editing-experience`。

## 范围与结果

用户批准保留 LazyVim 默认补全交互、启动默认展开，以 Markdown 和现有 LuaLS 验证通用能力，只修实际缺口并补充中文提示；本轮不扩展其他语言服务。13 组集成行为验收全部通过；原有输入法 30 项回归通过。

现有配置已提供所需的折叠、补全、搜索和 Lua LSP 通用链路。唯一配置修改是 `lua/plugins/chinese.lua` 补充四个描述：`Goto T[y]pe Definition`、`Lsp Info`、`Next Reference`、`Prev Reference`。类型定义此前只有不匹配上游实际文案的翻译键。修补前真实 WhichKey 描述消费中这四项仍为英文；修补后 11 个常用 LSP 提示均含中文。没有修改映射 rhs、补全 preset、默认折叠选项、插件源码或锁文件，没有新增插件、语言服务及启动进程。

## 行为验收

| 组 | 实际行为与结果 |
|----|----------------|
| Markdown 折叠 | 初始展开；标题／fenced block 有结构折叠；`za`、`zc`、`zo`、`zM`、`zR` 生效 |
| Markdown 编辑 | 正文 HTML 注释与内嵌 Lua 注释往返恢复原文；`yyp`、撤销与重做符合预期 |
| 搜索 | 中文搜索、文件选择器、全文搜索及 Enter 跳到匹配行 |
| Lua 折叠 | 函数有 LuaLS 折叠范围；`zc` 折叠、`zo` 展开 |
| 跳转与引用 | `gd` 到函数定义；`Ctrl+o` 返回调用；`gr` 列出定义和另一个文件的调用 |
| 符号搜索 | 文件符号列表与输入查询后的工作区符号列表返回 `double` |
| 悬停 | `K` 展示函数签名、参数类型与文档说明 |
| 语义补全 | 输入 `M.dou` 得到 LuaLS 候选及说明；Enter 接受，参数占位符可编辑并用 Tab 结束 |
| 取消补全 | `Ctrl+e` 收起菜单，保留手工输入前缀 |
| 社区 snippet | `forn` 候选通过 Enter 展开，Tab／Shift+Tab 切换占位符，输入修改循环变量 |
| 诊断 | LuaLS 发布 `undefined-global`，`Space c d` 浮窗显示该诊断 |
| 跨文件重命名 | `Space c r` 弹出输入提示；确认后更新定义、当前调用和另一个文件的调用缓冲区 |
| 中文提示 | 11 个真实 LSP 映射描述经 WhichKey 展示转换后含中文；新增四项均通过 |

详细版本、实际结果、修补前后的提示及部署 hash 见[原始记录](2026-10-20-nvim-generic-acceptance.json)。

## 验证环境与边界

- Neovim 0.11.4，LazyVim 固定提交 `83d90f339defdb109a6ede333865a66ffc7ef6aa`，Blink v1.10.2，已安装 LuaLS 3.15.0。没有升级依赖。
- 临时运行器 `/tmp/nvim-base-run.py`，控制器 `/tmp/nvim-base-rpc.py`。复制实际配置，隔离 XDG config/state/cache，复用已安装插件、Mason 包和 parser/site；禁用插件下载和更新。通过 Neovim 远程输入执行实际快捷键，读取文本、浮窗及真实 picker/Blink 结果，不以注册映射或 server capability 代替功能成功。
- 屏蔽 `config.ime.setup`，避免测试发送 Windows 输入法切换。LuaLS 使用临时 `--logpath`，因为测试沙箱不允许其写入原安装目录；没有把这个测试参数写入日常配置。
- Headless 服务没有 UIEnter，因此显式触发 VeryLazy，执行实际交互窗口会运行的默认配置。早期未触发时默认诊断映射缺失，属于测试环境问题。修正后诊断浮窗通过。
- 各场景隔离操作状态；折叠测试后的窗口 foldlevel 在注释测试前恢复启动默认值。工作区符号使用实际查询，避免把空查询的库符号列表误判为目标符号缺失。
- 本次没有证实新的折叠、补全或 LSP 功能缺陷。自动化不替代真实终端的物理键传递、字体显示、IME 候选框和主观响应验收，也不宣称其他语言已经接入。
- 原有输入法测试：11 状态、7 后端、12 模式事件全部通过；stylua 与 `git diff --check` 通过。

## HOME 部署与回滚

已核对 HOME 文件仍等于修改前版本，再用显式 feature source、`--refresh-externals=never` 和 `--exclude scripts`，仅 apply `~/.config/nvim/lua/plugins/chinese.lua`，exit 0。部署后 source/HOME 字节一致；复制部署后的 HOME 配置，在隔离环境再次核查 11 个中文 LSP 提示全部通过。重新启动 Neovim 后生效，未重载日常进程。

备份：`/home/yuming/.local/state/nvim-editing-backup/20261019T162102Z-generic-hints`，含原 `chinese.lua` 和 hash 清单。回滚前先比较当前文件与清单中的部署后 hash，确认没有用户后续修改，再恢复备份文件；同时恢复 chezmoi source 对应四项描述，避免下次 apply 再次部署。

默认 chezmoi source 仍是另一个 feature 分支，本次没有 merge／push。日常完整 apply 仍需注意来源分支，不能把已部署等同于已合入。

只读预览时发现用户 chezmoi 的 diff 命令为 `code --wait --diff -n`，会等待 GUI；本次改用命令行 `--use-builtin-diff` 完成定点预览，没有修改用户 diff 配置。

## 三分钟人工试用

1. 打开 Markdown，确认初始展开；将光标放在代码块内，试 `za`、`zo`、`zM`、`zR`，观察层级与显示。
2. 打开有 LuaLS 接入的 Lua 文件，输入已知对象的属性前缀；用 Ctrl+n／Ctrl+p 选择，Enter 确认；输入 `forn` 选择 snippet，再试 Tab／Shift+Tab。
3. 在函数调用处试 `gd`、`Ctrl+o`、`gr`、`K`；用 `Space s s` 和 `Space s S` 搜索符号。按 `g`、`Space c` 等停顿，检查中文提示与实际终端显示。

跨文件重命名会修改多个缓冲区，应在可丢弃的练习工程中试用并检查修改后再决定保存。物理终端体验由用户确认，不由本报告自动勾选。

## 2026-10-21 增量：Tab／Enter 双键确认

用户将补全键位决策更新为：选中 snippet 后，Tab 与 Enter 都立即应用并展开。新增 `lua/plugins/completion.lua`，只在已有 Blink Tab 操作链前加入 `accept`；Enter、Shift+Tab 及 LazyVim 既有片段／AI／输入回退沿用原配置。没有选中候选时，Tab 继续跳占位符或输入空白；有选中候选时，确认优先于占位符跳转。

隔离真实输入探针 `/tmp/nvim-completion-keys-probe.py`：修补前 Enter 展开 `forn` 成功，Tab 仅得到 `forn  `，预期展开断言失败。修补后 source 配置和部署后的 HOME 配置分别通过以下 4 项：

- Enter 接受选中 snippet，生成 `for i = 1, 10 do` 并进入占位符。
- Tab 接受同一 snippet，生成相同代码并进入占位符。
- 候选菜单关闭时，Tab／Shift+Tab 在占位符之间前进／后退。
- 没有候选时，Tab 输入空白，Enter 新增一行。

输入法回归 30 项、stylua 和 diff 检查通过。额外的 `lsp_enter` 探针停在未获取指定 LuaLS 候选的阶段，未进入确认键断言；没有将它计入以上 4 项，也不据此宣称重新验收了 LuaLS 接入。本次测试限定 snippet 应用和回退行为。探针将 LuaLS log/meta 及 XDG 写入临时目录，屏蔽 Windows IME，关闭插件下载／更新；不代表真实终端的物理按键验收。

使用显式 feature source，仅 apply `~/.config/nvim/lua/plugins/completion.lua`，exit 0；HOME 与 source 字节一致。回滚清单：`/home/yuming/.local/state/nvim-editing-backup/20261021T052738Z-completion-keys/manifest.json`（部署前该文件不存在）。回滚前核对部署后 SHA256 为 `97326934781209623dfa6eaa771df94b83e597fd75297535aef61dd98327b5f4` 且没有后续修改，再同时移除 HOME 与 source 的这个新增文件，恢复此前 Tab 语义。未 merge／push。
