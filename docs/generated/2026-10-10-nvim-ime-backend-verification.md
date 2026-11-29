# Neovim 微软拼音后端验证：前置核查

日期：2026-10-10。分支：`feat/nvim-editing-experience`。对应 [实施计划 Task 1](../../.scratch/nvim-editing-experience/history/2026-10-10-nvim-editing-experience.md)。

## 结论

**后续已选择官方 mspy v0.0.4 并完成隔离接入；2026-10-11 已获授权并部署到真实 HOME，人工验收待完成。** 以下“前置核查”保留首次结论，追加执行记录说明其后变化。用户已接受跨窗口／窗格不提供误切保证，并明确授权安装官方文件到 Windows bin。

**首次前置结论：** 已安装的 `im-select.exe` 只操作键盘布局，不能读取微软拼音内部中／英文状态。`im-select-mspy` 支持内部模式，但已核查源码没有绑定调用方窗口或窗格的接口；目前不满足 spec 的目标保护契约。

这是前置核查结果，不是三个终端的实际切换验收。没有执行输入法设置命令，没有修改 Windows 设置或真实 HOME。

## 环境

| 项目 | 本次读取结果 | 边界 |
|------|--------------|------|
| `/usr/bin/nvim` | 同一 AppImage 临时解包执行得到 `NVIM v0.11.4`、LuaJIT 2.1.1741730670 | 沙箱内默认执行因缺 `/dev/fuse` 失败；随后脱离沙箱执行同一 `nvim --version` 正常得到 0.11.4，未修改安装，日常环境未复现该启动故障 |
| LazyVim | `15.15.0`；commit `83d90f339defdb109a6ede333865a66ffc7ef6aa` | 已安装源码与本分支 lock 一致 |
| Windows Terminal | `1.22.11141.0` | Windows 包元数据读取，不是按键验收 |
| WezTerm | `20240203-110809-5046fc22` | `wezterm.exe --version` |
| Windows | `10.0.22631.0` | 只读 OSVersion |
| 输入配置 | `zh-Hans-CN`，微软拼音 TIP；语言列表中未列出独立英语键盘 | `Get-WinUserLanguageList` 读取 |
| 现有工具 | `C:\Users\26677\bin\im-select.exe` | PATH 与 bin 盘点；无参数调用成功 |
| mspy 工具 | PATH、bin、Downloads 和已检查的常见安装位置未发现 | 部分受保护目录不可读，不能宣称整台机器绝无安装；未安装／执行下载的候选工具 |

版本核查使用 `APPIMAGE_EXTRACT_AND_RUN=1 /usr/bin/nvim --version`，只改变本次进程的启动方式。隔离编辑探针的 XDG state/cache/data/config 均在 `/tmp`，没有加载真实 HOME 的完整启动配置或安装插件。

## 已安装 im-select：源码与只读执行

