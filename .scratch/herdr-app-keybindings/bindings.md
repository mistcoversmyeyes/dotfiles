# 快捷键方案讨论表

讨论状态：2026-11-09 用户已给出本轮选择，尚未实施或修改正式配置。

## 核实基线

2026-11-09 只读核对：仓库 keys.json 与 Windows 当前生效文件一致，共 32 条 global、4 条 terminal 绑定。已安装布局包括 main、terminals-campbell、terminals 和 win98。

main 布局提供 Spaces / Agents 侧栏、标签页、工作区及可展开的 Files / Changes；terminals-campbell 是隐藏侧栏等区域的简洁终端视图，深色主题为 Campbell。选择这些候选不代表用户已确认它们都是常用目标。

安装版指南确认 layout.switch 无参数时循环切换，具名参数可直接切到指定布局；作用域匹配优先级为 terminal > layout:<name> > global。现有 Ctrl+Shift+P 命令面板已经包含各布局的具名选择条目，可以作为其他布局的入口；当前原生命令中没有返回上一个布局。读取了实际布局文件中的局部键位，但未模拟按键。

## 本轮决定与布局切换

| 按键 | 作用域 | 最终方案 | 用户决定 |
|---|---|---|---|
| Ctrl+T | 不新增应用绑定 | 交给终端内程序，包括 Codex TUI | 用户报告 Codex TUI 已占用，撤回改键 |
| Ctrl+Shift+T | global | 保留现有 tab.new 映射 | 恢复原方案，无需配置回滚 |
| Ctrl+Shift+F1 / F2 | global | 不添加布局直达绑定 | 按起来不方便，不采用 |
| Ctrl+Shift+L | global | 保留现有循环切换 | 其余保留 |
| Ctrl+Shift+P | global | 保留命令面板，包括已有布局选择入口 | 其余保留 |

布局直达键整体暂缓，等待实际需要的 layout 做出来后再选择目标与按键；不以已有 main / terminals-campbell 强行凑出两条直达入口。此前 F1 / F2 候选没有写入正式配置。

用户随后报告 Ctrl+T 被 Codex TUI 使用，因此撤回全局新建 tab 候选。Herdr / WT 显式配置未占用，并不代表终端内程序没有绑定；Ctrl+T 留给终端程序，保留原 Ctrl+Shift+T 新建 tab。该 Codex 占用来自用户现场反馈，本轮未模拟按键。

## 现有绑定的整批决定

下表以核实时的旧配置为基线，覆盖除上表 Ctrl+Shift+L 外的全部现有绑定。用户撤回 Ctrl+T 候选后，全部现有绑定保持原样；本轮不产生正式配置差异。

| 原按键 | 作用域 | 当前动作 | 用户决定 |
|---|---|---|---|
| Alt+← / ↓ / ↑ / → | global | 切换到对应方向的 pane | 保留 |
| Alt+Shift+H / J / K / L | global | 向左 / 下 / 上 / 右交换 pane | 保留 |
| Ctrl+Alt+→ / ↓ | global | 向右 / 下拆分 pane | 保留；左 / 上拆分不并入本轮 |
| Ctrl+W | global | 关闭当前 pane | 保留 |
| Ctrl+Shift+Z | global | pane zoom | 保留 |
| Ctrl+Tab / Ctrl+Shift+Tab | global | 下 / 上一个 tab | 保留 |
| Ctrl+Shift+T | global | 新建 tab | 保留 |
| F2 | global | 重命名 tab | 保留 |
| Ctrl+Shift+W | global | 关闭窗口 | 保留 |
| Ctrl+Shift+↑ / ↓ | global | 上 / 下一个 Space | 保留 |
| Shift+F2 | global | 重命名 Space | 保留 |
| Ctrl+Shift+B | global | 切换侧栏显示 | 保留 |
| Ctrl+Shift+K | global | 打开 picker | 保留 |
| Ctrl+Shift+P | global | 命令面板 | 保留 |
| Ctrl+, | global | 设置 | 保留 |
| Ctrl++ / Ctrl+= / Ctrl+- / Ctrl+0 | global | 放大 / 放大 / 缩小 / 重置缩放 | 保留 |
| Ctrl+? / Ctrl+Shift+/ / Ctrl+Shift+? | global | 帮助 | 保留现有三种键名写法 |
| Ctrl+Backspace | terminal | 发送 Ctrl+W（删除前一个词） | 保留 |
| Ctrl+Shift+F | terminal | 终端搜索 | 保留 |
| Ctrl+V | terminal | 粘贴剪贴板文本 / 图片（terminal.paste_image） | 保留 |
| Ctrl+C | terminal | 有选区时复制；无选区时让 Ctrl+C 交给程序 | 保留 |

### 已确认排除项

- 不新增 Alt+H/J/K/L 导航，Alt+L 留给 zsh autosuggest accept。
- 不恢复已知被其他 Windows App 占用的 Alt+Shift+D。
- 不顺手补入此前用户不用的数字选标签或历史滚动默认键。
- 不安装 GitGraph、不创建未来 Git 布局、不改终端启动方式或 App/Core。

## 执行时仍需验证

本轮没有配置改动，核对 source / live 仍一致即可证明没有部署新映射；不重复执行全套按键验收，也不将未实测行为标为通过。

未来选择新的全局键时，除 Herdr、WT 与 shell 配置，还要结合实际使用的 Codex 等 TUI 进行冲突核对。当前不新增 `ctrl-t`，不移除 `ctrl-shift-t`。

具名布局切换能力保留为后续选项；本轮不实施或验收新增直达键，待 layout 落地后再形成具体要求。

## 来源与归属

- [当前规格](spec.md)、[本次决策票](../herdr-app/issues/01-keybinding-decisions.md)。
- 仓库与 Windows HOME 下的 `.config/herdr-app/keys.json`，Windows 实际布局文件。
- Windows HOME 下 `.config/herdr-app/AGENTS.md` 的 Keys / Layouts / Commands 章节；安装版写出的接口指南。
- WT `LocalState/settings.json` 的显式 actions / keybindings；不是全部内置默认键清单。
- 安装版指南行 170–179、492–502：layout.switch 与绑定参数 / 作用域；行 582–587：Windows 文本粘贴。live `frame/palette/main.js` 行 41、86–88：Next layout 与具名选择项。
- 本地 Herdr App 0.1.13 源码（rev 998f9e3）的 `src/window.rs` 行 1578–1587、4822–4827 佐证无选区复制放行；`src/terminal.rs` 行 599–607、1209–1215 佐证文本粘贴。源码仅作实现佐证，不等于安装二进制逐行对应或真人按键验收。

- Ctrl+T 冲突边界：先前 Herdr / WT 显式配置检查未发现占用；随后用户报告 Codex TUI 占用，改键方案据此撤回。静态配置扫描不能替代所用 TUI 的冲突核对。
