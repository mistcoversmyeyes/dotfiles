# Herdr 快捷键与 layout 切换

Spec status: Working

## Problem Statement

用户在 Windows Terminal 与 Windows Herdr App 之间切换，希望终端操作习惯尽量一致，同时保留 Herdr 原生功能。现有绑定需要批量整理，尤其是常用 layout 的快速切换，配置还需要便于手动维护。

## Solution

交付一份经用户审核的快捷键配置及对应绑定说明，优先利用现有命令。用户报告 Ctrl+T 与 Codex TUI 冲突后撤回改键，本轮保留 Ctrl+Shift+T 新建 tab，全部现有绑定保持原样，无需配置变更。常用 layout 直达键等待实际布局落地后再决定，本轮不添加。一个执行 session、一个独立 topic branch 交付此项；批量审核、修改和验证是该交付内部步骤。

不把主题重设计、GitGraph 适配、独立 Editor 或 App/Core 源码修改并入本项。

## User Stories

1. 作为同时使用 WT 与 Herdr 的用户，我希望同义终端操作尽量使用一致按键，以减少习惯冲突。
2. 作为 zsh 用户，我希望应用层绑定保留 Alt+L 等 shell 操作，以继续使用已有交互功能。
3. 作为 Herdr 用户，我希望保留 pane zoom、sidebar 和 picker 等入口，以继续使用原生能力。
4. 作为多场景开发者，我希望后续直接切到实际常用 layout；本轮等布局落地后再选直达键，期间继续使用循环与命令面板。
5. 作为配置使用者，我希望一次审核一批绑定变化，以避免逐条反复确认。
6. 作为手动维护配置的用户，我希望能查到动作、命令、作用范围与理由，以便审查和修改。
7. 作为已有配置的使用者，我希望本轮仅调整确认的绑定，以保留已接受的操作习惯。

## Implementation Decisions

### Requirements

| 编号 | 要求 | 依据与决定状态 |
|---|---|---|
| K-F01 | 先列出当前绑定、目标动作、候选绑定、global / terminal 作用范围、WT / zsh 冲突及理由，再按动作组批量审核。 | 用户已确认的讨论方式 |
| K-F02 | 同义或冲突的终端操作优先沿用用户现有 WT 习惯；Herdr 中冗余的替代绑定优先解绑。 | 已确认原则；不扩展成照搬全部 WT 内置默认键 |
| K-F03 | Herdr 原生且与终端习惯不冲突的功能保留。pane zoom、sidebar、picker 和现有 pane swap 作为基线，除非用户在绑定审核中明确更改。 | 已确认基线 |
| K-F04 | 不引入 Alt+H/J/K/L 导航，保留 zsh Alt+L；不重新加入已知被其他 Windows App 占用的 Alt+Shift+D。 | 已确认排除项 |
| K-F05 | layout.switch 指定 name 的能力已核实，但本轮不新增布局直达键；等待实际布局落地后再选目标与按键。不采用 Ctrl+Shift+F1 / F2 候选。 | 2026-11-09 用户明确暂缓 |
| K-F06 | 保留 Ctrl+Shift+L 循环切换与 Ctrl+Shift+P 命令面板的已有布局选择入口；本轮不增加返回上个布局的动作。 | 2026-11-09 其余绑定保留 |
| K-F07 | 使用 App 支持的配置格式与命令，不为快捷键修改终端启动方式或布局结构。 | 本项实现边界 |
| K-F08 | 已审核配置继续由 Windows chezmoi 管理；不引入运行时状态，也不改变 Linux / WSL 的部署排除。 | 既有管理约束 |
| K-F09 | 保留 Ctrl+Shift+T 新建 tab，不新增 global Ctrl+T；Ctrl+T 留给 Codex TUI 等终端内程序。 | 2026-11-09 用户报告冲突，撤回改键 |

### Technical decisions