- 文件 SHA-256：`e66f0a6e30b9f20787c7d4a1c57b8f2b518d36c1c7cbdbbb6220d51226ddd0b6`。
- 与核查时 [上游 x64 文件](https://github.com/daipeihust/im-select/blob/9cd5278b185a9d6daa12ba35471ec2cc1a2e3012/win/out/x64/im-select.exe) hash 一致。
- [相应源码](https://github.com/daipeihust/im-select/blob/9cd5278b185a9d6daa12ba35471ec2cc1a2e3012/win/im-select/im-select/im-select.cpp)：读取 `GetForegroundWindow` 所在线程的 `GetKeyboardLayout`，返回低 16 位语言 ID；设置使用 `WM_INPUTLANGCHANGEREQUEST`。没有读取拼音内部 conversion/open 状态。
- WSL argv：`["/mnt/c/Users/26677/bin/im-select.exe"]`；5 次输出均为 `2052\r\n`，exit 0，stderr 空。

| 次数 | 只读耗时（ms） |
|------|----------------|
| 1 | 69.74 |
| 2 | 59.22 |
| 3 | 85.78 |
| 4 | 52.23 |
| 5 | 43.88 |

中位数 59.22 ms，最大值 85.78 ms。这里只测无参数布局读取和 WSL interop 开销；不能当作微软拼音模式切换性能，不能代替每终端 20 次的最终验收。原始输出见 [只读日志](2026-10-10-nvim-ime-layout-read.jsonl)。

`2052` 表示中文布局，不等于“目前一定会输入中文”；不能把它直接映射为本计划的 `chinese` 状态。

## mspy：源码能力边界

核查 [elsejj/im-select-mspy main.cc](https://github.com/elsejj/im-select-mspy/blob/f7ecfc210fa4994ad7b8ba46292a1d8ee5690ac3/main.cc) 与 [README](https://github.com/elsejj/im-select-mspy/blob/f7ecfc210fa4994ad7b8ba46292a1d8ee5690ac3/README.md)。

- 无模式参数时，通过 UIAutomation 读取任务栏／输入法工具栏指示器的模式名。
- 给出模式参数时，比较指示器状态，再以 `SendInput` 模拟默认 Shift（或 `-k` 指定键）切换。
- CLI 参数包含模式、快捷键、任务栏／工具栏名称与匹配规则，没有调用方窗口、进程或终端窗格标识。
- 读取和发送期间没有目标窗口复核，也没有确认切换后的实际状态；成功返回不能单独证明输入模式已改变。

**从源码推导的限制：** 若读取后、模拟按键前用户切换了应用或窗格，按键接收目标可能改变。Neovim 丢弃过期回调只会避免写错 Lua 状态，无法撤回外部进程已发送的按键。此处没有人为制造误切；它是接口／源码审计结论，不是本机 mspy 实测失败。

## 后续分界

1. 保持原目标保护要求：暂不实现 Task 2/3 的输入法接入；先完成独立的编辑速查和能力核查，后端继续待定。
2. 如果用户明确接受焦点竞争限制，需要先修改 spec，并由用户提供／安装 mspy 工具，再在三个终端验证实际输出、恢复和延迟；依然不能用文档代替实测。

用户随后明确接受不提供跨焦点保证，规格已同步更新；后端的模式、失败和切换顺序验证继续保留。

## 后续执行：已授权安装与真实终端探针

- 官方版本：[v0.0.4](https://github.com/elsejj/im-select-mspy/releases/tag/v0.0.4)，发布资产 `im-select-mspy.x64.exe`，104448 字节。
- 安装目标：`C:\Users\26677\bin\im-select-mspy.exe`，WSL 路径 `/mnt/c/Users/26677/bin/im-select-mspy.exe`，已在 PATH；未覆盖原 `im-select.exe`。
- SHA-256：`719d34de4b11e5a7926ed82f2666d59d9c95373026a39603d88bb7680917694c`；本地下载与安装文件一致。发布 API 未提供 digest，此 hash 是本地记录，不宣称上游提供签名／校验值。
- 实际读取输出 `中文模式\r\n`；设为英文 argv 追加 `英语模式`，再读取为 `英语模式\r\n`；设中文同理。后端仅按明确模式名解析，`2052` 属于错误输出。
- 五次内部模式只读调用：中位数 101.62 ms、最大 103.14 ms，原始 [mspy 日志](2026-10-10-nvim-ime-mspy-read.jsonl)。
- 独立 [Windows Terminal 探针](2026-10-10-nvim-ime-windows-terminal.jsonl)与 [WezTerm 探针](2026-10-10-nvim-ime-wezterm.jsonl)：读取 → 设英文 → 读回 → 设中文 → 读回均通过，finally 恢复初始模式并读回确认；临时窗口进程已退出。
- argv 输出与耗时均保留；VS Code 集成终端尚未做该探针，三个终端的物理按键与实际 Neovim 中文交互均待人工验收。

Lua 后端通过 `vim.system` 的 argv 数组调用 PATH 工具，每个进程超时 1500 ms；非零退出、无法识别输出、设置后读回不匹配都返回错误。设置后读回额外增加一次外部调用；例如本次 WT 的设英文＋读回耗时合计 205.45 ms，退出输入另需一次读取来保存偏好，完整链路不能按“一次约 100 ms”报告。该实现异步，避免同步阻塞 Neovim；输入法切换仍需时间，不能保证 Esc 后极短间隔的下一个物理按键已处于英文，必须实测。
