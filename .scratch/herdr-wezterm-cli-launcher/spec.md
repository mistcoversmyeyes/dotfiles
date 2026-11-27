# Herdr 专用 WezTerm 与目录级 CLI 启动设计

Spec status: Current

Source: `docs/specs/2026-08-17-herdr-wezterm-cli-launcher-design.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

> Status: Current
>
> Revised: 2026-08-20

## 背景

Herdr 负责持久化终端 pane、Agent 进程和工作区状态，但它需要一个终端模拟器承载客户端。Windows Terminal 已经承担日常终端工作，并拥有既定的 pane、tab 和复制粘贴快捷键；为 Herdr 解绑 Windows Terminal 的整套快捷键会破坏现有使用习惯。

本设计使用独立安装的 WezTerm 承载 Herdr。WezTerm 只提供 Windows GUI 窗口、终端渲染、输入传递和剪贴板，不承担 Herdr 工作区持久化。项目级入口是 WSL 命令 `herdr-open <目录>`。

早期设计错误地把 WezTerm mux pane/workspace 当作目录的持久窗口身份，导致“Herdr named session 仍存在但 GUI 已关闭”被误判为窗口仍存在。本次修订删除该模型，以 Herdr named session 作为唯一持久状态，以 Win32 顶层窗口作为活跃 GUI 的权威状态。

## 核心不变量

```text
一个规范目录 <-> 一个确定性的 Herdr named session
一个 Herdr named session <-> 同一时间最多一个活跃 WezTerm GUI 窗口
```

- Herdr named session 是持久工作区，窗口关闭后仍可继续运行。
- WezTerm GUI 窗口是临时 Herdr client；窗口存在与 session 存在是两个独立状态。
- session 存在但没有活跃 GUI 窗口时，`herdr-open` 必须创建新窗口并连接已有 session。
- 只有对应 GUI 窗口已经存在或正在启动时，才禁止创建第二个窗口。
- WezTerm mux pane、workspace、GUI socket 和 `focused_pane_id` 都不是窗口存在性的权威来源。

## 目标

1. 在 Windows 安装 WezTerm，并把它配置为 Herdr 专用终端宿主。
2. 从 WSL 使用 `herdr-open <目录>` 打开指定目录。
3. 一个规范目录确定性地对应一个 Herdr named session。
4. 同一 named session 同时最多拥有一个活跃 WezTerm GUI 窗口。
5. session 存在但窗口不存在时，新建窗口并重新连接该 session。
6. session 的窗口已经存在时，不增加窗口，只请求恢复和置前现有窗口。
7. 不同目录可以同时拥有互不影响的 Herdr workspace、tab、pane、焦点和 Agent 运行状态。
8. Herdr 快捷键立即对齐现有 Windows Terminal 肌肉记忆。
9. 把 WSL 中的 Herdr 全局配置和 `herdr-open` 纳入当前 chezmoi 仓库。

## 非目标

- 不保证自动切换到已有窗口所在的 Windows 虚拟桌面。
- 不实现依赖 Windows 未公开虚拟桌面接口的常驻辅助程序。
- 不保证 Windows 会接受后台进程的 `SetForegroundWindow` 请求。
- 不创建永久 Windows 快捷方式、开始菜单入口或 Explorer 右键菜单。
- 不从 Herdr TUI 内创建窗口级 named session。
- 不让直接点击 WezTerm、直接运行 `wezterm start` 等入口具备 `herdr-open` 的目录查重语义。
- 不保证用户绕过 `herdr-open`、手动连接同一 named session 时仍只有一个客户端。
- 不在本次把 Windows 原生配置纳入 chezmoi，也不修改当前“Windows 禁止 apply”的仓库边界。
- 不自动停止、删除、回收或判断 Herdr named session 健康状态。
- 不在本次决定 WezTerm 是否成为长期保留的 Herdr 宿主。

## 固定约束

- WSL 分发版固定为 `Ubuntu`，默认用户为 `yuming`。
- Herdr 位于 `/home/yuming/.local/bin/herdr`，最低支持版本为 0.8.2。
- Windows 侧使用已安装的 WezTerm stable `20240203-110809-5046fc22`。
- Windows 发起的 Herdr 启动必须使用 `wsl.exe` 和 Herdr 绝对路径，不能依赖交互式 shell PATH。
- 当前 chezmoi source 只支持 Linux Server / WSL。Windows `.wezterm.lua` 可以创建和验证，但不进入仓库 target，也不通过 chezmoi apply。
- Herdr session 运行状态、socket、日志和恢复数据不纳入版本控制。
- 所有 Windows interop 调用必须串行；并行 Win32/PowerShell 探测会放大 WSL vsock 争用，不得用作生产启动路径。

### Herdr 版本与 OSC 兼容性

Herdr 0.8.0 会在 WSL 下发送完整 OSC 4 调色板查询；WezTerm 经 ConPTY 返回的分片可能被错误转发到 Herdr pane 内的 shell，表现为随机的 palette index、`rgb:` 或截断控制序列。Herdr 0.8.2 已在上游修复该问题：<https://github.com/herdrdev/herdr/releases/tag/v0.8.2>。

这是 Herdr 运行时依赖约束，不是 launcher 时序问题。不得通过先启动交互式 zsh、增加固定延时、过滤终端输入或修改 WezTerm pane 生命周期来掩盖故障。升级可以停止 Herdr server，但不得删除 named session 或其恢复数据；升级后由下一次 `herdr-open` 启动新 server 并连接原 session。

## 组件职责

```text
WSL shell
└── herdr-open <directory>
    ├── 路径规范化和确定性 session 身份
    ├── 每目录并发锁
    └── Windows PowerShell / Win32
        ├── 枚举、恢复和置前已有顶层窗口
        └── Start-Process wezterm-gui.exe
            └── wsl.exe -d Ubuntu --cd <directory>
                └── herdr --session <session-id>
