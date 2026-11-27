# Managed Config Editing Implementation Plan

Record status: Implemented; manual window observation tracked in checklist

Source: `docs/exec-plans/active/2026-10-09-managed-config-edit.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> **历史执行记录：** 以下步骤、技能要求、命令及验证结果记录原工作流，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../../dev-tools-optimize/migration.md)。

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为个人 dotfiles 实现 `config <tool>` 的受管配置定位、fzf 多选、chezmoi 源编辑、原生参数补全和显式登记重载。

**Architecture:** 登记数据位于 `~/.config/config-edit/registry.zsh`，Zsh 初始化读取并校验后保存内存快照。命令和工具名补全查询此快照；`config reload` 刷新。目录枚举按所选工具执行，编辑参数和参数补全委托给 chezmoi。

**Tech Stack:** Zsh、chezmoi、fzf；测试使用 Zsh 自带 zpty 和 Linux 常用命令，不新增运行时依赖。

**Spec:** [受管理配置的统一编辑入口](../spec.md)，已于 2026-10-09 获用户确认。

**Status:** 用户已批准计划并选择 A 主线程实施。代码、27 项自动化/原生验证及一次整分支独立审查已完成；审查发现已修复，窗口布局观察待完成，尚未合入 main。最新现场确认默认 source 已切至新分支，入口文件已部署。

手工验收：[config 命令手工验收清单](2026-10-09-managed-config-acceptance.md)。以该清单执行日常体验并回报结果。

## Global Constraints

- 只支持 Linux Server / WSL；Windows（包括 Windows Git Bash）禁止 apply。
- 采用 chezmoi 管理的 Zsh function 和 Zsh 补全，不增加编译、独立安装或发布流程。
- 配置编辑使用 `chezmoi edit`；尊重集中编辑器配置和显式选项，入口不附加 apply/watch。
- 登记位置为 `~/.config/config-edit/registry.zsh`；路径使用当前 Zsh 环境变量，登记目标路径而非 chezmoi 源名称。
- 初始化缓存登记；`config reload` 或重新 `source ~/.zshrc` 后刷新，失败保留有效快照。
- 全部为配置的目录可以登记；混合目录逐文件登记，不增加排除规则或文件名猜测。
- 一个候选直接编辑；多个候选通过 fzf 多选，全部目标交给一次编辑调用。
- 首参数为工具名或保留子命令 `reload`；工具后的原生参数完整转交，不维护选项白名单。
- `--source`、`--destination`、`--source-path` 不改变入口登记路径和目录枚举上下文；原生错误原样返回。
- 工具帮助先显示登记文件／目录，再显示原生 edit 帮助；帮助和补全不启动选择器或编辑器。
- 不修改生成的 `_chezmoi`，不对选择结果使用 eval，不输出秘密或渲染后的完整私有配置。
- 工具原有程序、alias 和 function 保持可用；移除早期 SSH/Zsh 包装和已废弃的 `sshcfg`、`zshcfg`，保留 `zshrc` 的源编辑语义。
- 先完成 SSH/Zsh 并当场体验，再扩展其余已确认条目；无需等待日常观察。
- `.agents` 不属于本仓库；systemd 只编辑配置文件，不自动 enable/start。
- 在 topic branch 原子提交；push、merge 及从未审查 worktree 对真实 HOME apply 需用户明确授权。

## Review Focus

1. 登记部署后仍使用旧快照；失败重载保留旧快照，首次失败不阻断 Zsh 其余初始化。由 Task 1 验证。
2. 空格、引号、换行及字面量 `$()` 保持参数边界；无 eval 和意外执行。路径由 Task 1、补全输入由 Task 2 验证。
3. fzf 默认配置改变输出或按键、取消和空成功结果：只能编辑合法选中目标，空结果禁止打开源目录。Task 1 自动验证，Task 2 用真实 fzf 验证按键。
4. 原生选项带值、`--` 边界以及改变来源／目标：完整转交，由原生处理不匹配；模板和未部署目标仍编辑源状态。由 Task 1、Task 3 验证。
5. 当前 main 的 SSH/Herdr/Git 编辑器改动及旧 alias：迁移不得带回旧 Git 实现，不覆盖 SSH/Zsh 原入口。由 Task 2、Task 3 验证。

## Files and Interfaces

| 文件 | 职责 |
|---|---|
| `dot_config/config-edit/registry.zsh`（新增） | 工具与目标文件／目录的成对登记；首阶段只登记 ssh、zsh、registry |
| `dot_oh-my-zsh/custom/config/config_edit.zsh`（新增） | 登记读取、有效快照、帮助、选择及编辑调度 |
| `dot_oh-my-zsh/custom/completions/_config_edit`（新增） | `#compdef config`，工具名与保留子命令、原生参数补全 |
| `dot_oh-my-zsh/custom/config/private_config.zsh.tmpl`（修改） | 加载函数文件，迁移旧入口；其他配置保持原样 |
| `tests/test-config-edit.zsh`（新增） | 核心行为、NUL 参数记录、故障状态和隔离 chezmoi 验证 |
| `tests/test-config-completion.zsh`（新增） | 专用 zpty Shell 中的真实 ZLE 补全及参数边界验证 |
| `ARCHITECTURE.md`、本规格及本计划（修改） | 最终记录实现状态、验证与交付，不扩展原范围 |

