# Herdr Zsh 自定义子命令与 Completion 扩展设计

> Status: Proposed
>
> Date: 2026-08-24

## 背景

当前项目级启动入口是独立的 Bash 命令 `herdr-open <directory>`。它已经承载目录规范化、确定性 Herdr named session、WezTerm GUI 查重、Win32 窗口激活和并发控制，不应为了提供更自然的命令表面而复制或搬迁这些实现。

期望的用户入口是：

```bash
herdr open <directory>
```

长期目标不只是增加一次 `open` 特例，而是在不修改 Herdr ELF 的前提下，为个人定制功能提供可持续扩展的 Herdr 子命令表面：原生命令继续保持原有行为，自定义子命令使用独立可执行文件实现，并获得接近原生子命令的 Zsh completion 体验。

Herdr 自带 [plugin v1](https://github.com/herdrdev/herdr/blob/master/docs/next/website/src/content/docs/plugins.mdx) 可以声明 action、event hook、pane 和 link handler，但不能注册新的顶层 CLI 子命令。本设计因此建立一个仅作用于交互式 Zsh 的外部子命令覆盖层；它不是 Herdr plugin 的替代品，也不修改 Herdr server、socket API 或 TUI。

## 核心决策

```text
运行时：
herdr <subcommand> ...
├── PATH 中存在 herdr-<subcommand> → 执行该 external command
└── 否则                         → 执行原生 herdr ELF

Completion：
_herdr
├── 自定义 subcommand → 自定义 completer
└── 原生 subcommand   → 原生生成的 Zsh completion
```

- 上层抽象是交互式命令 `herdr <subcommand>`。
- 自定义功能的实现是 `herdr-<subcommand>` 独立可执行文件。
- `herdr-open` 继续作为 `herdr open` 的实现和独立调试入口。
- 运行时包装函数与 completion 必须分文件维护。
- 原生 completion 与自定义 completion 在同一个 `_herdr` 入口下组合，但保持清晰的生成区域和手写区域。
- 所有 Zsh completion 继续作为 chezmoi source 中的静态文件管理；不增加运行时缓存、shell 启动时生成或按 Tab 时生成。

## 目标

1. 在交互式 Zsh 中提供 `herdr open <directory>`，行为与直接执行 `herdr-open <directory>` 一致。
2. 保持 `herdr` 无参数和所有原生子命令、选项、stdout、stderr、退出码不变。
3. 允许后续通过增加 `herdr-<name>` 可执行文件扩展新的个人子命令，而无需修改中央运行时 dispatcher。
4. 顶层 `herdr <Tab>` 同时显示原生与已支持的自定义子命令及描述。
5. 自定义子命令具有专属 completion；`herdr open <Tab>` 只补全目录。
6. 原生子命令继续复用当前 Herdr 生成的 Zsh completion，不手工重写其参数树。
7. `command herdr ...` 能明确绕过 Zsh function，直接调用 PATH 中的真实 Herdr ELF。
8. Herdr 升级后，原生 completion 按仓库现有的预生成 completion 生命周期显式刷新和审查。

## 非目标

- 不修改、重命名、移动或包装 `/home/yuming/.local/bin/herdr` ELF 文件。
- 不把 wrapper 实现成 PATH 中另一个同名 `herdr` 脚本。
- 不支持 Bash、Fish、PowerShell、Elvish 或非交互式 shell 的自定义子命令表面。
- 不修改 `herdr --help`；第一版全局帮助不列出自定义子命令。
- 不要求自定义命令自动出现在 Herdr TUI、plugin action 或 socket API 中。
- 不实现 project alias、alias CRUD、跨主机路径映射或 session 重命名。
- 不改变 `herdr-open` 的参数、目录身份、窗口生命周期、锁、错误处理或部署方式。
- 不在 shell 启动或 completion 请求期间动态调用 `herdr completion zsh`。
- 不自动刷新其他已有的 Zsh completion 文件。

## 固定约束

- 第一版只支持 Zsh，并依赖当前 Oh My Zsh 初始化顺序。
- `dot_zshrc.tmpl` 必须在 Oh My Zsh completion 初始化前把 `$ZSH_CUSTOM/completions` 放入 `fpath`；当前入口已经满足该条件。
- 自定义 wrapper 只能使用 Zsh function；真实二进制继续由 PATH 解析。
- 参数必须作为 argv 原样转发，不使用 `eval`，不重新解析引用、空格、中文或通配符。
- 自定义 external command 必须是 PATH 中可执行的 `herdr-<subcommand>` 文件。
- completion 是 chezmoi 管理的普通 source file；缓存、编译产物和运行时状态不得进入仓库。
- Windows 继续禁止 chezmoi apply；本设计只产生 Linux/WSL target。
- 不 push、不 merge，除非用户另行明确授权。

## 文件与职责

```text
dot_zshrc.tmpl
└── source $ZSH_CUSTOM/config/herdr.zsh

dot_oh-my-zsh/custom/config/herdr.zsh
└── 定义运行时 herdr() function

dot_oh-my-zsh/custom/completions/_herdr
├── 原生生成区域
└── 自定义 completion 覆盖区域

dot_local/bin/executable_herdr-open
└── 已存在；作为 herdr open 的 external command 实现

tests/test-herdr-zsh-extension.zsh
└── wrapper、路由、argv、退出码和 completion 路由测试
```

`herdr-open` 的 PowerShell helper、Herdr config 和 Windows WezTerm 配置保持现状，不属于本轮修改文件。

## 运行时命令分派

### Wrapper 入口

`dot_oh-my-zsh/custom/config/herdr.zsh` 定义且只定义运行时所需的轻量 wrapper。概念接口为：

```zsh
herdr() {
  if (( $# > 0 )); then
    local external="herdr-$1"
    if (( $+commands[$external] )); then
      shift
      command "$external" "$@"
      return $?
    fi
  fi
  command herdr "$@"
}
```

最终实现可以调整局部变量写法，但必须保留以下语义：

1. `herdr` 无参数时直接执行原生 ELF。
2. 首个参数只用于构造外部命令名；从 argv 中移除后，剩余参数逐项原样转发。
3. PATH 中存在可执行的 `herdr-<subcommand>` 时，自定义命令优先。
4. 没有匹配 external command 时，全部 argv 原样交给原生 Herdr。
5. external command 一旦选中，其任何非零退出都直接返回，不再 fallback 到原生 Herdr。
6. `command herdr ...` 由 Zsh 原生语义绕过 function；绝对路径 `/home/yuming/.local/bin/herdr` 同样绕过。

### `open` 的映射

当前 PATH 已包含 `~/.local/bin/herdr-open`，因此：

```text
herdr open .
→ herdr() 发现 herdr-open
→ shift 掉 open
→ command herdr-open .
```

本轮不改变 `herdr-open` 必须且只能接收一个目录参数的契约：

```bash
herdr open .       # 与 herdr-open . 一致
herdr open /path   # 与 herdr-open /path 一致
herdr open         # 仍输出现有 usage，并返回 64
```

### 命令冲突

如果未来 Herdr 上游增加与本地 external command 同名的子命令：

- wrapper 继续让本地 external command 优先，避免用户入口无提示地改变行为；
- completion 验证必须报告冲突，要求维护者显式审查；
- 用户可以用 `command herdr <name>` 访问原生命令；
- 本轮不设计自动重命名、命名空间或双重 help 展示。

## Zsh Completion 组合

### 延续现有仓库生命周期

本仓库的 Zsh completion 通过 `dot_oh-my-zsh/custom/completions/_<command>` 静态管理，并由 `$ZSH_CUSTOM/completions` 的 `fpath` 加载。`_codex`、`_uv` 等保存预生成输出，`_claude` 等保存手写 completion；没有运行时 completion cache。

`_herdr` 必须采用相同生命周期：

- 文件完整提交到 chezmoi source；
- 部署后位于 `$ZSH_CUSTOM/completions/_herdr`；
- shell 启动和 Tab completion 不写文件；
- 不执行版本探测、mtime 比较或自动下载；
- Herdr 更新后由维护者显式重新生成并提交变更。

### 单文件双区域

`_herdr` 是一个 completion 文件，内部包含两个有清晰标记的区域：

```text
# BEGIN GENERATED HERDR COMPLETION
<由 command herdr completion zsh 生成并最小规范化的原生实现>
# END GENERATED HERDR COMPLETION

# BEGIN LOCAL HERDR COMPLETION OVERLAY
<保存原生入口、定义自定义候选和 _herdr 路由>
# END LOCAL HERDR COMPLETION OVERLAY
```

生成区域必须记录生成命令和 Herdr 版本。规范化只允许完成组合所必需的机械变换，例如把生成的根入口保存为 `_herdr_native` 并取消其最终 `compdef`；原生子命令、选项和描述不得手工改写。

手写区域负责：

1. 注册 `_herdr` 为 `herdr` 的最终 completion 函数。
2. 在 `herdr <Tab>` 的顶层候选中追加受支持的自定义命令及描述。
3. 当第一个 subcommand 是 `open` 时，调用本地 `open` completer。
4. 其他情况调用 `_herdr_native`，保留原生状态机和子命令 completion。

### `open` Completion

`herdr open` 继承 `herdr-open` 的单目录契约：

- 位置参数只补全目录，不补全普通文件；
- 不增加默认目录；
- 不增加当前实现不存在的 flag；
- 已经提供一个目录后，不继续建议第二个位置参数。

### Completion 与运行时一致性

运行时使用 external-command discovery，因此 wrapper 不需要中央命令表。Completion 为了提供描述和参数语义，必须显式声明受支持的自定义命令。

一致性规则为：

- 每个由本仓库纳入支持面的 `herdr-<name>` target，必须在 `_herdr` 手写区域拥有同名顶层候选和 completer；
- `_herdr` 不得广告不存在或不可执行的本仓库 target；
- PATH 中偶然出现但未纳入本仓库支持面的 `herdr-*` 可以被 runtime dispatcher 执行，但不会自动获得 completion，也不视为本设计承诺的集成功能；
- 自动测试必须覆盖当前受支持集合，第一版集合只有 `open`。

## 原生 Completion 更新流程

维护者升级 Herdr 后：

1. 记录新的 `herdr --version`。
2. 在临时文件中运行 `command herdr completion zsh`。
3. 只替换 `_herdr` 的生成区域，并重新执行既定的最小入口规范化。
4. 保留本地 overlay 区域不变。
5. 检查原生顶层命令是否新增了与本地 external command 同名的名称。
6. 运行 Zsh completion 自动测试和人工 Tab 验收。
7. 将更新后的静态 `_herdr` 与版本说明作为普通 chezmoi source 变更提交。

本设计接受静态 completion 可能落后于刚升级的 Herdr ELF；这是仓库当前预生成 completion 的既有取舍。不得为 Herdr 单独增加缓存以消除此差异。

## 新增自定义子命令的维护流程

以后增加 `herdr foo` 时：

1. 新增或纳管 PATH 中的 `herdr-foo` 可执行实现。
2. 为实现定义独立且可测试的 argv、stdout、stderr 和退出码契约。
3. 在 `_herdr` 本地 overlay 中增加 `foo:<description>` 顶层候选。
4. 增加 `foo` 的 completion 路由和 completer。
5. 增加 runtime 与 completion 测试。
6. 不修改 `herdr()` dispatcher，除非 external-command 总体协议本身发生变化。

自定义命令可以使用 Bash、Zsh、Python、Rust 或其他可执行实现；wrapper 不依赖实现语言。

## 错误处理

- 找不到 `herdr-<name>` 时，不由 wrapper 自行报“未知命令”，而是把完整 argv 交给原生 Herdr 处理。
- 找到 external command 但执行失败时，保留其 stderr 和退出码，不 fallback，不重试。
- wrapper 本身不得吞掉信号或后台化命令；前台进程关系由选中的实现决定。
- completion 文件缺失或语法错误不得改变 `herdr` 的运行时分派；两条路径通过不同文件加载。
- 自定义 completer 失败时不得调用对应 external command，也不得产生文件、窗口或 session 副作用。
- 原生 completion 更新导致 overlay 接口不兼容时，验证必须失败并要求显式适配，不允许静默退化为不完整候选。

## 安全边界

- external-command discovery 只查找 Zsh 已解析为可执行命令的 PATH 项；这与用户直接执行该文件处于同一信任边界。
- 不通过 `eval` 拼接 subcommand 或参数。
- subcommand 名来自单个 argv 字段；参数在 `shift` 后以 `"$@"` 原样传递。
- completion 不执行自定义子命令，只调用本地 completion 函数。
- 不读取或写入 Herdr session、plugin registry、窗口状态或项目 alias 数据。

## 验证策略

### 自动验证

在隔离的 Zsh 环境中使用临时 PATH 和 fake executables 验证：

1. `herdr` 无参数调用 fake native Herdr。
2. `herdr session list` 的 argv 原样传给 native。
3. `herdr open <path>` 的 `open` 被移除，目录作为单一 argv 传给 `herdr-open`。
4. 空格、中文、单引号和通配符字符不会被二次展开。
5. native 与 external command 的 stdout、stderr 和退出码保持不变。
6. external command 非零退出后不 fallback。
7. `command herdr ...` 绕过 function。
8. wrapper 不发生递归。
9. `_herdr` 同时包含原生候选和 `open` 描述。
10. `herdr open <Tab>` 只走目录 completer。
11. `herdr session <Tab>` 继续走原生 completer。
12. 受支持 external target 与 completion 注册集合一致。
13. 原生顶层 command 与自定义 command 发生命名冲突时验证失败。
14. `zsh -n`、`git diff --check` 和 chezmoi render 检查通过。

### 人工验收

在一次新的交互式 Zsh 中确认：

1. `herdr <Tab>` 同时显示原生子命令和 `open`，描述风格接近原生候选。
2. `herdr session <Tab>` 与引入 wrapper 前一致。
3. `herdr open <Tab>` 只列出目录。
4. `herdr open .` 打开或激活当前目录对应的既有 Herdr 窗口。
5. `herdr open` 保持现有 usage/exit 64 行为。
6. `command herdr --version` 和 `command herdr session list` 直接访问原生 Herdr。
7. `herdr --help` 保持上游输出，不列出本地自定义命令。

## 部署与回退

部署只涉及 Zsh wrapper、Zsh completion 和 `.zshrc` source 行。不得触碰 Windows 配置、Herdr ELF、`herdr-open`、PowerShell controller 或任何 named session。

回退时删除 `config/herdr.zsh` 的 source 行和 `_herdr` target，即恢复直接调用原生 Herdr；不删除 `herdr-open`，不停止或删除 session。由于真实 Herdr ELF 从未被覆盖，回退不需要恢复二进制。

## 后续候选工作

以下内容需要独立设计，不属于本规格：

- project alias 与本机 CRUD 注册表；
- 自动合并自定义命令到 `herdr --help`；
- Bash/Fish/PowerShell completion adapter；
- 从 Herdr plugin manifest 自动暴露顶层 CLI；
- 通用化为跨工具的 external-command/completion framework。
