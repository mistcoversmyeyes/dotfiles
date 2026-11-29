# Herdr 命令面板扩展能力调查

日期：2026-11-13。范围：命令与命令面板的扩展接口，只读调查，无安装、部署、配置修改或 GUI 写操作。

## 结论

**当前 0.1.15 支持直接执行带 `mod`、`props` 的 `pane.split`，但没有配置接口把一个具名参数预设注册到内置命令面板。** `keys.json` 可以保存这组参数并绑定快捷键；它不会因此生成 “New GitGraph pane” 面板条目。默认面板的 Split right / Split down 只传方向，不弹出 `mod`、`props` 参数编辑器。[命令定义](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/commands.rs#L42)、[默认面板与执行过程](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/defaults/frame/palette/main.js#L22-L105)、[面板提交](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/defaults/frame/palette/main.js#L150-L163)

**自定义命令面板不必修改 Rust。** 实装面板本身就是 `frame/palette/main.js`，以 `frame-palette` 名称加载；可将其复制成个人 mod，添加一个调用现有 `pane.split` 的条目，再把 Ctrl+Shift+P 绑定到 `mod.open:my-palette`。这是利用现有 mod 接口实现自己的面板，不能称为向内置面板注册命令。原生 `app.palette` 和仍调用它的按钮继续打开内置面板。[frame 路径与加载命名](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/mods.rs#L25-L30)、[app.palette 固定选择](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L3363-L3371)

因此，“命令面板未暴露为 mod”应纠正为：**内置面板以受应用管理的 frame mod 实现；尚无公开配置将 `app.palette` 指向个人 mod，也没有面板条目贡献清单。**

## 方法与版本证据

- 根端调用实装 `herdr-app --version`，结果为 **0.1.15**；`commands` 返回 71 个内置命令，包含 `pane.split`、`mod.open`、`app.palette`，无 GitGraph 命令。原始包装输出在 [version.json](/tmp/herdr-palette-research-20261113/version.json)、[commands.json](/tmp/herdr-palette-research-20261113/commands.json)；它们是本次临时证据，不是长期归档。
- 官方 [v0.1.15 tag](https://github.com/herdrdev/herdr-app/releases/tag/v0.1.15) 对应 `9950887361af3ba218b9ce7a347cb8ec7b66c71d`，Cargo 版本也为 0.1.15。本报告源码引用固定在该提交。[Cargo.toml](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/Cargo.toml#L13)
- 实装 [AGENTS.md](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:487)、[herdr.d.ts](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:245)、[frame/palette/main.js](/mnt/c/Users/26677/.config/herdr-app/frame/palette/main.js:22)，统一 CRLF/LF 后均与官方 tag 对应文件一致。原始 SHA256：AGENTS.md `ebe9d27a31173b12409446e671aee125c0abc7cdf98d83008420d3bbf5df1549`；herdr.d.ts `b6d4dde13e1f6eb93dbb10641d361494b61b63ed8777c8cb3af37fcb24266b3d`。
- 现有开发源码 `/home/yuming/project_ongoing/herdr_custom/herdr-app` 为提交 `cfcf836404f932817f10f88455c33e33c94fd1df`，Cargo 0.1.13，只作初始定位，未用它代表当前安装版，也未 fetch 或修改该 checkout。
- 同时浏览官方仓库并下载当时 master `ce0fd1b245a7fdaa4e6c9e3c7ddac23ddbb1e799`（提交时间 2026-11-13 02:31:16 UTC）到 `/tmp` 对照。其 [palette/main.js](https://github.com/herdrdev/herdr-app/blob/ce0fd1b245a7fdaa4e6c9e3c7ddac23ddbb1e799/defaults/frame/palette/main.js) 与 v0.1.15 相同；[app.palette](https://github.com/herdrdev/herdr-app/blob/ce0fd1b245a7fdaa4e6c9e3c7ddac23ddbb1e799/src/window.rs#L3431-L3439) 仍固定选择 frame-palette。其他宿主源码已有变化，未宣称与安装版完全一致。

## 命令从哪里来，面板如何生成

这里有三个不同层次：

| 层次 | 来源与用途 | 自定义后是否自动出现在内置面板 |
| --- | --- | --- |
| 内置 app 命令 | Rust `COMMANDS` 定义名称、参数与说明，`commands()` / CLI 从中生成列表 | 还受面板的隐藏及必需参数过滤 |
| mod 私有命令 | 未匹配内置命令的 `<mod>.<command>`，派发字符串给已显示副本的 `nextCommand()` | 否；`commands()` 明确不列出它们 |
| 面板条目 | JS 中的名称、固定参数、分组、显示标题、搜索词 | 必须由该面板实现收集或加入 |

依据：[Rust 命令表](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/commands.rs#L1-L42)、[commands() 宿主实现](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/mods.rs#L1045-L1053)、[私有命令派发](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L2807-L2816)、[实装 API 注释](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:245)。

内置面板构建顺序是：

1. 从 JS `NAMED` 选取宿主 `commands()` 中存在的名称，赋予预设参数和标题；macOS 排除其中的 window 项。
2. 遍历 `layouts()`，为每个布局动态生成一个 Layout 条目。这是布局专用逻辑，不是通用扩展注册。
3. 遍历其余内置命令；排除 `NAMED` 已处理项、`HIDDEN` 项，以及含必需且不叫 `name` 的参数的命令。
4. 空查询按最近记录和分组显示；搜索对标题、分组、命令名称、关键词进行模糊匹配；提交后关闭面板，执行该条目的固定参数。最近记录只保存条目 ID，再从现存条目查找，不会形成新命令。

`keys()` 只用于给已有条目显示快捷键，未被遍历生成新条目。当前 `keyOf()` 仅匹配字符串 `name` / `name:value`，对象形式的多参数绑定甚至不会自动显示在对应条目旁。[完整构建与快捷键匹配](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/defaults/frame/palette/main.js#L65-L105)、[最近记录与搜索](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/defaults/frame/palette/main.js#L150-L185)、[keys 对象的列表表示](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/keys.rs#L88-L107)

## 配置文件支持什么

| 文件 | 已支持的能力 | 未发现的能力 |
| --- | --- | --- |
| `keys.json` | 字符串动作；内置命令加有类型的 `args` 对象；global / terminal / layout / mod 作用域 | 显示标题、命令别名注册、面板条目贡献 |
| `settings.json` | 字体、外观、声音、core 路径等偏好 | 命令列表或面板替换字段 |
| `layouts/*.json` | 编排 mod、传 props；`terminal_menu` 选择整套右键菜单 mod | 向默认面板追加任意条目的声明 |
| `mod.json` | 初始放置、大小、focusable、overlay 等元数据 | commands/contributes/aliases 注册协议 |

该“未发现”是对 v0.1.15 配置解析结构和面板消费者的源码判断，不意味着任意未来版本均不支持。[键绑定语法](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:502)、[对象绑定只接受内置命令](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/keys.rs#L65-L80)、[settings Person](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/settings.rs#L366-L407)、[layout 根字段](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/layout.rs#L365-L384)、[mod 扫描字段](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/mods.rs#L336-L383)、[overlay 读取](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L4710-L4713)

因此，可以直接写这样的快捷键动作；以下只是格式说明，未写入运行配置：

```json
{
  "command": "pane.split",
  "args": {
    "direction": "right",
    "mod": "git-graph",
    "props": { "theme": "vscode-dark-modern" }
  }
}
```

它直接调用内置 split，不依赖一个已经存在的 GitGraph 副本。Rust 分支遇到 `mod` 调用 `split_mod`，否则创建终端；默认面板的 Split right/down 没有 `mod`，所以走终端路径。面板只搜索条目，不解析输入中的 JSON，也没有通用参数编辑表单。缺少名称时的特殊对话不能推导成支持填写所有参数；`run_as` 的自动询问只明确覆盖 rename，面板另有 mod.clone 的专用 prompt。[split 分派](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L3010-L3021)、[参数缺失处理](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L2827-L2833)、[面板 go](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/defaults/frame/palette/main.js#L150-L163)

主题参数的传递和生效也需分开：本机 GitGraph [graph.js](/mnt/c/Users/26677/.config/herdr-app/mods/git-graph/graph.js:933) 确实读取 `props().theme`，按名称查找 `themes()`，找不到则回落到应用主题。本调查未通过 GUI 验证该主题当前实际呈现效果。

## 私有命令的实例限制

`git-graph.new` 这样的字符串不是自动注册的新建入口。它只有在同名 mod 的副本已经加载、且属于当前显示副本集合时才被投递；未实例化、未显示、另一个 tab 中的副本均不能用它来启动自己。一个名称同时存在多个显示副本时，宿主向所有这些副本发送字符串，而非仅向键盘焦点副本发送。无接收副本会返回 unknown command。[send_command](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/mods.rs#L667-L680)、[显示集合](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L3690-L3694)、[无接收者错误](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L2807-L2816)

而且这条通道只传 `command: string`，不会把 `run(name, args)` 的 args 转成 `nextCommand()` 参数；当前安装的 GitGraph 主类仅消费 `focus`，没有实现新建指令。[nextCommand API](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:403)、[GitGraph 主类](/mnt/c/Users/26677/.config/herdr-app/mods/git-graph/main.js:17)

## 可选路径与最小修改点

| 路径 | 成本与效果 | 边界 |
| --- | --- | --- |
| 1. `keys.json` 直接绑定上述 `pane.split`；或个人菜单按钮直接 `run` | 最小，无需 Rust、无需预先显示 GitGraph | 快捷键本身不会加入内置面板；菜单是独立入口 |
| 2. 从 `frame/palette` 复制出个人面板 mod，加一个 NAMED 预设，再重绑 Ctrl+Shift+P | 无需 Rust；可得到可搜索的 “New GitGraph pane” | 个人面板需要维护副本；`app.palette` 与原有按钮仍打开内置面板 |
| 3. 修改产品源码 | 最小硬编码方案只需在 shipped palette JS 的 NAMED 加现有命令预设并重建产品；若要可配置贡献机制，再设计 schema 与消费逻辑 | 新的内置命令标识本身则需修改 Rust `COMMANDS` 和 dispatch；通用贡献接口目前只是设计建议 |

路径 2 的核心预设可以是：

```js
["pane.split", {
  direction: "right", mod: "git-graph",
  props: { theme: "vscode-dark-modern" }
}, "Pane", "New GitGraph pane", "git graph history"]
```

由于命令名仍为已知的 `pane.split`，可通过现有 `known` 检查。个人 mod 还需要调整图标资源路径，并在 `mod.json` 的 `overlay` 中声明 popup 类型、位置和尺寸；原始 frame palette 的 mod.json 没有这些尺寸，因为 `app.palette` 由 Rust 注入它们。`mod.open` 则读取个人 mod 的 overlay，并按名称 toggle。`mod.clone` 只从 `mods/<name>` 查找来源，不能直接拿 `frame-palette` 克隆 `frame/palette`，因此这里应是文件复制后维护个人副本。[mod.clone 搜索范围](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/mods.rs#L212-L224)、[frame mod.json](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/defaults/frame/palette/mod.json)、[mod.open](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L3334-L3346)、[图标引用](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/defaults/frame/palette/main.js#L297)

菜单另有明确的支持接口：layout 根 `terminal_menu` 选择整套个人菜单 mod；它接收点击目标 `props().target`，添加 split 动作时应传目标 pane，避免误用此前聚焦的 pane。这是替换菜单，不是给默认菜单追加声明式条目。[实装菜单 API](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:237)、[目标 props](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:388)

## 文件维护策略与验证边界

不应直接维护 `frame/palette`：`write_workspace()` 每次启动先删除整个 `frame`，再从二进制重写；源码未见 frame 的编辑救援逻辑。普通 shipped `mods/` 的策略不同：发现编辑后移到 `<name>-edited`（必要时带编号），再写入默认版本；不能笼统说所有内置 mod 的编辑都直接丢失。个人名称的副本是更清楚的维护边界。[frame 重建](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/mods.rs#L62-L81)、[普通 mod 编辑保留](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/mods.rs#L99-L135)

本报告确认的是源码、实装文件及只读 CLI 证据。未创建个人 palette、未重新绑定键、未调用 pane.split、未执行 mod check 或 GUI 验收。若之后采用路径 2，仍需验证打开/再次关闭、搜索与执行、焦点恢复、快捷键冲突、更新后的副本维护；如采用直接 split，还需满足目标 pane 存在且其 machine layout 可用的通用结构命令前提。[结构命令检查](https://github.com/herdrdev/herdr-app/blob/9950887361af3ba218b9ce7a347cb8ec7b66c71d/src/window.rs#L2820-L2848)
