# Herdr 专用 WezTerm 与目录级 CLI 启动设计

> Status: Current

## 背景

Herdr 负责持久化终端 pane、Agent 进程和工作区状态，但它运行在终端模拟器内部。Windows Terminal 已经承担日常终端工作，并拥有既定的 pane、tab 和复制粘贴快捷键；为 Herdr 解绑 Windows Terminal 的整套快捷键会破坏现有使用习惯。

本设计使用独立安装的 WezTerm 承载 Herdr。WezTerm 只提供 Windows 窗口、终端渲染、输入传递和剪贴板，不再承担另一套终端工作流。项目级启动通过 WSL 命令 `herdr-open <目录>` 完成：一个目录确定性地对应一个 WezTerm 窗口和一个 Herdr named session。

主观上的长期保留或卸载决定不属于本次完成条件。本次只建立可以真实试用的技术闭包。

## 目标

1. 在 Windows 安装 WezTerm，并把它配置为 Herdr 专用终端宿主。
2. 从 WSL 使用 `herdr-open <目录>` 打开指定目录。
3. 一个规范化目录对应一个独立 WezTerm 窗口和一个独立 Herdr named session。
4. 再次打开同一目录时激活已有窗口，不创建共享同一 Herdr 视图的第二个 WezTerm 窗口。
5. 不同目录可以同时拥有互不影响的 Herdr workspace、tab、pane、焦点和 Agent 运行状态。
6. Herdr 快捷键立即对齐现有 Windows Terminal 肌肉记忆。
7. 把 WSL 中的 Herdr 全局配置纳入当前 chezmoi 仓库。

## 非目标

- 不保证自动切换到已有窗口所在的 Windows 虚拟桌面。
- 不实现依赖 HWND 或 Windows 未公开虚拟桌面接口的辅助程序。
- 不创建 Windows 快捷方式、开始菜单入口或 Explorer 右键菜单。
- 不从 Herdr TUI 内创建窗口级 named session。
- 不让直接点击 WezTerm、直接运行 `wezterm start` 等入口具备 `herdr-open` 的目录查重语义。
- 不保证用户绕过 `herdr-open`、手动连接同一 named session 时仍只有一个客户端。
- 不在本次把 Windows 原生配置纳入 chezmoi，也不修改当前“Windows 禁止 apply”的仓库边界。
- 不自动停止、删除或回收旧 Herdr session。
- 不自动识别和重启卡死的 Herdr 客户端或 server。
- 不在本次决定 WezTerm 是否成为长期保留的 Herdr 宿主。

## 约束

- WSL 分发版固定为 `Ubuntu`，默认用户为 `yuming`。
- Herdr 0.8.0 位于 `/home/yuming/.local/bin/herdr`。
- 通过 `wsl.exe --exec herdr` 启动时不能依赖交互式 shell PATH；所有 Windows 发起的 Herdr 启动使用绝对二进制路径。
- 当前 chezmoi source 只支持 Linux Server / WSL。Windows `.wezterm.lua` 可以在本次创建和验证，但不进入仓库 target，也不通过 chezmoi apply。
- Herdr session 运行状态、socket、日志和恢复数据不纳入版本控制。

## 组件职责

```text
WSL shell
└── herdr-open <directory>       路径解析、身份生成、查重和启动协调
    ├── wezterm.exe cli          查询和激活已有 WezTerm 窗口
    └── wezterm.exe start        创建新的 Windows 窗口
        └── wsl.exe              进入 Ubuntu 和指定 Linux 目录
            └── herdr --session  创建或连接独立 Herdr named session
```

WezTerm 可以使用一个 GUI/mux 进程承载多个 Windows 窗口，但不得使用 `--always-new-process`。共享 WezTerm GUI 进程不代表共享 Herdr 视图；Herdr 的隔离边界是 named session。

## 启动器运行前提

`herdr-open` 是 WSL 专用入口，而不是通用 Linux 脚本。它必须在获取锁或创建窗口之前完成环境预检：

