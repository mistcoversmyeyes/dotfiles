# Windows apply

Spec status: Current

## Problem Statement

仓库此前通过全局规则与 Windows 全量 ignore 禁止 apply，阻塞了 Windows Herdr 配置维护。用户于 2026-11-09 明确要求全面放开 Windows apply。

## Solution

Windows 与 Linux Server / WSL 一样可使用 chezmoi apply，移除整个平台的禁令与全量 ignore，不设置 Herdr 专属 allowlist。具体配置的平台差异继续使用 chezmoi 模板与 ignore 表达。

## User Stories

1. 作为 Windows 配置维护者，我希望正常使用 chezmoi apply，以统一管理已适配的配置。
2. 作为多平台用户，我希望用平台条件区分配置，以避免将仅适用于一个平台的配置部署到其他平台。

## Implementation Decisions

- 仓库部署规则由 FORCE_CONSTRAIN.md 维护，AGENTS.md 与架构入口同步反映支持平台。
- 移除 `.chezmoiignore` 的 Windows 全量 `*`；Windows 不再被整体屏蔽。
- Herdr 配置恢复为 Windows 管理目标，Linux / WSL 继续忽略；不修改现有配置内容。
- 非 Windows shell 外部依赖的原有条件保留；此次不恢复已退役的 Git Bash 美化配置。
- 开放 apply 能力与平台兼容性验收分别记录；不宣称全部现有配置已适配 Windows。
- apply 前沿用 diff 审查、正确 source / 目标 HOME 及秘密管理规则。此变更本身不执行真实 HOME apply。

## Testing Decisions

- 在隔离 source / destination 核实实际 Windows 与 Linux 模板上下文。
- Windows 能管理通用 fixture 与四个现有 Herdr 配置；Linux 的原 fixture 清单不变且不管理 Herdr。
- `.scratch` 与 `docs/agents` 继续排除；真实配置、外部依赖声明和历史证据不因规则变更被修改。
- H-01 / H-02 解除部署阻塞即可领取，具体功能验收仍按各自规格执行。

2026-11-09 隔离检查：Linux fixture 为原有 5 文件，Windows fixture 为通用 5 文件加 Herdr 4 文件；四份 Herdr 渲染结果与 source 一致。两票验收清单和需求表未改变，全部本地 Markdown 导航链接可解析。未执行真实 HOME apply。

## Out of Scope

执行真实 HOME apply、重写所有配置为 Windows 兼容版本、恢复 Git Bash 美化、安装扩展、修改实际键位，以及 push / merge。

## Further Notes

- 本决定取代[旧 Windows Git Bash 退役规格](../retire-windows-git-bash-target/spec.md)中整个平台不允许部署的部分，保留退役事实与历史证据。
- [Herdr 工作流](../herdr-app/spec.md)继续按两个独立 session / 分支交付快捷键与 GitGraph；本次只解除共享部署前提。