```

- `herdr-open` 负责身份、查重、并发和错误分类。
- Win32 顶层窗口和其进程负责表示活跃 GUI 状态。
- 每个活跃 Herdr 窗口使用一个独立 `wezterm-gui.exe` 进程。
- Herdr named session 负责工作区持久化和恢复。
- 不启动 WezTerm unix mux server，不把 GUI attach 到后台 mux pane。

## 状态模型

每个确定性的 session 只能处于以下一种 launcher 视角状态：

| 状态 | Herdr session | 匹配进程 | 匹配 HWND | `herdr-open` 行为 |
|---|---|---|---|---|
| 尚未创建或已停止 | 不存在 | 0 | 0 | 创建 GUI；Herdr 创建 session |
| 已持久化、无窗口 | 存在 | 0 | 0 | 创建 GUI；Herdr 连接 session |
| GUI 启动中 | 可存在或不存在 | 1 | 0 | 等待该进程注册窗口，不创建第二个进程 |
| GUI 活跃 | 存在 | 1 | 1 | 恢复并请求置前现有窗口 |
| GUI 状态异常 | 任意 | 多个或映射不唯一 | 任意 | 报错并停止，不创建更多窗口 |

`herdr-open` 不需要先调用 `herdr session list` 决定创建还是连接。它始终把确定性的 `--session <session-id>` 传给 Herdr；Herdr 自行创建不存在的 session 或连接已经存在的 session。

## 启动器运行前提

`herdr-open` 是 WSL 专用入口。它必须在获取锁或产生 GUI 副作用前完成：

- 当前环境确实是 WSL，分发版为 `Ubuntu`，用户为 `yuming`。
- `realpath`、`sha256sum`、`flock`、`jq` 和有界超时工具可用。
- Windows PowerShell、`wsl.exe` 和 `wezterm-gui.exe` 存在。
- `/home/yuming/.local/bin/herdr` 存在且可执行。
- WSL -> Windows PowerShell 的最小无副作用调用成功。
- Windows -> WSL 的 `wsl.exe -d Ubuntu --exec /usr/bin/true` 健康检查成功。

任一检查失败时，在 stderr 报告失败边界并返回非零；不得创建窗口。`UtilAcceptVsock ... failed 110` 属于 interop 失败，不得被误报为 WezTerm 或 Herdr 启动失败。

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
4. 符号链接解析到实际目标；同一实际目录的相对路径、绝对路径和符号链接入口映射到同一身份。
5. 目录移动或重命名后视为新身份；旧 session 保留，等待用户显式处理。

Linux `realpath` 不保证统一 `/mnt/c` 路径中字母的大小写。第一版不增加 NTFS 大小写探测，使用正常 shell 补全产生的规范路径。

## Session 和窗口标识

规范路径确定性地产生以下标识：

```text
path hash:             <64-hex SHA-256>
Herdr session ID:      <ascii-slug>-<12-hex-path-hash>
Win32 window class:    herdr-<12-hex-path-hash>
WezTerm workspace ID:  herdr-<session-id>       # 仅诊断
window title:          Herdr — <原始 basename>
```

- slug 来自目录 basename，经 Herdr session 名称允许字符集清洗；没有可用 ASCII 字符时使用 `workspace`。
- Herdr session ID 最长 64 字节，只含 ASCII 字母、数字、点、下划线和连字符。
- path hash 提供身份唯一性；slug 只提供可读性，不建立永久映射数据库。
- Win32 class 是活跃窗口的机器可读身份，与进程的 `--class` 参数一致。
- 窗口标题保留原始 basename，仅用于用户识别，不作为唯一键。
- WezTerm workspace 只作为诊断标签；它的存在不得阻止新窗口连接已有 Herdr session。

## 活跃窗口发现

PowerShell 使用 Win32 `EnumWindows` 枚举顶层窗口。候选对象必须同时满足：

- `IsWindowVisible(hwnd)` 为真；
- `GetClassName(hwnd)` 精确等于目标 Win32 class；
- `GetWindowThreadProcessId(hwnd)` 得到唯一 PID；
- PID 对应的可执行文件是已批准的 `wezterm-gui.exe`；
- 进程命令行包含同一精确 `--class`、`--workspace` 和 `--always-new-process` 参数。

结果分类：

- 0 个匹配窗口且 0 个匹配进程：允许创建新窗口。
- 0 个匹配窗口且 1 个匹配进程：窗口正在启动或退出；进入有界等待，禁止补开第二个进程。
- 1 个匹配窗口且进程映射唯一：窗口活跃，执行恢复和置前请求。
- 多个匹配窗口、多个匹配进程或 HWND/PID/命令行不一致：状态异常，返回错误，不猜测保留对象。
- Win32 枚举、进程查询或 JSON 传输失败：发现失败，返回错误，不把未知状态当成“没有窗口”。

不得使用 `wezterm cli list`、`--prefer-mux`、`list-clients`、GUI socket、mux pane ID 或 `focused_pane_id` 承担窗口查重。

## 已有窗口恢复和置前

找到唯一窗口后，launcher：

1. 对最小化窗口调用 `ShowWindowAsync(hwnd, SW_RESTORE)`。
2. 调用 `SetForegroundWindow(hwnd)` 请求置前。
3. 使用 `GetForegroundWindow()` 检查 Windows 是否实际接受请求。

无论置前是否成功，都禁止创建第二个窗口。

- 目标 HWND 成为 foreground window：stdout 说明已激活，返回 0。
- Windows 拒绝前台切换：stdout 说明窗口已经存在，stderr 明确说明未能确认置前，返回非零。
- 跨 Windows 虚拟桌面自动切换不属于保证范围。

## 并发和注册临界区

每个规范路径使用独立临时锁：

```text
/tmp/herdr-open-<full-path-hash>.lock
```

- 同一目录的调用串行；不同目录可以并行，但 Windows interop 子调用仍不得并发执行。
- 锁覆盖“Win32 查询 -> Start-Process -> 获得 PID -> 等待匹配 HWND”完整临界区。
- 获取锁和等待 HWND 注册分别使用最长 10 秒的有界等待。
- `Start-Process -PassThru` 返回的 PID 是本次启动中的临时 guard；不是持久目录映射。
- 精确进程存活但 HWND 尚未出现时，后续调用等待该进程；不得因为 Herdr session 已存在或 WezTerm workspace 可见而判定窗口存在。
- 注册超时时，如果精确进程仍存活，报告“窗口仍在启动”并禁止补开；进程已经退出则报告启动失败。下一次调用重新进行 Win32 查询。
- 锁文件为空不代表持久状态，不需要永久清理任务。

所有 Windows interop 子调用另使用进程间全局锁 `/tmp/herdr-open-windows-interop.lock`：

- 每次只在执行一个 PowerShell/Win32 查询、健康检查或 `Start-Process` 调用期间持有全局锁，返回 WSL 后立即释放。
- 目录锁可以覆盖多个 interop 子调用，但任何代码都必须先取得目录锁、再取得全局 interop 锁，不得反向获取。
- 不同目录仍可并行完成路径计算和本地判断，但不会同时进入 WSL/Windows interop。

本设计接受 `Start-Process` 返回、进程注册和窗口实际绘制之间存在短暂不一致；窗口唯一性由目录锁和精确进程 guard 保证，不要求像事务数据库一样提供跨系统崩溃原子性。

## 新窗口创建

新窗口由 Windows PowerShell 使用 `Start-Process -PassThru` 启动独立 GUI 进程：

```text
wezterm-gui.exe start
  --always-new-process
  --no-auto-connect
  --class <win32-window-class>
  --workspace <diagnostic-workspace-id>
  --
  C:\Windows\System32\wsl.exe
  -d Ubuntu
  --cd <absolute-linux-directory>
  --exec /home/yuming/.local/bin/herdr
  --session <herdr-session-id>