- 当前环境确实是 WSL，并且 Windows interop 可用。
- `realpath`、`sha256sum`、`flock` 和 `jq` 可用。
- 安装后的 `wezterm.exe` 可以从 WSL 调用。
- `/home/yuming/.local/bin/herdr` 存在且可执行。

任一条件不满足时，启动器在 stderr 给出缺失项和修复方向并返回非零退出码，不进入窗口查询或创建流程。这样同一个 chezmoi source 即使被渲染到 Linux Server，也不会误尝试启动 Windows 程序。

## 目录身份

`herdr-open` 接受且只接受一个目录参数：

```bash
herdr-open .
herdr-open /home/yuming/project/backend
```

处理规则：

1. 参数必须指向已经存在的目录。
2. 使用 `realpath` 转换为绝对规范路径。
3. 始终使用传入目录本身，不查找或提升到 Git repository/worktree 根目录。
4. 符号链接解析到实际目标，因此同一实际目录的相对路径、绝对路径和符号链接入口映射到同一身份。
5. 目录移动或重命名后视为新身份；旧 session 保留，等待用户显式处理。

Linux `realpath` 不保证统一 `/mnt/c` 路径中字母的大小写。第一版不增加 NTFS 大小写探测；使用正常 shell 补全产生的规范路径。

## Session 和窗口标识

规范路径确定性地产生两个内部标识：

```text
Herdr session ID:       <ascii-slug>-<12-hex-path-hash>
WezTerm workspace ID:   herdr-<session-id>
```

- slug 来自目录 basename，经 Herdr session 名称允许字符集清洗；没有可用 ASCII 字符时使用固定 fallback。
- path hash 使用规范路径的 SHA-256 前 12 位。
- Herdr session ID 必须满足最长 64 字节以及 ASCII 字母、数字、点、下划线、连字符限制。
- 哈希提供身份唯一性；slug 只提供可读性，因此不需要永久映射数据库。
- 窗口标题使用 `Herdr — <原始目录 basename>`，与内部 ASCII 标识分离，保留中文目录名的可读性。

相同路径始终得到相同标识；同名但路径不同的目录得到不同标识。

## 已有窗口发现和激活

启动器通过以下命令获取 WezTerm 管理的 pane 列表：

```bash
wezterm.exe cli list --format json
```

按精确的 WezTerm workspace ID 匹配：

- 没有匹配项：进入新窗口创建流程。
- 一个匹配项：使用对应 `pane_id` 调用 `wezterm.exe cli activate-pane`。
- 多个匹配项：报告状态异常，不猜测保留对象，不创建更多窗口。

查询结果必须先分类：有效 JSON 才能参与匹配；明确表示 WezTerm GUI/mux 尚未运行的结果等价于“当前没有窗口”，允许首次创建；其他非零退出、无效 JSON 或连接错误一律视为发现失败。发现失败时返回错误，不把“无法确认是否已有窗口”误判为“没有窗口”。

找到已有窗口时，stdout 输出完整提示：

```text
herdr-open: 该目录的 Herdr 窗口已经存在，已请求激活：<absolute-path>
```

激活命令成功时退出码为 0。激活命令失败时，stdout 仍说明窗口已经存在，具体错误写入 stderr 并返回非零退出码；禁止退化为创建第二个窗口。

`activate-pane` 只作为 WezTerm 激活请求。Windows 是否把其他虚拟桌面的窗口切换到当前桌面不属于本次保证和验收范围。

## 并发控制

每个规范路径使用独立的临时 `flock`：

```text
<path-hash> -> /tmp/herdr-open-<path-hash>.lock
```

- 同一目录的多个启动请求串行执行。
- 不同目录使用不同锁，可以并行启动。
- 锁随文件描述符释放；空锁文件不是持久状态，不需要清理任务。
- 获取锁和等待本次窗口完成注册使用有界等待，最长 10 秒。
- 超时返回错误，不发出可能创建重复窗口的第二次启动请求。

锁必须覆盖“查询、创建、确认注册”完整临界区。`wezterm start` 返回不等于窗口已经出现在 `wezterm cli list` 中；创建请求发出后，启动器继续在锁内轮询，直到目标 workspace 可见、启动明确失败或超时，然后才释放锁。

