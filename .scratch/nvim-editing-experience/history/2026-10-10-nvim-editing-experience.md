# Neovim 通用编辑与中文输入体验 Implementation Plan

Record status: Implemented in topic; three-terminal manual acceptance pending

Source: `docs/exec-plans/active/2026-10-10-nvim-editing-experience.md` @ `88209a511edd0f5757d2b136ab8c131e4fc8104c`

> **历史执行记录：** 以下步骤、技能要求、命令及验证结果记录原工作流，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../migration.md)。

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在现有 LazyVim 中实现方便发现的原生编辑操作，以及按文件分别记忆插入／搜索状态的微软拼音切换，以三个终端的中文 Markdown 场景验收。

**Architecture:** 先验证 Windows 输入法后端，再用一个个人 Lua 协调模块管理状态与实际模式事件，一个后端模块封装经验证的命令。复用 LazyVim 的编辑和提示能力；配置只补实际缺口，中文速查与真实验收记录随功能交付。

**Tech Stack:** WSL、现有 Neovim／LazyVim、Lua、Windows 微软拼音、经真实验证的外部输入法工具。

**Spec:** [2026-10-10-nvim-editing-experience-design.md](../spec.md)

**Status:** 2026-10-10 用户已批准书面 spec，确认保留候选存在时的两步 Esc 行为，并选择 Native 实施方式。用户已在 fork session 授权 inline 执行，本计划进入实施；用户接受跨焦点不提供保证，并授权安装官方 mspy；隔离实现与独立审查修复已完成，30 项自动化通过；2026-10-11 已按授权部署三文件到真实 HOME，三终端最终人工验收仍待完成。

## Global Constraints

- 延续现有 LazyVim；原生操作＋按键提示；实际缺口才补配置。
- 按文件，分别记忆插入和搜索状态；首次搜索继承该文件的插入状态。
- 普通模式英文；`:` 命令默认英文，允许用户手动切中文。
- 状态仅保存在本 Neovim 进程内；同文件多窗口共享，临时 buffer 独立，关闭后重新打开按首次使用处理。
- 首次自动切英文前读取实际输入状态；读取失败则停用自动切换。
- 后端缺失、无法读取状态或切换失败时只提示一次，并停用本进程的自动切换；保留正常编辑和手动切换。
- Windows Terminal、WezTerm、VS Code 集成终端均为正式验收场景；每个终端重复 20 次切换，记录中位数与最大值，由用户确认没有明显顿挫。
- 用户已明确选择保留 Esc 现状：无候选一次退出；有候选第一次取消，第二次交给 Neovim 退出。物理 Esc 被输入法取消候选时不属于 Neovim 模式退出；本轮不新增“一次物理 Esc 同时取消候选并退出插入”的平台控制能力。
- 不修改 Windows 全局快捷键、输入法设置或终端配置；Windows 工具安装须单独授权（本次已获准安装官方 mspy 到 `C:\Users\26677\bin`），不执行 Windows chezmoi apply。
- 不修改已安装插件源文件，不维护 Windows 自制二进制或侵入式补丁。
- 本轮不引入全语言 LSP、构建、调试、Markdown 发布／预览／笔记管理、自定义 snippets 或中文分词插件。
- 不修改另一 session 的 VS Code 工作区；实施在 `feat/nvim-editing-experience` worktree 进行，合入目标是 `dev/systemetic-dev-tools-optimize`。合入、push 仍需单独明确授权。

## Review Focus

