# Neovim 编辑体验：实际验收记录

Record status: Active acceptance record migrated from topic branch

Source: `docs/exec-plans/active/2026-10-10-nvim-editing-acceptance.md` @ `88209a511edd0f5757d2b136ab8c131e4fc8104c`

> **历史执行记录：** 以下保留三终端验收清单与已测证据；旧路径与新位置的对应关系见 [迁移映射](../migration.md)。

日期：2026-10-10。执行分支：`feat/nvim-editing-experience`。对应 [设计规格](../spec.md) 与 [实施计划](2026-10-10-nvim-editing-experience.md)。

## 当前进度

- 已执行：输入法工具只读盘点与源码核查，及隔离环境下的 23 个编辑断言。
- 尚未完成：三个真实终端的物理按键、显示、Windows 双向剪贴板，以及真实 Neovim 中文交互；WT/WezTerm 后端读取／设置／读回已有通过证据。
- 已创建两个 Lua 模块并接入事件；30 项状态／进程／真实 Neovim 模式测试通过。未新增插件或更新 lock；官方 mspy 已按单独授权安装，2026-10-11 用户批准后三文件已 apply 到真实 HOME。
- 输入法 [前置报告](../../../docs/generated/2026-10-10-nvim-ime-backend-verification.md)：用户已接受跨焦点不提供保证，mspy 后端已选定；WT 与 WezTerm 的独立读取／设置／读回探针通过，已恢复初始状态。VS Code 后端探针及三个终端物理按键仍待测。

## 已有自动化证据

[隔离编辑结果](../../../docs/generated/2026-10-10-nvim-editing-probe.log)（仅将终端 CRLF 转为 LF；原始输出保留于 `/tmp`）包含 23 个通过断言：正文和 Lua fenced block 注释／取消、单行和多行复制、普通与可视模式移动、选区保留、单行和多行缩进、中文字符／选区删除、中文匹配移动。

使用同一份 `/usr/bin/nvim` AppImage 临时解包运行，`-u NONE -i NONE -l`；手工加载本机已安装 LazyVim 的 options/keymaps、ts-comments 及 Tree-sitter 解析器。Lazy 插件管理器未完整启动；没有下载插件、语言服务或 parser。XDG 路径在 `/tmp`；clipboard 设为空，以避免改动用户剪贴板。

此证据验证文本变换及源映射，不代表真实完整 LazyVim 启动、物理键传递、剪贴板、输入法或主观顿挫验收。临时探针在 `/tmp/nvim-editing-probe-20261010/`，不作为仓库永久回归测试。

## 三终端：现阶段可做的检查

每个终端单独打开 `/tmp/nvim-editing-practice.md`，按 [速查](../../../docs/references/nvim-editing-quick-reference.md) 的练习操作；只用临时文件。没有输入法自动切换时先手动切英文。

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
| 中文提交 → Esc → 立即 j／gcc／yyp | HOME 已部署，等待真实按键体验 |
| 有候选时第一次 Esc 取消，第二次实际退出 | Windows Terminal 的原始字节证据已在 spec；Neovim 和另两个终端待测 |
| Enter 在插入、搜索候选与实际模式的作用 | HOME 已部署，等待实际按键 |
| i／a／o 恢复插入记忆，跨文件隔离 | 隔离自动化已通过；真实交互待测 |
| 搜索首次继承与独立记忆；接受／取消 | 隔离自动化已通过；真实交互待测 |
| `:` 默认英文，手动中文路径不污染其他记忆 | 隔离自动化已通过；真实交互待测 |
| Ctrl+O 暂时普通、Ctrl+C 退出插入 | 实际 Neovim 事件自动化已通过；物理交互待测 |
| buffer 关闭重开、同文件多窗口、临时 buffer | 隔离自动化已通过；真实交互待测 |
| 缺后端／读取失败／设置失败只提示一次 | 隔离自动化已通过；真实交互待测 |
| 快速切模式，切应用／窗格不误切 | 用户已接受跨焦点误切无保证；内部顺序自动化已通过，实际体验待测 |
| 每终端 20 次切换，读取／设置中位数及最大值 | 等待后端；5 次布局读取不能替代 |
| 用户确认立即执行命令，没有明显顿挫 | 等待人工体验 |

## 部署与回滚