workspace 可见后，启动器取得其 `pane_id`，再通过 `wezterm.exe cli set-window-title` 把窗口标题设置为 `Herdr — <原始目录 basename>`。标题以独立 argv 传递，不能从内部 ASCII session ID 反推，因而可以保留中文和空格。设置标题仍属于注册临界区；设置失败时报告错误，但窗口已经存在，后续重试只能发现并激活该窗口，不得再创建一个。

## 新窗口创建

新窗口使用显式程序参数启动；不依赖 WezTerm `default_prog` 提供目录级语义：

```text
wezterm.exe start
  --workspace <wezterm-workspace-id>
  --
  C:\Windows\System32\wsl.exe
  -d Ubuntu
  --cd <absolute-linux-directory>
  --exec /home/yuming/.local/bin/herdr
  --session <herdr-session-id>
```

实现必须以独立 argv 传递参数，不通过拼接后的 `sh -c` 或 PowerShell 命令字符串传递路径。至少覆盖包含空格、中文字符、`/home` 和 `/mnt/c` 的目录测试。

如果对应 Herdr server 已经运行，`--session` 重新连接；如果不存在，Herdr 创建新的 named session，并以指定目录建立初始 workspace。

## WezTerm 配置

Windows 全局配置位于 `%USERPROFILE%\.wezterm.lua`。本次配置：

- 固定初始尺寸约 160 列、48 行，不自动最大化。
- 字体 `MesloLGS NF`，字号 14。
- 隐藏 WezTerm tab bar。
- 禁用 WezTerm 默认快捷键。
- 只显式保留 `Ctrl+Shift+C` 和 `Ctrl+Shift+V` 作为宿主剪贴板快捷键。
- 使用 `CloseOnCleanExit`：子进程正常退出时关闭窗口，异常退出时保留 pane 和错误输出。
- 不安装 WezTerm 插件、主题或额外 mux/domain。
- 不使用 `gui-startup` 编排窗口；重复窗口行为由 `herdr-open` 控制。
- 不使用 `--always-new-process`，确保 `wezterm cli list` 能发现本方案创建的窗口。
- 使用 `format-window-title` 优先显示由启动器显式设置的 mux/window title，避免随后变化的 pane title 覆盖 `Herdr — <原始目录 basename>`。

直接启动 WezTerm 时，`default_prog` 仍只负责启动 WSL 中的 Herdr，不提供目录查重保证。项目级“一目录一窗口”只由 `herdr-open` 承诺。

## Herdr 快捷键

WSL 全局 Herdr 配置由 chezmoi 管理在 `dot_config/herdr/config.toml`，保留现有：

```toml
[ui]
agent_panel_sort = "spaces"
```

快捷键对齐现有 Windows Terminal 使用习惯：

| 行为 | 直接快捷键 | 保留的 Herdr 前缀键 |
|---|---|---|
| 聚焦左 pane | `Alt+Left` | `prefix+h` |
| 聚焦下 pane | `Alt+Down` | `prefix+j` |
| 聚焦上 pane | `Alt+Up` | `prefix+k` |
| 聚焦右 pane | `Alt+Right` | `prefix+l` |
| 向右 split | `Ctrl+Alt+Right` | `prefix+v` |
| 向下 split | `Ctrl+Alt+Down` | `prefix+minus` |
| 关闭 pane | `Ctrl+W` | `prefix+x` |
| 前一个 tab | `Ctrl+Shift+Tab` | `prefix+p` |
| 后一个 tab | `Ctrl+Tab` | `prefix+n` |
| 直接选择 tab 1..9 | `Ctrl+Alt+1..9` | `prefix+1..9` |

Herdr 只原生创建 right/down split，因此不伪造 left split。pane resize 继续使用 `prefix+r`，detach 继续使用 `prefix+q`。

## 生命周期和故障边界

### 正常 detach 或客户端退出

```text
Herdr client 正常退出
→ WezTerm 关闭窗口
→ named session server、pane 和 Agent 继续运行
→ 再次 herdr-open 同一路径时重新连接
```

### 异常退出