函数契约由 Task 1 定义，Task 2 复用。`reply` 是 Zsh 数组返回约定：调用者先声明 `local -a reply`，辅助函数赋值，不使用命令替换拆分路径。

- `_config_edit_reload_registry()` → 0 成功、2 登记读取／校验失败；读取内部路径变量 `_config_edit_registry_file`（默认 `$HOME/.config/config-edit/registry.zsh`）。测试可在 source 前将它设为临时登记文件，不改变 HOME。
- 有效快照保存在 `_config_edit_registry` 成对数组，`_config_edit_ready` 为 0/1。登记文件声明的 `_config_edit_entries` 只作为读取输入；校验成功后再替换有效快照。
- `_config_edit_tools()` → `reply` 为唯一工具名，不包含保留子命令；未就绪返回 2。
- `_config_edit_registered_paths(tool)` → `reply` 为该工具的登记路径；未知工具返回 2。
- `_config_edit_candidates(tool)` → `reply` 为去重的实际目标路径；目录展开失败保留原生状态，零候选返回 2。
- `_config_edit_choose_targets(targets...)` → `reply` 为选中目标；取消 130，空成功／无效标识／无交互终端 2，缺少所需 fzf 127，其他失败保留原状态。
- `config [tool|reload] [args...]` → 打印帮助、刷新登记或调用原生 edit；编辑的退出码原样返回。
- `_config_edit()` → Zsh completion 入口；消费当前 `words`、`CURRENT` 和上述查询函数。

## Task 1: 编辑与登记重载核心

**Files:** 新增 registry、config_edit.zsh、test-config-edit.zsh。

**Interfaces:** 实现以上六个运行时函数及快照变量；文件顶层执行初始化，普通命令不重读登记。

- [x] **Step 1: 建立当前 main 基线与隔离工作区。** 执行时使用 using-git-worktrees。从当时 main 建立 `feat/config-edit-registry`，承接本设计与计划文档；早期 topic 的 Git 编辑器代码不承接，SSH/Zsh 局部改动作为 Task 2 的迁移依据。记录 main SHA，确认主工作区无变动。
- [x] **Step 2: 编写核心失败测试。** 测试入口 `zsh -f tests/test-config-edit.zsh core`；无现成测试框架时沿用仓库 `fail/assert_eq` 形式，退出 0 且打印 `PASS core` 才算通过。fixture 位于 `mktemp -d` 的私有目录，使用任务变量，不重新定义 HOME、home 或 CODEX_HOME。命令替身记录 argv 为 NUL 数据；选择用例通过 zpty 提供 PTY，另用普通管道覆盖无 TTY 情形，不绕过产品终端检查。

必须包含这些断言（测试名是稳定入口）：

```zsh
test_snapshot_reload     # source 后改登记文件：旧工具仍可用；config reload 后新工具可用
test_failed_reload      # 语法错误、奇数元素、空字段、reload 冲突：返回 2；旧快照保持可用
test_repeated_source    # 再次 source 函数文件刷新；首次失败后其余初始化哨兵仍被执行
test_single_and_multi   # 单候选零次 fzf；多选两个目标仅一次 edit；目录重叠去重
test_cancel_and_empty   # 130、其他失败、空成功、无效 ID、无 TTY、缺依赖：无 edit 调用
test_literal_arguments  # 空格/引号/换行路径和原生带值参数逐项相同；字面量 $() 不执行
test_help_and_unknown   # 工具路径先于原生帮助；不枚举目录、不选择；未知工具返回 2
test_native_status      # edit 替身返回 23：config 原样返回 23；参数含 --source/-D/-- 均保留
test_picker_environment # 用户 FZF_DEFAULT_OPTS 不改变结果协议；调用后原环境保持原样
```