| 易遗漏场景 | 应有行为 | 所属验证 |
|------------|----------|----------|
| Ctrl+O 暂时普通模式，及 Ctrl+C 绕过部分 Insert 事件 | 以实际模式转换协调英文／恢复状态，不仅监听 InsertLeave | Task 3：实际模式事件测试 |
| 搜索命令行嵌套、输入中 buffer 切换／删除 | 状态写回开始输入的文件，不污染新文件或复用的 buffer | Task 2：归属与生命周期测试 |
| 慢请求未结束即切模式、窗口或终端窗格 | 旧结果不覆盖新意图，不切换其他输入目标 | Task 1：后端焦点验证；Task 2：延迟回调测试；Task 5：实测 |
| 输入法消费候选框的 Esc／Enter | 应用未退出就不切英文，实际退出后再切换 | Task 3：无模式退出事件测试；Task 5：候选实测 |
| 终端吞 Alt+j/k、剪贴板换行或中文显示差异 | 明确实际缺口，替代映射经确认，中文及换行保留 | Task 4：三个终端人工核查 |

## 文件与责任

| 文件 | 操作与责任 |
|------|------------|
| `dot_config/nvim/lua/config/ime.lua` | 新建；进程内状态、请求顺序、模式事件及一次性错误处理 |
| `dot_config/nvim/lua/config/ime_backend.lua` | 新建；经 Task 1 选定的后端，固定命令接口及输出解析，不设计通用插件框架 |
| `dot_config/nvim/lua/config/autocmds.lua` | 修改；调用 `require("config.ime").setup()`，使用独立 autocmd group，重复 source 不增加重复监听 |
| `dot_config/nvim/lua/config/keymaps.lua`、`options.lua` | 只在 Task 4 证明缺口后修改；不批量替换现有默认值 |
| `tests/nvim/test-ime.lua` | 新建；假后端驱动真实协调模块，验证状态、归属、失败和延迟结果 |
| `tests/nvim/test-ime-events.lua` | 新建；无 Windows 副作用的实际 Neovim 模式事件验证 |
| `tests/test-nvim-ime.sh` | 新建；以已验证的 Neovim 执行上述测试，不加载真实 HOME 配置或访问实际输入法 |
| `docs/references/nvim-editing-quick-reference.md` | 新建；一页中文速查，标明模式、按键和实际效果 |
| `docs/generated/2026-10-10-nvim-ime-backend-verification.md` | 实施时创建；后端命令、版本、输出、焦点限制、计时和选型依据 |
| `docs/exec-plans/active/2026-10-10-nvim-editing-acceptance.md` | 实施时创建；三终端验收步骤、实测结果及部署／回滚范围 |

`lazy-lock.json` 不批量更新；若通过验证后确需新增上游插件，只记录这次引入的依赖变化。已有 Esc 接收日志保留，不能当作 Neovim 或另两个终端验收通过。

## Task 1：证明实际后端可用，再确定命令

**Files:** 创建后端验证记录；临时探针只放 `/tmp`，不接入真实配置。

**Interfaces:** 产出唯一选中的后端命令 argv、英文／中文输出及设置参数、焦点竞争限制、明确错误与超时行为，供 Task 2 使用。返回状态规范化为 `"english"`／`"chinese"`；不能识别的输出视为错误。

- [ ] **Step 1：核对实际环境。** 在用户实际使用的三个终端记录 Neovim、LazyVim、终端版本和生效键位。运行 `nvim --version`；若失败，先区分沙箱限制与日常终端故障并单独诊断，不默默换版本或修改安装方式。
- [x] **Step 2：盘点现有 Windows 工具。** 只读检查候选是否已安装及上游接口。若需要用户安装外部工具，给出准确依赖和理由；不自动下载或写 Windows 路径。
- [ ] **Step 3：做隔离后端探针。** 从 WSL 执行候选的读取、设英文、恢复中文；覆盖三个终端、快速切模式，以及切到其他应用／窗格时的目标保护。保留 argv、原始输出、错误和时间。UI 指示与实际能输入的字符必须一致。
- [ ] **Step 4：给出选型判定。** 全部关键场景通过才选定后端并将精确命令写入验证记录。若本进程切换顺序不可控或不适用于某终端，记录具体失败并停止自动切换部分；不以新增自制二进制、改输入法设置或缩小终端范围绕过 spec。
- [ ] **Step 5：提交验证记录。** `docs(nvim): 记录微软拼音后端验证与选型`。该提交不启用自动切换。