```text
Herdr / WSL 非零退出
→ WezTerm 保留窗口和错误信息
→ 再次 herdr-open 发现 workspace 仍存在
→ 激活错误窗口，不自动重启，不创建第二个窗口
```

用户检查错误并手动关闭窗口后，再次执行 `herdr-open`。启动器不实现健康检查、卡死判定、自动杀进程或自动替换窗口。

### Server stop 和系统重启

- `herdr session stop <name>` 才会显式停止对应 named session server 和 pane 进程。
- Windows/WSL 重启后原始进程已经消失；Herdr 只能恢复保存的 workspace、tab、pane、cwd、布局和焦点形状，并对受支持且已有集成元数据的 Agent 尝试原生恢复。
- 本设计不把系统重启后的恢复描述为原进程仍然存活。

## 配置管理边界

### 本次纳入 chezmoi

- `dot_config/herdr/config.toml`
- WSL 可执行脚本对应的 chezmoi source，例如 `dot_local/bin/executable_herdr-open`
- 与上述 WSL target 直接相关的测试和文档

### 本次不纳入 chezmoi

- `%USERPROFILE%\.wezterm.lua`
- Windows Terminal `settings.json`
- Windows 快捷方式和注册表
- WezTerm/Herdr 的窗口、session、socket、日志、缓存和历史状态

本次不修改 `.chezmoiignore` 的 Windows 全忽略规则，也不修改 `AGENTS.md`、`ARCHITECTURE.md` 或 `FORCE_CONSTRAIN.md` 中的部署边界。Windows 配置纳管需要单独的已批准设计规格。

## 验证和完成条件

### 静态与自动验证

- WezTerm 配置可以由已安装版本正常加载。
- `herdr config check` 通过。
- chezmoi 能在临时目标目录渲染 Herdr 配置和 `herdr-open`，不会产生 Windows target。
- `herdr-open` 的路径规范化、标识生成、JSON 匹配、错误输出和锁行为使用可替换的 WezTerm 命令进行自动测试。
- 非 WSL 环境、缺少 Windows interop 或无法调用 `wezterm.exe` 时，在任何窗口副作用发生前失败。
- WezTerm 尚未运行时允许首次创建；其他查询失败、无效 JSON 和重复 workspace 均禁止创建窗口。
- 包含空格、中文、`/home` 和 `/mnt/c` 的目录参数保持完整。
- 并发调用同一路径只发出一次窗口创建请求，并在窗口可见后释放锁。
- 注册成功后使用发现到的 `pane_id` 设置包含原始目录 basename 的窗口标题。

### 真实环境验证

- 从两个不同目录执行 `herdr-open`，得到两个 WezTerm 窗口和两个不同 named session。
- 再次打开同一目录时不增加窗口，只输出提示并请求激活已有窗口。
- 同时启动同一目录不会产生重复窗口。
- 正常 detach 后窗口关闭，再次打开连接到原 session。
- 构造非零退出时窗口保留错误信息。
- Herdr pane 聚焦、split、关闭和 tab 快捷键由 Herdr 接收并按设计工作。
- WezTerm 只截获 `Ctrl+Shift+C` 和 `Ctrl+Shift+V`。

跨 Windows 虚拟桌面自动切换不是完成条件。技术验证通过只表示试用环境准备完成，不表示用户已决定长期保留 WezTerm。

## 回滚

- 卸载 WezTerm 或停止使用 `herdr-open` 不删除任何 Herdr named session。
- 删除或恢复 Windows `%USERPROFILE%\.wezterm.lua` 时保留实施前备份。
- 回退仓库中的 Herdr 配置和 `herdr-open` source，不删除 `~/.config/herdr` 下的 session 运行与恢复状态。
- 不自动执行 `herdr session stop/delete`。

## 后续规格

以下内容如需继续，分别建立后续 spec：

1. Windows 原生 WezTerm 与 Windows Terminal 配置纳入 chezmoi。
2. Explorer 右键菜单、Windows 快捷方式或项目选择器。
3. Herdr TUI 内部的新窗口入口。
4. Windows 虚拟桌面切换辅助程序。
5. 基于实际试用结果决定是否长期保留专用终端模拟器。