产品配置为新增 `ime.lua`、`ime_backend.lua`，以及 `autocmds.lua` 调用入口；2026-10-11 已按用户批准部署三文件到真实 HOME。已准备三文件精确 dry-run（排除 scripts，临时配置使用内部 diff，避免用户 GUI diff 的 --wait）。source worktree 为 `/home/yuming/.codex/worktrees/8b48/chezmoi`，目标为 `/home/yuming/.config/nvim/lua/config/`；默认 chezmoi source 仍为 `/home/yuming/.local/share/chezmoi`，不切换其分支或永久关联。未获 merge／push 授权。

## 可审查的部署范围

| 文件 | 本次变更 | 当前 HOME |
|------|----------|-----------|
| `ime.lua` | 新增按文件插入／搜索记忆、请求顺序、实际模式事件、命令历史与重载处理 | 原先不存在 |
| `ime_backend.lua` | 新增 PATH mspy argv 调用、1500 ms 单进程超时、设置后读回 | 原先不存在 |
| `autocmds.lua` | 新增说明和 `require("config.ime").setup()` | 既有内容已备份 |

没有新增 Neovim 插件或更改锁文件。官方 Windows exe 按独立授权安装，与 chezmoi Windows apply 无关。

备份已实际创建：`/home/yuming/.local/state/nvim-editing-backup/20261010T151506Z`。`manifest.json` 记录三文件原先存在性及原文件 hash；`autocmds.lua` 已保存。apply 前再次比较该 hash，目标发生变化就停止，避免覆盖新修改。

2026-10-11 用户已明确批准，以下三文件 apply 已执行成功：

```sh
chezmoi --source /home/yuming/.codex/worktrees/8b48/chezmoi \
  --no-pager --no-tty --force apply --exclude scripts \
  ~/.config/nvim/lua/config/ime.lua \
  ~/.config/nvim/lua/config/ime_backend.lua \
  ~/.config/nvim/lua/config/autocmds.lua
```

恢复试用前 HOME（在获得回滚授权后执行）：

```sh
cp -- /home/yuming/.local/state/nvim-editing-backup/20261010T151506Z/autocmds.lua ~/.config/nvim/lua/config/autocmds.lua
rm -- ~/.config/nvim/lua/config/ime.lua ~/.config/nvim/lua/config/ime_backend.lua
```

此 worktree 尚未合入默认 source；试用后普通 `chezmoi apply` 使用的仍是旧来源，会出现旧入口的差异。确认体验和最终合入之前，不把本次试用等同于默认受管源已更新。

## 独立审查与修复

Native 整分支审查发现 4 个 Important、0 个 Critical。四项都已分别以实际 Neovim 行为观察 RED 再修到 GREEN：搜索历史窗口普通模式、删除搜索 owner 后重开、失败停用跨 setup、插入中手动切换后的 setup。

全套 30 项通过：11 状态、7 真实进程边界、12 实际模式事件；已有 Herdr 隔离脚本回归通过，已有 stylua 检查通过。Reviewer 对已接受的跨焦点限制不做保证，对物理候选、终端按键／剪贴板和 20 次主观体验未作判断；这些仍保留为人工验收事项。

## 2026-10-11 HOME 部署结果

- 部署前逐项比较备份 manifest：既有 `autocmds.lua` 的 SHA-256 未变，两个新增文件仍不存在，没有覆盖期间的新修改。
- 指定 `--source` 为功能 worktree，只 apply 三文件，排除 scripts；命令 exit 0。
- 部署后逐文件字节比对 source／HOME 完全一致，[部署校验清单](../../../docs/generated/2026-10-11-nvim-home-deployment.json)保存目标、SHA-256 和权限。
- 原生 WSL Neovim 对 HOME 文件做 `loadfile`，并以假后端加载实际 `autocmds.lua`，验证一次初始读取、英文意图和单个 ModeChanged 监听：`HOME_CONFIG_LOAD_OK`。这次检查不发送真实 Windows 按键，不等同于三个终端的人工验收。
- 默认 source 仍为 `/home/yuming/.local/share/chezmoi`，默认 checkout 分支未切换；没有 merge／push。
- 重新启动 Neovim 后试用，[中文速查](../../../docs/references/nvim-editing-quick-reference.md)中的模式切换部分已可在 HOME 生效；人工检查表仍保持待测。

## 2026-10-11 用户试用与本地化增量

用户反馈真实 HOME 试用“感觉挺好的”；未指定终端或逐项场景，保留这条主观反馈，不将三终端检查表全部标为通过。随后批准常用界面、原生操作提示和中文帮助的增量范围。配置与验证见 [本地化记录](../../../docs/generated/2026-10-11-nvim-localization-verification.md)。原有输入法模块保持不变。