```

- 不经过 Explorer 快捷方式，不创建 `.lnk`，不使用 WMI/CIM 创建进程。
- 不先创建 headless WezTerm pane，不使用 `--domain unix --attach`。
- `--always-new-process` 保证每个活跃 session 窗口拥有独立 GUI PID。
- `--no-auto-connect` 防止 GUI 自动连接额外 mux domain。
- PowerShell 调用方返回后，GUI 进程必须继续存活；该性质必须通过真实环境验收。
- 所有参数必须使用与 Windows `CommandLineToArgvW` 兼容的 escaping 规则构造，不能把目录拼入可执行的 PowerShell 或 `cmd.exe` 代码字符串。
- 动态参数通过结构化数据或独立 argv 进入固定 PowerShell 程序；目录、标题和 session ID 不得作为 PowerShell 源码插值。
- 匹配 HWND 注册后，使用 `SetWindowTextW` 设置 `Herdr — <原始 basename>`；已有窗口被再次打开时也重新设置。标题设置失败只给出警告，因为标题不是身份键。
- 至少覆盖空格、中文、单引号、`/home` 和 `/mnt/c` 路径测试。

## 生命周期和故障边界

### 正常 detach、窗口关闭或客户端退出

```text
Herdr client / WezTerm GUI 窗口退出
-> 独立 wezterm-gui.exe 进程消失
-> Herdr named session、pane 和 Agent 继续运行
-> 再次 herdr-open 同一路径
-> Win32 查询确认没有活跃窗口
-> 创建新 GUI client 并连接原 named session
```

Herdr named session 存在绝不是拒绝创建新窗口的理由。

### Herdr / WSL 非零退出

WezTerm 使用 `CloseOnCleanExit`：

- Herdr client 正常退出时关闭窗口。
- Herdr、WSL 或启动命令非零退出时保留窗口和错误输出。
- 保留的错误窗口仍是活跃 GUI 窗口；再次执行 `herdr-open` 只请求恢复和置前，不自动重启或替换。
- 用户检查错误并手动关闭窗口后，再次执行 `herdr-open` 才创建新窗口并连接原 session。

### GUI 崩溃和系统重启

- GUI 进程异常消失后，下一次 `herdr-open` 创建新 GUI client；不据此停止 Herdr session。
- `herdr session stop <name>` 才会显式停止对应 named session server 和 pane 进程。
- Windows/WSL 重启后原进程已经消失；Herdr 只能恢复已保存的 workspace、tab、pane、cwd、布局和焦点形状，并对受支持且已有集成元数据的 Agent 尝试原生恢复。

## WezTerm 配置

Windows 全局配置位于 `%USERPROFILE%\.wezterm.lua`：

- 初始尺寸约 160 列、48 行，不自动最大化。
- 字体 `MesloLGS NF`，字号 14。
- 隐藏 WezTerm tab bar。
- 禁用 WezTerm 默认快捷键。
- 只保留 `Ctrl+Shift+C` 和 `Ctrl+Shift+V` 作为宿主剪贴板快捷键。
- 使用 `CloseOnCleanExit`。
- 不安装 WezTerm 插件、主题或额外 mux/domain。
- 不使用 `gui-startup` 编排窗口。
- 不配置 `unix_domains`、`default_gui_startup_args = { 'connect', ... }` 或自动 mux attach。
- 不用动态 pane title、tab title 或 `format-window-title` 的结果承担窗口身份；可见标题由 launcher 在创建和激活时尽力重置。

直接启动 WezTerm 不提供目录查重保证。项目级“一 session 同时最多一个 GUI 窗口”只由 `herdr-open` 承诺。

## Herdr 快捷键

WSL 全局 Herdr 配置由 chezmoi 管理在 `dot_config/herdr/config.toml`，保留 `[ui] agent_panel_sort = "spaces"`，并同时保留 Herdr prefix 键与以下直接按键：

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
| 选择 tab 1..9 | `Ctrl+Alt+1..9` | `prefix+1..9` |

Herdr 只原生创建 right/down split，因此不伪造 left split。pane resize 继续使用 `prefix+r`，detach 继续使用 `prefix+q`。

`Ctrl+Tab` / `Ctrl+Shift+Tab` 仍是预期的 direct bindings，但当前 WezTerm → WSL → Herdr 0.8.2 键盘编码边界尚未通过人工验收；在 [TD-2026-08-20-01](issues/01-direct-tab-key-encoding.md) 关闭前，使用已可靠工作的 `prefix+n` / `prefix+p` 切换 tab。本规格不包含该技术债的未来修复。

## 独立进程资源成本

2026-08-19 在当前机器和固定 WezTerm 版本上的空闲窗口探测结果：

| 每个独立 GUI 的典型增量 | 测量值 |
|---|---:|
| Working Set | 106–109 MiB |
| Private Memory | 193–196 MiB |
| Dedicated GPU allocation snapshot | 112–123 MiB |
| 5 秒空闲 CPU | 约 0 |

三个窗口实测总量约为 322 MiB Working Set、583 MiB Private Memory 和 359 MiB dedicated GPU allocation。五窗口线性估算约为 536 MiB、972 MiB 和 599 MiB。

该成本是接受独立进程模型的明确权衡，不是硬性资源上限。第一版不增加空闲窗口自动回收；需要更多并发项目窗口时另立性能规格。

## 配置管理边界

### 本次纳入 chezmoi

- `dot_config/herdr/config.toml`
- `dot_local/bin/executable_herdr-open`
- 与上述 WSL target 直接相关的测试和文档

### 本次不纳入 chezmoi

- `%USERPROFILE%\.wezterm.lua`
- Windows Terminal `settings.json`
- Windows 快捷方式和注册表
- Win32 窗口、进程、Herdr session、socket、日志、缓存和历史状态

本次不修改 `.chezmoiignore` 的 Windows 全忽略规则，也不修改 `AGENTS.md`、`ARCHITECTURE.md` 或 `FORCE_CONSTRAIN.md` 中的部署边界。Windows 配置纳管需要单独的已批准设计规格。

## 验证和完成条件

### 静态与自动验证

- WezTerm 配置可以由已安装版本正常加载，且没有 unix domain/auto-attach。
- `herdr config check` 通过。
- chezmoi 能在临时目标目录渲染 Herdr 配置和 `herdr-open`，不会产生 Windows target。
- 路径规范化、确定性 ID、Windows argv escaping 和目录锁有自动测试。
- 目录锁与全局 interop 锁的固定获取顺序有并发测试，任何 interop mock 的同时活动数不得超过 1。
- Win32 枚举使用可替换 JSON fixture 覆盖 0 个、启动中、1 个、多个和查询失败状态。
- session 存在但 Win32 窗口不存在的 fixture 必须进入新窗口创建流程。
- 活跃窗口和启动中进程都必须阻止第二次 `Start-Process`。
- 生产 launcher 不包含 `wezterm cli list`、`--prefer-mux`、`list-clients`、`--domain unix --attach` 或临时 `.lnk` handoff。
- 包含空格、中文、单引号、`/home` 和 `/mnt/c` 的路径保持单一参数。
- 非 WSL、interop 健康检查失败或 Win32 查询失败时，在窗口副作用前失败。

### 真实环境验证

1. 首先证明 WSL -> Windows PowerShell 和 Windows -> `wsl.exe -d Ubuntu --exec /usr/bin/true` 均健康；`UtilAcceptVsock ... failed 110` 未解决时不得继续验收。
2. 从两个不同目录执行 `herdr-open`，得到两个独立 `wezterm-gui.exe` PID、两个不同 HWND/class 和两个不同 Herdr named session。
3. 再次打开同一目录，进程和窗口数不增加；launcher 精确找到原 HWND 并报告置前是否被 Windows 接受。
4. 同时启动同一目录，只产生一个 GUI 进程和窗口。
5. 正常 detach 或手动关闭窗口后，原 Herdr named session 仍存在；再次打开产生新 PID/HWND，并连接原 session。
6. 构造 Herdr/WSL 非零退出，窗口保留错误信息；再次打开只处理该窗口，不创建第二个。
7. 连续执行至少五次冷启动，记录 `Start-Process` 返回 PID 到匹配 HWND 可见的注册耗时；单次必须在 10 秒硬预算内完成，并报告典型耗时，而不是用硬预算冒充正常性能。
8. 手工验证 Herdr pane、split、关闭和 tab 快捷键由 Herdr 接收；WezTerm 只截获复制粘贴。

技术验证通过只表示试用环境准备完成，不表示用户已决定长期保留 WezTerm。

## 从错误实现迁移

当前 mux-first launcher 不符合本规格，必须替换窗口发现和创建主路径，不能继续在其上增加 timeout、client 或 handoff 分支。

- 删除 launcher 对 headless mux pane、unix domain、GUI socket、`list-clients` 和临时快捷方式的依赖。
- 保留目录规范化、确定性 session ID、路径锁、Herdr 参数和快捷键配置中仍符合本规格的部分。
- 迁移期间只可在 PID、argv、workspace 和无 GUI client 证据全部一致时清理旧 WezTerm runtime pane/process。
- 不执行 `herdr session stop/delete`，不删除任何 session、socket、日志或恢复数据。
- 新 launcher 未通过真实环境验收前，不得覆盖已部署入口。

## 回滚

- 回退 `herdr-open` 和 Herdr 配置 source，不删除 Herdr named session。
- 卸载 WezTerm 或停止使用 `herdr-open` 不删除任何 Herdr named session。
- 删除或恢复 Windows `%USERPROFILE%\.wezterm.lua` 时保留实施前备份。
- 不自动执行 `herdr session stop/delete`。

## 后续规格

以下内容分别建立后续 spec：

1. Windows 原生 WezTerm 与 Windows Terminal 配置纳入 chezmoi。
2. 跨 Windows 虚拟桌面切换和可靠 foreground activation。
3. Explorer 右键菜单、永久快捷方式或项目选择器。
4. Herdr TUI 内部的新窗口入口。
5. 大量并发独立 GUI 的资源优化和闲置窗口策略。
6. 基于实际试用结果决定是否长期保留专用终端模拟器。