**2026-10-10 执行记录：** [前置核查报告](../../../docs/generated/2026-10-10-nvim-ime-backend-verification.md)记录环境、已安装工具、只读计时与源码能力边界。首次核查时没有选定后端；用户随后接受 mspy 的焦点限制并授权安装。Step 1 的三个真实终端、Step 3 的设置／恢复／焦点验收仍未完成。Task 2/3 已完成，安装及 WT/WezTerm 后端探针已通过；三终端物理按键与 VS Code 终端仍需单独验收。

## Task 2：实现可独立测试的状态与后端边界

**Files:** 创建 `ime.lua`、`ime_backend.lua`、`tests/nvim/test-ime.lua`、`tests/test-nvim-ime.sh`；此任务不修改加载入口。

**Interfaces:**

- `ime.new({backend, notify}) -> controller`，用于构造独立实例。
- `backend.read(callback)`：`callback(state, err)`；成功时 state 是 `"english"` 或 `"chinese"`，失败时 state 为 nil。
- `backend.set(state, callback)`：`callback(err)`；nil 表示成功；后端使用用户已接受焦点竞争限制的 mspy；协调层尽力暂停失焦后的新操作，不能撤回已发送按键。使用 argv 执行，不经 shell 拼接。
- `controller:start()`：捕获启动初始状态，随后按当前模式协调；初始读取完成前不强制英文。
- `controller:enter(kind, bufnr)`／`leave(kind, bufnr)`，kind 是 `"insert"`、`"search"`、`"ex"`，并以 `"normal"`／`"terminal"` 表达英文意图／终端手动输入。leave 的 owner 是开始输入时的 bufnr。
- `controller:forget(bufnr)`：结束该 buffer 的记忆，失效其在途操作；`stop()`：失效全部在途请求并停止控制。
- `controller:focus_changed(focused)`：失焦时失效在途操作，保留文件记忆；恢复焦点时按当前实际模式协调；不承诺在途按键的目标绑定。
- 对外仅保留这些小接口；状态和请求标识不写磁盘。异步场景用请求代数及输入 owner 区分，不增加跨进程服务。

- [x] **Step 1：写假后端测试。** 后端读写结果可延迟返回，并记录调用顺序；通知记录可计数。覆盖下表的输入与结果。

假后端将调用保存为 `{op, state?, finish}`，finish 就是 read／set 的回调。`initial_before_english` 的核心断言：

```lua
local c = ime.new({ backend = fake, notify = notify })
c:start()
assert(#fake.calls == 1 and fake.calls[1].op == "read")
fake.calls[1].finish("chinese", nil)
assert(fake.calls[2].op == "set" and fake.calls[2].state == "english")
fake.calls[2].finish(nil)
c:enter("insert", 1)
assert(fake.calls[3].op == "set" and fake.calls[3].state == "chinese")
```

| 测试名 | 场景与断言 |
|--------|------------|
| `initial_before_english` | 初始读取返回中文前没有强制英文；之后第一次插入恢复中文 |
| `per_buffer_insert_search` | A 插入中文、B 插入英文；A 首次搜索中文，后来搜索改英文；再次进入 A 插入仍中文、搜索英文、B 插入仍英文 |
| `owner_and_forget` | A 搜索途中激活 B，结束只更新 A；删除 A 后迟到回调不更新 B 或重开的 A |
| `ex_does_not_overwrite` | `:` 默认英文，手动中文后退出切英文；之后插入和搜索记忆保持原样 |
| `stale_completion` | 旧恢复请求在新英文意图之后返回，不复活旧意图；失效实例的回调不再调度切换 |
| `disable_once` | 缺失、异常输出、读取／设置失败或超时后只通知一次；后续事件不再调用后端 |
| `shared_and_temporary_buffers` | 同 bufnr 多窗口共享；不同临时 buffer 不共享；forget 后重新进入继承初始状态 |