断言接口沿用 `assert_eq expected actual label`；新增 `assert_status expected command args...` 在当前测试 Shell 调用函数，`call_count command` 返回替身调用次数，`assert_argv command index args...` 按 NUL 参数记录逐项比较。下面给出核心断言，fixture 为初始 ssh 登记或对应多候选场景：

```zsh
test_snapshot_reload() {
  print -r -- 'typeset -ga _config_edit_entries=(git "$task_destination/.gitconfig")' > "$_config_edit_registry_file"
  _config_edit_tools
  assert_eq ssh "${(j: :)reply}" 'keep old snapshot'
  assert_status 0 config reload
  _config_edit_tools
  assert_eq git "${(j: :)reply}" 'publish refreshed snapshot'
}
test_failed_reload() {
  print -r -- 'typeset -ga _config_edit_entries=(' > "$_config_edit_registry_file"
  assert_status 2 config reload
  _config_edit_tools
  assert_eq ssh "${(j: :)reply}" 'retain valid snapshot'
}
test_cancel_and_empty() {
  # 双文件候选、fzf 返回 130 的 PTY fixture；其余返回情景各用独立 fixture。
  assert_status 130 config zsh
  assert_eq 0 "$(call_count chezmoi)" 'no edit on cancellation'
}
```

- [x] **Step 3: 运行失败测试。** 预期因核心文件／函数尚不存在失败；记录失败原因，不能因测试框架自身语法错误算作预期失败。
- [x] **Step 4: 实现登记与快照。** 首阶段实际登记为规格中的 ssh、zsh、registry 六对条目。读取原始数组后验证成对元素、非空字段及保留名，成功后提交有效数组；失败保持已有快照。日常工具查询使用有效数组。文件顶层初始化失败不令 source 链中断。
- [x] **Step 5: 实现路径与选择。** 文件条目保持登记路径；目录使用 `chezmoi managed --include=files,symlinks --path-style=absolute --nul-path-separator <directory>`，不加 `--format=json`。用数组和 NUL 读取结果、去重。多选行携带正整数 ID，路径由本轮 ID 表返回，返回行不作为 shell 代码。fzf 的默认选项在本次子进程内隔离，固定 multi、NUL 协议及 Enter/Tab/Shift+Tab 行为；不修改用户全局变量。
- [x] **Step 6: 实现调度。** bare/help 查询快照；reload 使用同一读取函数；工具帮助列原始登记后调用原生帮助。正常编辑参数数组为 `edit`、所有选中目标、原始附加参数，不进行二次选项解析或上下文映射。保持各类失败状态及禁止空目标调用。
- [x] **Step 7: 验证。** `zsh -n dot_oh-my-zsh/custom/config/config_edit.zsh dot_config/config-edit/registry.zsh`、`zsh -f tests/test-config-edit.zsh core`、`git diff --check`；预期语法与 diff 检查退出 0，核心测试 `PASS core`。
- [x] **Step 8: 原子提交。** 只暂存本任务三个产品／测试文件，提交 `feat(config): add managed editing and registry reload`。

## Task 2: 补全、入口迁移与 SSH/Zsh 现场体验

**Files:** 新增 _config_edit、test-config-completion.zsh；修改 private_config.zsh.tmpl。

**Interfaces:** 消费 Task 1 的快照及查询函数；提供 `_config_edit()`，private_config 加载函数文件。用户原 SSH/Zsh 命令语义不变。

- [x] **Step 1: 编写失败测试。** `zsh -f tests/test-config-completion.zsh` 在专用 zpty 中启动 `zsh -f`，执行 compinit 并加载被测补全；命令替身记录原生补全请求。断言以下行为：

```zsh
test_tools_and_reload    # 首参数出现 ssh/zsh/registry/reload；不启动 chezmoi/fzf/editor
test_native_flags        # --wa 可补全原生 --watch；说明来自本次原生后端结果
test_native_values       # 已带值选项、等号形式、尾部空参数：后端收到 edit 和原参数数组
test_quoted_completion  # 带空格、引号、字面量 $() 的值保持单参数；哨兵文件不存在
test_snapshot_completion# 部署前后仍旧名称；config reload 后补全反映新登记
test_reload_completion  # reload 不使用 edit 参数补全；帮助不启动编辑器
```

PTY harness 的 `assert_completion_contains token` 检查当前补全结果；后端请求仍用 `assert_argv` 检查。选项带值用例从输入 `config zsh --source '/tmp/a b' ` 按 Tab，核心断言为：

