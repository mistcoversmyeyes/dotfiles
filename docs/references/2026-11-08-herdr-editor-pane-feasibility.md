# Windows Herdr：以独立 mod pane 嵌入文件编辑器的可行性

调研日期：2026-11-08。范围：使用现有扩展接口，不修改 App/Core 源码；只读现有安装与源码，并引用隔离 `check` 结果。本文没有部署产品 mod，没有修改生效配置或 `.state`，没有操作真实终端。

## 结论

**需求更新：用户已明确排除复用现有 Files 组件，目标是具有语法高亮的独立代码编辑器 pane。** 本报告关于 Files 的描述仅保留为既有能力及历史候选的证据，不再推荐克隆 Files 作为实现方向。底层 Editor 暴露高亮接口，但本轮探针没有验证实际高亮效果，不能据此认定它已满足用户要求；编辑器候选仍待评估。

**独立 mod pane 和可编辑原生 Editor 的扩展入口已经存在；Windows 0.1.13 的隔离检查通过了 Editor 的创建、程序化取值/改值、change 订阅及初始组件构建。本机文件读取与带旧文本校验的保存有现成 API，源码静态确认支持普通项目路径。但“Windows 窗口直接编辑 WSL/远端项目并安全保存”尚未形成已验证闭环：远端读已有 `{ on }`，远端写没有对应的 `writeTextFile(..., { on })`。** 应先验证选定的 WSL 文件通道与保存适配，再判断是否需要源码改动。当前证据既不能宣布完整需求验收，也不能认定必须修改源码。证据见下列能力表及隔离检查记录。