- [x] **Step 2：运行并确认 RED。** `bash tests/test-nvim-ime.sh state`；失败原因应为尚未实现的接口或断言，不是实际 Windows 输入法状态。
- [x] **Step 3：实现协调与后端模块。** 使用每 buffer 两份状态、活动输入 owner、请求代数及停用标志。区分状态读取／记忆更新与最后的设置意图；设置命令串行执行，完成后只提交最新仍有效的意图，不能仅靠忽略旧回调来消除外部副作用。焦点失效尽力处理，跨目标误切按用户已接受的限制记录。记录失败后不重试。Task 1 记录决定实际输出解析与设置 argv。
- [x] **Step 4：运行并确认 GREEN。** 同一命令输出 `NVIM_IME_STATE_OK`，退出 0。测试 runner 支持 `NVIM_BIN` 指向已验证的二进制；使用 `--headless -u NONE` 与 worktree runtime path，注入假后端，不能触发 Windows 命令。
- [x] **Step 5：提交。** `feat(nvim): 添加按文件记忆的输入法协调模块`。

## Task 3：接入实际模式事件与启动入口

**Files:** 修改 `ime.lua`、`autocmds.lua`，创建 `tests/nvim/test-ime-events.lua`。

**Interfaces:** `ime.setup({backend, notify}?) -> controller`；默认构造 Task 2 的已选后端，测试显式注入假后端。重复 setup 先 stop 旧实例并清理名为 `config_ime` 的监听组。

- [x] **Step 1：写真实事件测试。** 通过 Neovim 按键驱动模式，不仅手工调用 controller：`i/a/o` 后 Esc、插入 Ctrl+C、Ctrl+O 暂时普通模式并返回、`/`／`?` 接受与取消、`:` 手动中文状态后退出、重复 setup、BufDelete／BufWipeout。断言分别恢复／记忆正确，无重复切换和通知；关闭窗口但文件仍打开时保留记忆，删除后重开即使复用 bufnr 也重新初始化。
- [x] **Step 2：补事件边界断言。** 候选由输入法消费且没有 Neovim 模式退出事件时，协调层不切英文；实际退出事件到达才切换。嵌套命令行的 owner 在进入时保存，晚回调沿用旧 owner。模拟 FocusLost 后旧请求失效且记忆保留，FocusGained 时协调当前模式；真实跨焦点表现由 Task 1 和 Task 5 记录，不宣称有目标绑定。
- [x] **Step 3：运行 RED。** `bash tests/test-nvim-ime.sh events`；应在未接入事件的断言处失败。
- [x] **Step 4：接入事件。** 依据本机版本核查 ModeChanged 与命令行事件，不仅依赖 InsertEnter／InsertLeave。普通模式临时转换也遵守英文及返回恢复；视觉／operator 操作维持英文；不对 Neovim 终端输入执行普通模式恢复。焦点事件调用 focus_changed；FocusGained 后按当前模式协调，终端 buffer 的输入仍不强制切换。读取真实启动输入状态后才开始控制。
- [x] **Step 5：运行 GREEN 与状态回归。** `bash tests/test-nvim-ime.sh all` 输出 `NVIM_IME_STATE_OK`、`NVIM_IME_EVENTS_OK`，退出 0。记录 Ctrl+O 返回的实际模式事件来源，避免假定每次都会发生 InsertEnter。
- [x] **Step 6：提交。** `feat(nvim): 接入模式与命令行输入法切换`。

## Task 4：复用编辑能力并交付中文速查

**Files:** 创建中文速查与手工验收清单；经缺口核查后才修改个人 keymaps／options 或加入必要插件设置。

**Interfaces:** 用户侧仍采用 spec §4 的按键和模式；速查记录实际生效配置，不复制一份未验证的上游默认键位表。