```zsh
test_native_values() {
  assert_argv chezmoi 1 __complete edit --source '/tmp/a b' ''
  assert_eq 0 "$(call_count fzf)" 'completion never opens picker'
  assert_eq 0 "$(call_count editor)" 'completion never opens editor'
}
test_native_flags() {
  assert_completion_contains --watch
}
```

同时在核心测试加入 `test_entry_migration`：预设 ssh alias 和 zsh function 哨兵，加载迁移的配置区块后均保持原样；zshrc 调用的是 chezmoi 源编辑。仅测试本次加载／alias 区块，不执行整份私有环境配置或查询秘密。

- [x] **Step 2: 验证测试按预期失败。** 缺少新补全／入口迁移应导致断言失败，不以没有 PTY 或 fixture 故障代替产品失败。
- [x] **Step 3: 实现原生补全适配。** 工具名从内存数组提供；后续输入保持 words/CURRENT 的当前光标范围，用参数数组调用 `chezmoi __complete edit <args...>`，解码原生说明和 completion directive 后交给 Zsh。不调用旧 `_chezmoi` 的字符串 eval 路径，不修改生成文件、不复制选项列表；原生未提供的值不自行发明枚举。
- [x] **Step 4: 迁移入口。** private_config 加载 config_edit.zsh；删除旧 ssh/zsh 包装（如存在）及 sshcfg/zshcfg，zshrc 改为 `chezmoi edit "$HOME/.zshrc"`。保留 main 的其他配置和真实工具 alias/function；不使用 unalias 或删除用户函数来安装入口。
- [x] **Step 5: 自动验证。** 补全文件 `zsh -n`、core 和 completion 测试、`git diff --check`；预期分别打印 `PASS core`、`PASS completion`。检查 `git diff -- dot_gitconfig dot_local/bin/executable_git-vscode-editor` 为空。
- [ ] **Step 6: SSH/Zsh 立即体验。** 在临时目标和专用测试 Shell 体验：以临时 registry 路径加载函数及补全；测试专用 chezmoi shim 明确传入私有临时 config、source、destination，所有注册目标指向临时目标，不改 HOME 或全局 chezmoi 设置。复制必要测试源文件，使用集中配置的编辑器体验，而不渲染私有秘密模板。

体验清单：`config zsh --help`、工具／参数 Tab 补全；真实 fzf 无勾选 Enter、Tab 勾选多项、取消；确认一次编辑调用在同一新窗口打开多个源文件。编辑临时 registry 并 apply 到临时目标，确认旧快照保持、reload 生效、source 加载链刷新。记录实际窗口与选择行为，结束专用 Shell、关闭本轮窗口并清理临时配置／数据。未实测窗口交互不得标为通过。

- [x] **Step 7: 原子提交。** 提交补全、测试和入口迁移，`feat(config): add native completion and migrate shell entries`。现场体验通过后继续 Task 3，不等待日常观察。

## Task 3: 完整登记、原生集成验证与交付

**Files:** 扩充 registry 和 test-config-edit.zsh；更新 ARCHITECTURE、规格和本计划状态。

**Interfaces:** 使用已验证运行时和补全；最终数据为规格清单的 17 个现有配置族加 registry。

- [x] **Step 1: 编写完整清单与集成失败测试。** 入口 `zsh -f tests/test-config-edit.zsh integration`。读取完整登记应提供 18 个名称；不能含生成的 SSH 配置、公钥、锁文件、认证与运行时状态。第一阶段仅三个名称时，本断言应失败。

原生集成用独立私有 source/destination/config、无秘密的文件与模板，以及记录 argv 的编辑器替身。不得把完整主仓库 apply 到临时目标以绕过秘密规则。

```zsh
test_full_registry       # 登记名称和路径与已批准表一致；reload 保留为子命令
test_unapplied_template  # 尚未部署的模板：edit 收到源 .tmpl；普通编辑不产生目标文件
test_registry_source    # registry 的编辑器参数是源 registry.zsh；--apply 后目标存在，仍需 reload
test_native_apply       # 退出编辑器后仅选中目标部署，未选目标不变
test_native_watch       # 编辑器保持打开；保存一个选中源，native watch 部署本轮全部目标
test_context_errors     # 注册路径不因附加 -S/-D/--source-path 被改写；不匹配错误来自 native
```

native edit 默认可能给编辑器传入临时硬链接，不能断言编辑器 argv 等于原始 source-path。编辑器替身在自身运行期间记录文件 basename、inode 及是否仍含模板源码；对应测试断言这些记录，并测试显式 `--hardlink=false` 的原生转交。集成断言示意：

