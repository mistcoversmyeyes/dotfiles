# 快捷键方案讨论表

讨论状态：待用户按实际习惯确认，尚未修改配置。

## 核实基线

2026-11-09 只读核对：仓库 keys.json 与 Windows 当前生效文件一致，共 32 条 global、4 条 terminal 绑定。已安装布局包括 main、terminals-campbell、terminals 和 win98。

main 布局提供 Spaces / Agents 侧栏、标签页、工作区及可展开的 Files / Changes；terminals-campbell 是隐藏侧栏等区域的简洁终端视图，深色主题为 Campbell。选择这些候选不代表用户已确认它们都是常用目标。

安装版指南确认 layout.switch 无参数时循环切换，具名参数可直接切到指定布局；作用域匹配优先级为 terminal > layout:<name> > global。现有 Ctrl+Shift+P 命令面板已经包含各布局的具名选择条目，可以作为其他布局的入口；当前原生命令中没有返回上一个布局。读取了实际布局文件中的局部键位，但未模拟按键。

## 候选新增与布局切换

| 按键 | 作用域 | 拟定行为 | 用户决定 |
|---|---|---|---|
| Ctrl+Shift+F1 | global | 直达 main，即带侧栏等工作区域的主视图 | 待确认目标与按键 |
| Ctrl+Shift+F2 | global | 直达 terminals-campbell，即简洁终端视图 | 待确认目标与按键 |
| Ctrl+Shift+L | global | 保留现有循环切换，作为其他布局入口 | 待确认是否保留 |

候选 F 键组合未在当前 Herdr 用户绑定、布局局部绑定或 WT 显式绑定中发现占用。这不是完整的操作系统 / 第三方 App 冲突证明，也不是实机按键验收。数字组合不作为本次首选；本轮未重新核验 WT 全部内置默认绑定。

若简洁终端视图并非常用目标，可以不为它分配直达键；未来 Git 布局尚不存在，不预先绑定。

## 现有绑定的整批拟定行为

除上表单列讨论的 Ctrl+Shift+L 外，下表覆盖其余全部现有绑定；拟定行为均为保持已有配置。Ctrl+Shift+T 虽在 WT 显式解除，但它属于此前已接受的 Herdr 基线，不能仅据此擅自移除。

| 按键 | 作用域 | 当前动作 | 拟定行为 |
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

候选键是否被系统或其他 App 拦截、不同焦点作用域下实际路由、具名切换后的目标、既有工作现场 / 焦点表现。当前只验证配置和指南事实，未声称按键通过。

具名绑定使用安装版支持的对象格式，例如：

```json
"ctrl-shift-f1": {
  "command": "layout.switch",
  "args": { "name": "main" }
}
```

## 来源与归属

- [当前规格](spec.md)、[本次决策票](../herdr-app/issues/01-keybinding-decisions.md)。
- 仓库与 Windows HOME 下的 `.config/herdr-app/keys.json`，Windows 实际布局文件。
- Windows HOME 下 `.config/herdr-app/AGENTS.md` 的 Keys / Layouts / Commands 章节；安装版写出的接口指南。
- WT `LocalState/settings.json` 的显式 actions / keybindings；不是全部内置默认键清单。
- 安装版指南行 170–179、492–502：layout.switch 与绑定参数 / 作用域；行 582–587：Windows 文本粘贴。live `frame/palette/main.js` 行 41、86–88：Next layout 与具名选择项。
- 本地 Herdr App 0.1.13 源码（rev 998f9e3）的 `src/window.rs` 行 1578–1587、4822–4827 佐证无选区复制放行；`src/terminal.rs` 行 599–607、1209–1215 佐证文本粘贴。源码仅作实现佐证，不等于安装二进制逐行对应或真人按键验收。