| 能力 | 结论与证据等级 | 直接证据 |
| --- | --- | --- |
| 作为 tab 中独立 pane 打开 mod | 安装版指南和源码静态确认；本轮未向真实窗口发 split | [安装版 AGENTS.md:125](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:125)、[window.rs:2489](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/window.rs:2489) |
| 可编辑 Editor 组件 | 安装版 headless check 通过初始构建和程序化状态操作；用户输入未测 | [探针](herdr-editor-pane-probe/main.js)、[原始结果](herdr-editor-pane-probe/result-windows-0.1.13.json) |
| 本机项目文件读/保存 | 接口和实现静态确认；本轮没有文件保存运行测试 | [安装版 herdr.d.ts:23](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:23)、[mod_files.rs:10](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mod_files.rs:10) |
| WSL Linux 文件经 Windows UNC 访问 | 微软支持该文件通道；Herdr 编辑/保存语义尚待验证 | [Microsoft：跨文件系统访问](https://learn.microsoft.com/en-us/windows/wsl/filesystems)、[Microsoft：WSL 文件权限](https://learn.microsoft.com/en-us/windows/wsl/file-permissions#accessing-linux-files-from-windows-using-wsl) |
| 经已注册 Core machine 读取远端文件 | 接口和调用链静态确认；本轮未连接机器验证 | [安装版 herdr.d.ts:23](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:23)、[mods.rs:862](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:862) |
| 经 Core machine 保存远端文件 | 没有现成的 App 文件写入 `on` 参数；可研究 `exec`/Core CLI 适配，完整行为未验收 | [mods.rs:918](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:918)、[mods.rs:810](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:810) |

## 版本与证据边界

### 用户现场补充：Files 已能打开当前 WSL 工作区文件

2026-11-08，用户提供 Windows App 截图：在 `desktop-home-wsl` 工作区，自带 Files 已显示当前仓库的 `.chezmoiignore` 内容。**当前文件访问路径的读取与展示已有现场证据，不再把“WSL 文件能否显示”泛化为未知问题；这不构成复用 Files 组件的决定。** 该仓库路径是 `/mnt/c/Users/26677/.local/share/chezmoi`，即 WSL 中访问的 Windows 盘；此证据不自动覆盖 `/home/...` 或其他远端机器。

用户将此描述为“打开文件进行编辑”。重新核对安装版仍为 `0.1.13`，Files 文件哈希与下表一致；其 `show()` 使用 `readonly: true`，没有文件写入调用。因此保留用户反馈，同时区分“文件已显示”与“已修改并保存到磁盘”：后者尚待澄清/验证，不能仅凭截图宣布保存成功。后续可行性实验应集中于独立 pane、真实输入和保存，不重复验证当前已有的内容展示。见 [Files main.js:130](/mnt/c/Users/26677/.config/herdr-app/mods/files/main.js:130)。

### 安装版与对照源码

- Windows 二进制：`C:\Users\26677\AppData\Local\Programs\herdr-app\herdr-app.exe`，`--version` 输出 `herdr-app 0.1.13`，退出码 0；记录于[隔离检查结果](herdr-editor-pane-probe/result-windows-0.1.13.json)。
- 安装版接口目录：`C:\Users\26677\.config\herdr-app`。其指南明确说明 `.d.ts` 随 App 启动生成、应以本机版本为准；见 [AGENTS.md:41](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:41)。
- 对照 App 源码：`/home/yuming/project_ongoing/herdr_custom/herdr-app`，HEAD `cfcf836404f932817f10f88455c33e33c94fd1df`，`git describe` 为 `v0.1.13-25-gcfcf836`，工作区检查无变更；包版本为 [Cargo.toml:13](/home/yuming/project_ongoing/herdr_custom/herdr-app/Cargo.toml:13) 的 `0.1.13`。vendored gpui-kit 是仓库内目录，HEAD tree ID 为 `e849455782be54fe5423eac590c41608120885b9`。
- 对照 Core 源码：`/home/yuming/project_ongoing/herdr_custom/herdr-core`，HEAD `c6b316f87c33e6f2ab1a1ceea3e3461e2b6bb61a`；仅用于核对已有 CLI/机器传输语义，未证明真实运行 Core 精确对应此 SHA。
- **二进制版本号不能证明对应上述源码 SHA。** 实际逐文本比较发现：安装版 `exec` 声明为 30 秒固定界限，源码声明已增加 `timeout`；安装版声明不包含源码新增的浮动窗口焦点说明。因此不把源码新增能力当成安装版能力。Files 的安装副本与源码 `defaults/mods/files/main.js` 经换行归一化比较一致。

本次安装接口快照 SHA-256（原始字节，包含 CRLF）：

| 文件 | SHA-256 |
| --- | --- |
| `herdr.d.ts` | `5dda86c4934bebb588b5b2e16f0c87015597b10a69c1413bb3a762a09b1fc4ba` |
| `gpui-kit.d.ts` | `240970545ddc115e88ed1e5ae853461371e29e8dd7f7410979334a6d71acfb7a` |
| `mods/files/main.js` | `8296131be2d680db91711f1cd3a79d67de6b11b3328c06dfe8957028ec9bf7cf` |

以下“静态确认”表示读到了接口/实现；“运行验证”只指本节列出的隔离检查；“推断”表示可由现有能力组合但未实现；“未验证”表示没有端到端证据。源码中已有测试仅作实现证据，本轮没有重跑，不能记为本轮测试通过。

## 独立 pane 的承载能力

安装版指南直接给出 `pane.split { direction, mod, props }`：mod pane 可以分割、缩放、关闭，随 tab 保存。源码命令表也列出了 `mod`、`props` 参数；dispatch 根据 `mod` 选择 `split_mod`，后者检查 mod 文件夹存在、目标 machine 的布局文档可用，然后把 `Content::Mod { name, props }` 插入 tab。见 [AGENTS.md:125](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:125)、[commands.rs:42](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/commands.rs:42)、[window.rs:2959](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/window.rs:2959)、[window.rs:2489](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/window.rs:2489)。这是独立 pane 的明确接口，并非只能做固定侧栏。

保存的是 pane 结构和传入 props：`Document` 的 tab 保存 `root: Node`；机器标识转换不会改写 mod props。**这不等于未保存的编辑缓冲区自动持久化，也不等于文件路径自动跨机器转换。** editor 应显式携带文件位置和通道，例如 `{ file, on }`；该组合仅为推断，未实现。见 [mirror.rs:24](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mirror.rs:24)、[mirror.rs:69](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mirror.rs:69)、[mirror.rs:89](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mirror.rs:89)。

安装指南说 pane mod 随 tab 保持存活，切换 layout 后仍属于原 tab；改变 props 或移除 slot 会重建/释放副本。故“开一个 editor pane”与“能恢复未保存草稿”是两项能力，后者仍要由 mod 明确处理。见 [AGENTS.md:795](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:795)。

## Editor 的输入、事件与焦点

安装版导出 `EditorState.new({ language, value, readonly, line_numbers, folding, soft_wrap, ... })` 与 `Editor.new(state)`，state 提供 `value()`、`set_value()`、`on()`、`release()`；`readonly` 的含义是拒绝用户编辑但保留选区/复制。源码创建 retained 原生 EditorState，并安装语法高亮器。见 [gpui-kit.d.ts:21430](/mnt/c/Users/26677/.config/herdr-app/gpui-kit.d.ts:21430)、[entities.rs:448](/home/yuming/project_ongoing/herdr_custom/herdr-app/vendor/gpui-kit/crates/shell/src/entities.rs:448)。

`on("change", handler)` 是真实的原生输入事件订阅，Editor 分支接到与 Input/Textarea 相同的订阅桥；事件负载本身没有文本，编辑值应从 `state.value()` 读取。支持的事件还包括 `submit`、`focus`、`blur`、`paste_other`。注意 `submit` 来自 Enter 事件，不能据此解释为“保存文件”。见 [entities.rs:807](/home/yuming/project_ongoing/herdr_custom/herdr-app/vendor/gpui-kit/crates/shell/src/entities.rs:807)、[entities.rs:1260](/home/yuming/project_ongoing/herdr_custom/herdr-app/vendor/gpui-kit/crates/shell/src/entities.rs:1260)、[gpui-kit.d.ts:21315](/mnt/c/Users/26677/.config/herdr-app/gpui-kit.d.ts:21315)、[state.rs:2159](/home/yuming/project_ongoing/herdr_custom/herdr-app/vendor/gpui-kit/crates/base/src/input/base/state.rs:2159)。

需要在 `init` 或事件等有效 host call 中创建 state 和注册事件；不能在 `render` 创建 retained editor，不能保存旧 `cx` 供以后使用。见 [entity_api.rs:432](/home/yuming/project_ongoing/herdr_custom/herdr-app/vendor/gpui-kit/crates/shell/src/engine/quickjs/entity_api.rs:432)、[entity_api.rs:1358](/home/yuming/project_ongoing/herdr_custom/herdr-app/vendor/gpui-kit/crates/shell/src/engine/quickjs/entity_api.rs:1358)、[AGENTS.md:867](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:867)。

焦点有两层，不能混为一谈：

- **鼠标进入原生编辑器**：源码 Editor wrapper 的左键处理直接调用 native state 的 `focus`；这是静态确认，真人键盘输入未测。见 [editor.rs:41](/home/yuming/project_ongoing/herdr_custom/herdr-app/vendor/gpui-kit/crates/shell/src/materialize/components/editor.rs:41)。
- **pane 导航/键盘返回**：`mod.json` 可设 `focusable:true`，通过 `nextCommand()` 收到 `focus`，一般 mod 用自己的 focus handle。见 [AGENTS.md:781](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:781)。但安装版 **EditorState 没有导出 `focus()` 方法**，JS wrapper 也只有值、事件、释放操作；不能照 InputState 示例调用 `this.code.focus()`。导航焦点自动进入编辑器、关闭 popup 后恢复插入光标、快捷键命中哪个 editor 副本，均需实际窗口验证。见 [gpui-kit.d.ts:21430](/mnt/c/Users/26677/.config/herdr-app/gpui-kit.d.ts:21430)、[quickjs/mod.rs:7030](/home/yuming/project_ongoing/herdr_custom/herdr-app/vendor/gpui-kit/crates/shell/src/engine/quickjs/mod.rs:7030)。

源码已有测试涵盖原生编辑态、change 回调和 readonly 选择/复制；本轮只阅读这些测试，未运行。见 [render.rs:5683](/home/yuming/project_ongoing/herdr_custom/herdr-app/vendor/gpui-kit/crates/shell/src/tests/render.rs:5683)。

## 本机读取与保存：支持范围及冲突保护

安装版接口是 `readTextFile(path, { on? })` 和 `writeTextFile(path, text, expected)`。后者第三个参数是**上一次读到的完整文本**，不是 options；`null` 表示新建文件。调用桥没有解析远端写入选项，而是始终交给本机 `mod_files::write_text`。见 [herdr.d.ts:23](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:23)、[mods.rs:910](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:910)。

本机实现直接对传入的 `Path` 调用 `std::fs`，**没有把项目路径限制在 App home 或用户 home 内**；访问仍受当前 Windows 用户和文件系统权限约束。这与通用 `fs/promises` 是不同通道：后者通过 sandbox capabilities 被设为 home 下可读、App home 下可写。不能把 `fs/promises` 的写入限制错误套到 `herdr.writeTextFile`。见 [mod_files.rs:10](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mod_files.rs:10)、[mod_files.rs:26](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mod_files.rs:26)、[mods.rs:1134](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:1134)。

保存实现静态确认：

1. 读取和待保存文本均限 **1 MiB**；本机读取要求有效 UTF-8。缺失文件返回 `null`，其他错误拒绝。见 [mod_files.rs:7](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mod_files.rs:7)。
2. 写入串行化，先比较当前文件全文与 `expected`；不匹配则拒绝。新建通过 `create_new`，避免静默覆盖已有文件。见 [mod_files.rs:26](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mod_files.rs:26)。
3. 已有文件先解析符号链接目标，在同目录创建临时文件、复制 Rust 所暴露的 permissions、写入，再比较一次旧文本，最后 rename 替换；清理临时文件。见 [mod_files.rs:47](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mod_files.rs:47)、[persist.rs:7](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/persist.rs:7)。

这里可称为基于旧文本的乐观冲突检查与原子替换；**不能宣传成对所有外部 writer 都严格线性的文件 CAS**：外部程序不共享进程内锁，最后一次比较与 rename 之间仍有竞争窗口。这是从实现得出的边界推断。原子替换也不证明 UNC 上的 Linux ownership、mode、ACL、硬链接及文件监听全部保真；本轮没有相关运行验证。

## Windows 窗口访问 WSL/远端：三条通道

| 项目所在地与通道 | 读取 | 保存 | 当前判断 |
| --- | --- | --- | --- |
| Windows 本机盘，例如 `C:\work\repo` | `readTextFile(WindowsPath)` | `writeTextFile(WindowsPath, draft, baseline)` | 静态接口直接支持；需普通文件保存端到端验证 |
| WSL Linux 文件，通过 `\\wsl$\<distro>\...` / `\\wsl.localhost\<distro>\...` | 作为 Windows 可见路径尝试本机 API | 作为 Windows 可见路径尝试本机 API | 微软支持 UNC 访问；Herdr 保存替换与元数据语义未验收 |
| WSL/远端已注册为 Core machine | `readTextFile(LinuxPath, { on: machine })` | 现有 writeTextFile 无 `on`；需要执行目标机器上的保存逻辑 | 静态可组合；保存适配、故障恢复、冲突处理未实现/未验证 |

前两行的 Herdr 依据是 [mod_files.rs:10](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mod_files.rs:10)；第三行依据是 [mods.rs:862](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:862)、[mods.rs:918](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:918)。Windows 不会因为 pane 属于 WSL 项目就把裸 `/home/...` 自动解释为该发行版文件；应明确选择 Windows UNC 路径或目标机器上的 Linux 路径。这是调用链边界推断。

**同机 WSL 不必一律走远端 exec。** 本轮 Windows `check` 已经从 `\\wsl.localhost\Ubuntu\tmp\...\editor-probe` 加载了探针模块，证明该二进制在当前环境能经 UNC 读取这组 WSL 文件；它仍没有测试 `readTextFile` 和 `writeTextFile`。同机 WSL 候选可以先映射到 UNC，尝试本机文件 API；真正远端、且没有映射到 Windows 可见文件系统的项目，才需要另选 Core/命令等传输通道。见[原始检查结果](herdr-editor-pane-probe/result-windows-0.1.13.json)。

微软文档明确支持通过 `\\wsl$` 查看 Linux 文件系统，以及用 `wsl.exe` 从 Windows 执行 Linux 命令；WSL 项目通常仍宜存放在 Linux 文件系统。经 `\\wsl$` 的访问采用该发行版默认用户权限，新建文件使用默认 umask。上述事实支持 UNC/`wsl.exe` 两类适配方向，但不证明 Herdr 在该通道上的安全保存已成立。来源：[跨文件系统访问](https://learn.microsoft.com/en-us/windows/wsl/filesystems)、[WSL 文件权限](https://learn.microsoft.com/en-us/windows/wsl/file-permissions#accessing-linux-files-from-windows-using-wsl)。

这里 `on` 是 **Core 已登记的 machine 名**，不是 SSH 地址或 WSL distro 名的通用别名。App 把它转成 `hc exec --json --on <machine> ...`；Core 文档要求通过 SSH 或无交互、双向字节透明的 `--via` 通道接入目标 hc。没有登记目标机器时，不能仅传 `on:"Ubuntu"` 就假定成功；本轮未新增 machine、未启动目标 Core。见 [mods.rs:810](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:810)、[machines.md:8](/home/yuming/project_ongoing/herdr_custom/herdr-core/docs/machines.md:8)、[machines.md:33](/home/yuming/project_ongoing/herdr_custom/herdr-core/docs/machines.md:33)。

### `exec` 能做保存适配，但没有现成的保存协议

安装版 `exec(command, argv, { cwd, on })` 可在本机或目标机器执行程序，声明有 30 秒和 8 MiB 输出界限。远端读取目前也是通过该链路执行 `cat -- path`，在无法启动 cat 时尝试 Windows `cmd /c type`。远端读取非零退出会变成 `null`，输出用有损 UTF-8 解码；因此远端 `null` 不足以区分“不存在”和“权限/命令失败”，不应据此盲目转入新建保存。见 [herdr.d.ts:10](/mnt/c/Users/26677/.config/herdr-app/herdr.d.ts:10)、[mods.rs:862](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:862)。

**传输文本是一个实际适配缺口。** App 的 `exec` options 没有 stdin，源码本机子进程明确使用 `Stdio::null()`；远端 wrapper 同样没有传入 stdin/input。不能写 `exec("tee", ...)` 后期望 mod 把编辑缓冲区流入 stdin。小文本可作为参数交给安全的目标端脚本；完整文件则还需处理 argv 长度/转义、编码、分块或 staging、远端依赖、失败重试和旧文本校验，均属未验证的实现方案。见 [mods.rs:767](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:767)、[mods.rs:810](/home/yuming/project_ongoing/herdr_custom/herdr-app/src/mods.rs:810)、[Core ExecParams:614](/home/yuming/project_ongoing/herdr_custom/herdr-core/crates/herdr-core/src/api/types.rs:614)。

对照 Core 源码已有 `hc file read/write/edit`；其中 write 接收管道内容、edit 以旧文本精确替换。它们可作为后续适配的研究材料，但不等于 App 已导出跨机全文 CAS 写入，且本轮未核对实际运行 Core 的命令版本，也未调用。见 [commands.md:137](/home/yuming/project_ongoing/herdr_custom/herdr-core/docs/commands.md:137)。

## Files mod 的既有能力（复用方案已排除）

现有 Files 是**懒加载文件树与只读预览**：能根据当前空间/终端取得 `cwd/on`，Windows 本机用 PowerShell 列目录，其他机器优先 `sh`，并把 `on` 传给文件读取。目录每层最多 500 项、总计 5000 项；本机使用 watch，远端依赖定时刷新。见 [main.js:1](/mnt/c/Users/26677/.config/herdr-app/mods/files/main.js:1)、[main.js:16](/mnt/c/Users/26677/.config/herdr-app/mods/files/main.js:16)、[main.js:48](/mnt/c/Users/26677/.config/herdr-app/mods/files/main.js:48)。

预览明确 `readonly:true`，并把超过 400000 个 JS 字符的内容截断后追加说明。**不能只把 readonly 改成 false 后增加保存按钮**，否则可能把截断的预览写回原文件；还缺 baseline、脏状态、保存失败保留草稿、切换文件保护以及远端写入通道。见 [main.js:130](/mnt/c/Users/26677/.config/herdr-app/mods/files/main.js:130)。这些是后续实现必须解决的差距，不是本轮已完成能力。

指南正式支持 `mod.clone {name:"files", as:"my-files"}`：克隆由用户维护、不被升级替换，自身资源路径会被改写；改 shipped Files 会在启动时被迁移/恢复。该能力只说明过去考虑的扩展方式受到支持；用户当前已排除此方案，后续不以克隆 Files 或复用其浏览逻辑为前提。见 [AGENTS.md:183](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:183)。

## 本轮运行验证与仍待验证事项

主任务在独立临时 App home 运行 Windows 安装版 `check <probe>`，使用 `WSLENV` 显式传递指向隔离目录的 UNC `HERDR_APP_HOME`。退出码 0，stdout 为 `check passed`。保留材料：[探针代码](herdr-editor-pane-probe/main.js)、[结果 JSON](herdr-editor-pane-probe/result-windows-0.1.13.json)、[复现与范围说明](herdr-editor-pane-probe/README.md)。原始临时现场为 `/tmp/herdr-editor-feasibility-jmn4q10k/`，后续可能被系统清理，以仓库内材料为准。

该探针确认 `EditorState.new({readonly:false, language:"rust", value})`、`value()`、`set_value()`、注册 `change` handler 返回成功，以及 `Editor.new(...).size_full()` 的初始 materialization。**没有验证 change handler 因真人输入实际触发**。`check` 官方说明也限定为初始描述与 eager native elements，不执行完整布局、deferred renders 或后续 async 状态。见 [AGENTS.md:54](/mnt/c/Users/26677/.config/herdr-app/AGENTS.md:54)。

按更新后的要求，后续候选验证还必须包含真实代码文件的可见语法高亮；设置了 `language` 或 `syntax` 参数不等于实际效果已验收。选择编辑器后再验证输入与文件保存，不用纯文本内存缓冲操作代替代码编辑器验证。

后续若决定推进，需要在隔离环境验证的最小闭环为：打开实际独立 pane → 鼠标/键盘输入 → change 读取完整缓冲区 → 保存普通本机 UTF-8 文件 → 外部修改后拒绝覆盖并保留草稿 → 同一流程走选定 WSL 通道。还需核对 tab/pane 切换后的焦点与未保存内容、UNC 替换的 Linux 元数据语义，或远端 exec 断线/超时与保存冲突。本轮没有执行这些步骤，结论停在“现有扩展路径有依据、WSL 保存适配需验证”。