```zsh
test_full_registry() {
  _config_edit_tools
  assert_eq 18 "${#reply}" '17 existing families plus registry'
  assert_status 0 config reload
}
test_unapplied_template() {
  assert_eq '.zshrc.tmpl' "$recorded_editor_basename" 'preserve template extension'
  assert_eq "$source_inode" "$recorded_editor_inode" 'edit source-state hardlink'
  [[ ! -e "$task_destination/.zshrc" ]] || fail 'plain edit applied target'
}
```

- [x] **Step 2: 确认失败，然后补齐登记数据。** 按已批准规格逐项登记；纯配置目录保持目录，混合目录只列明确文件。若当前 main 或目标目录新增了运行时／认证条目，改为列出已批准配置文件而不纳入新条目；配置范围变更交用户复核，不默默扩大。
- [x] **Step 3: 核对真实源映射。** 在当前 main 的默认 chezmoi 上下文，对现有 32 个文件逐个执行 source-path 检查；新增 registry 在实施 worktree 的指定 source 上下文检查。目录枚举保持 NUL 协议，source-path 多目标输出不假定与输入同序。原子更新前确认 SSH/Herdr/Git 编辑器基线未被本任务改变。
- [x] **Step 4: 全部验证。** 运行 core、completion、integration，所有命名用例通过；`git diff --check`；Bash/Zsh、chezmoi、fzf 依赖使用当前安装版本。native watch 测试有明确超时，记录完整原生行为，不能以 stub 结果代替。
- [x] **Step 5: 更新交付记录。** 规格保留设计批准信息并记录实现、真实窗口／watch 验证及局限；本计划勾选实际完成步骤。说明 `config registry --apply` 后 `config reload` 的使用，以及删除新文件、恢复加载／alias 区块的回滚方式；不修改无关启动设置。
- [x] **Step 6: 原子提交。** 提交完整登记、集成测试及交付文档，`feat(config): register managed CLI configurations`。
- [x] **Step 7: 交付审查。** 提供最终 diff、测试结果、原始／当前 main SHA、改动文件和限定部署路径。按选定执行方式完成独立审查，修复实际问题并只重跑受影响检查。push/merge 和真实 HOME 部署留到具体实现已经可审查后按仓库约束处理，不将测试 source 当作实际默认 source。

## Completion and Deployment Boundary

阶段性现场体验使用专用测试 Shell，不占用真实 HOME 的启动入口。实际部署前必须呈现已验证 worktree 的限定 diff，并取得所需授权；范围为新 registry、函数、补全和修改后的 config.zsh。默认 chezmoi source 必须包含这些新文件，才能用 `config registry` 编辑其源；不能仅部署 HOME 文件却仍指向缺少 registry 的旧 main。

批准合入后的部署使用默认 source；若用户选择合入前体验真实 HOME，需要同时明确临时 source 上下文及恢复方法。该选择只在实现可审查后讨论。本计划不授权 push、merge 或未审查 worktree 的真实 HOME apply。

## Plan Self-Review

- 规格覆盖：Task 1 覆盖登记缓存、重载、帮助、候选、参数与错误；Task 2 覆盖补全、原入口和立即体验；Task 3 覆盖完整清单、模板、apply/watch 与交付。
- 接口一致：补全只调用 `_config_edit_tools`／`_config_edit_registered_paths` 并查询有效快照；原生编辑和补全请求均使用参数数组。
- 五项 Review Focus 已分配到具体命名测试；真实 fzf 和窗口行为属于明确现场验证，未执行前不标记通过。
- 实际检查见规格的实施验证表。窗口与标签布局仍待观察；其余自动化和原生验证已执行。


## 执行裁决

1. 第二阶段窗口观察待确认时继续第三阶段隔离登记与原生测试；两者不依赖 GUI 布局，没有真实 HOME apply。
2. `--source-path` 的原生行为与计划测试注释不同：当前版本接受受管理绝对目标。按实际原生返回码断言；改变 source/destination 的错误仍保留。

以上裁决不扩大产品范围。真实 fzf、补全、watch 和源映射已实测；窗口布局不以命令成功代替观察。


3. 独立审查复现帮助标记作为原生选项值时丢弃目标的问题；核心和原生回归 RED→GREEN 后修复。工具后唯一 `--help`/`-h` 使用入口帮助，混合原生参数完整转交；混合真正帮助可能先进入候选选择。

整分支独立审查一次，发现 1 项 Important 已修复，无 Critical/Minor。相关回归后完整配置入口用例 27/27 通过。
Task 2 的窗口布局观察保持未勾选，不能将此计划归档为全部验收完成；后续现场已确认入口文件部署；完整私有初始化和窗口体验仍由手工验收验证。