- [ ] **Step 1：核查原生编辑动作。** 在隔离配置和临时 Markdown 中按 spec §4 检查 gcc／gc、yyp／yyP、多行复制、Alt+j/k、v／V、缩进、撤销／重做、搜索、折行移动及中文选择／删除。正文 HTML 注释与代码块各自验证。
- [ ] **Step 2：核查三终端差异。** 分别实际按 Alt+j/k，验证普通、插入和选区行为；从 Windows 应用粘贴中文多行到 Neovim，再通过 `+` 寄存器复制回去。记录 provider、中文及换行结果，不能用 headless 假剪贴板代替。
- [ ] **Step 3：补实证缺口。** 已有功能不改；缺口优先采用现有 LazyVim／Neovim 配置。被终端拦截的键位提出小范围替代供用户确认；不能默改终端配置。补配置后重复对应失败场景，确认恢复。
- [x] **Step 4：写一页中文速查。** 包含模式、操作步骤、退出后行为和 Esc 候选的两层语义；所有例子使用临时文件，让基础阶段用户能够按步骤重复。
- [ ] **Step 5：提交。** `feat(nvim): 完善原生编辑体验与中文速查`；没有产品改动时使用 `docs(nvim)`。

**2026-10-10 部分执行：** [中文速查](../../../docs/references/nvim-editing-quick-reference.md)、[实际验收清单](2026-10-10-nvim-editing-acceptance.md)和 [23 个隔离编辑断言](../../../docs/generated/2026-10-10-nvim-editing-probe.log)已交付。未发现需要覆盖已有映射的文本操作缺口；三个终端的按键、显示、剪贴板与真实完整启动仍待测，Task 4 尚未整体完成。

## Task 5：完整验收、有限部署与最终审查

**Files:** 更新验收清单和后端验证记录；完成后记录本计划执行结果，暂不改其他分支的全局 backlog。

- [x] **Step 1：执行自动化检查。** `bash tests/test-nvim-ime.sh all`，再 `git diff --check`；对实际 Lua 改动运行已存在的格式工具检查，不为验证安装新工具。
- [x] **Step 2：准备可审查部署。** 列出确切配置 diff、新增依赖、原有文件备份位置与回滚命令；核对实际 chezmoi source／目标。先做精确范围 dry-run，未经明确授权不从 worktree apply 真实 HOME。
- [ ] **Step 3：完成授权后的三终端手工验收。** 按 spec §8 覆盖全部场景，特别是候选存在／不存在、Esc／Enter、真实 Neovim 模式与 Ctrl+O／Ctrl+C。跨文件与搜索隔离必须从操作结果证明，不仅看状态表。
- [ ] **Step 4：测量开销与焦点。** 每终端 20 次模式切换，记录读取及完成切换的中位数、最大值、立即执行 j／gcc 的结果；窗口和窗格切走时验证其他应用没有被误切输入状态。用户确认没有明显顿挫。
- [x] **Step 5：按已选执行方式完成独立审查。** Native 模式整分支一次审查；subagent-driven 模式每任务审查并在结束时整分支审查。修复实际 findings，重复受影响的验证。
- [ ] **Step 6：提交验收记录。** 自动化通过和手工通过分开记录；缺失的终端／后端验证不得标成完成。产品改动与最终记录分别原子提交。合入与更新开发主线 backlog 在另行授权后进行。

## 工作方式选择

**已选：Native（用户于 2026-10-10 确认）。** 任务 1–3 顺序依赖较强，由一个执行者保持输入法探针、状态模型和模式事件的上下文，最后做一次独立整分支审查。实施时使用 `superpowers:executing-plans`。

- **Native：** 一个执行者依次完成任务，整分支一次独立审查。
- **Subagent-driven：** 每任务由新的实现代理完成，再由独立审查代理检查后推进；上下文与审查成本更高。

原规划 session 已结束。用户在 fork session 明确授权 inline 执行，沿用 Native；Windows 工具安装与真实 HOME 三文件 apply 已分别获得明确授权并完成；合入和 push 尚未授权。