- 修改对象是用户快捷键配置及对应维护说明；依赖现有 Herdr 命令接口，不新建快捷键框架。
- 安装版指南已确认 layout.switch 可按 name 指定布局；本轮明确暂缓新增直达映射，不把该能力核实当作已经选定键位。
- 开始执行时读取最新 HEAD、App 版本、已安装 layout 名称与实际生效配置，不把本文编写时的快照当作持续有效事实。
- WT 以用户现有配置为主要对照，先自行读取能够访问的配置；只有无法查证的个人习惯才问用户。
- 状态保留、焦点和滚动位置尚未决定，不作为本项默认恢复承诺。若实际切换出现丢失运行现场等行为，先记录并明确该项是否可接受，再决定是否需要另立源码工作，不擅自扩展本项。
- 布局直达键等待实际布局落地，不要求用现有两个布局先行验收。后续 GitGraph 基本可行且具体入口明确时，再讨论相应直达映射。
- 用户现场反馈 Ctrl+T 与 Codex TUI 冲突，故撤回候选。未来全局键的冲突检查覆盖实际使用的 TUI；不能仅凭 Herdr / WT 显式配置未占用就宣称可用。

## Testing Decisions

验证边界为“配置被 App 接受 → 按键触发目标动作”，以及“chezmoi source → Windows 目标文件”。配置解析不能代替真人按键验收。

| 编号 | 完成标准 | 验证方式 |
|---|---|---|
| K-A01 | 本轮全部动作在批量绑定表中有最终决定；每个改动能对应动作、候选键、冲突分析与用户审核结论。 | 审核绑定表与配置 diff |
| K-A02 | 本轮绑定保持原样：Ctrl+Shift+T 仍对应 tab.new，没有新增 global Ctrl+T。 | source / live 基线对照；本轮无改动，不重复声称按键实测 |
| K-A03 | 本轮不新增 layout 直达键，Ctrl+Shift+L 与命令面板入口保持原配置；新增具名切换的原验收延期到实际布局落地后。 | 核对配置差异；新增直达能力标记暂缓，不能声称已通过 |
| K-A04 | 已知 zsh Alt+L 使用习惯不因本轮新增绑定被阻断；未审核的基线绑定保持不变。 | 配置差异检查与 shell 实际操作 |
| K-A05 | Windows 渲染结果和验收后的目标一致，diff / verify 通过；Linux / WSL 不新增 Herdr 管理目标。 | 显式指定 Windows source 与 HOME 的 chezmoi 检查 |
| K-A06 | 可从原配置恢复；交付说明列出改动、验证结果、未决或未实测项。 | 保存基线、检查维护说明和 Git 提交 |

纯声明式绑定不编写镜像配置的单元测试；如果核实必须增加代码，先重新界定该项范围和有意义的测试接口。应用真实配置和真人按键的验证步骤，在执行方案中明确目标及授权，不对用户界面伪造输入。

## Out of Scope

新增四向分屏、App/Core 开发、窗口或终端生命周期改造、Editor、自动多平台部署，以及主题重新设计。不把本轮配置规格视为推送、合并或创建其他平台环境的授权。

## Further Notes

### Workflow and prerequisites

2026-11-08 用户明确表示不 review 规格。本文不是等待用户逐份批准的文档；Agent 负责补齐技术事实、维护验收条件，只向用户询问真实的个人偏好或取舍。不把这一决定解释为所有候选按键都已被接受。

执行入口：[H-01 工作包](issues/01-keybindings.md)。 本轮已确认选择见[完整绑定表](bindings.md)，本轮无正式配置差异，已取消原改键实施票；布局直达键后续再定。

Windows apply 已按用户决定开放，当前部署边界统一见[项目规格](../herdr-app/spec.md#further-notes)；具体改动按本项范围实施并先审查 diff。

### Sources

- [需求及用户决定](../herdr-app/spec.md)
- [Windows 配置管理边界](../herdr-app/history/2026-11-07-herdr-theme-windows-management.md)
- 安装版 Herdr App 指南的 Layouts、Keys 与 Commands 章节；本文记录接口能力，不代表按键实机验收已完成。
- [交付 WBS](../herdr-app/plan.md)
