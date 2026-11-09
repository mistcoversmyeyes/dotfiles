# Herdr 旧分支接入 main 的增量迁移

日期：2026-11-08。此文件记录路径沿革和冲突处理，不是新的产品实现。

后续变更：文中 Windows 部署禁令属于当时的 main 边界，已由 2026-11-09 的 [Windows apply 决定](../../windows-apply/spec.md)取代；下文保留原迁移事实。

## 来源

- 迁移前旧分支：eabdb5346c24d6b71fc688c9f6b119bea4a4fd2c
- 接入 main：160c11601940d5a82a3d51d8d13e35c69e2a64ec
- 原始正文可从迁移前提交及下表旧路径读取，原恢复引用为 `refs/backup/herdr-app-config/pre-main-rebase-20261108-230742`。
- rebase 保留六个原提交的主题；本迁移作为独立提交，不混入配置内容改动。

## 路径映射

| 旧路径 | 新位置 |
|---|---|
| `docs/specs/2026-11-07-herdr-workflow-requirements.md` | [.scratch/herdr-app/spec.md](../spec.md) |
| `docs/specs/2026-11-08-herdr-delivery-wbs.md` | [.scratch/herdr-app/plan.md](../plan.md) |
| `docs/specs/2026-11-07-herdr-theme-windows-management.md` | [.scratch/herdr-app/history/2026-11-07-herdr-theme-windows-management.md](2026-11-07-herdr-theme-windows-management.md) |
| `docs/specs/2026-11-08-herdr-keybindings-spec.md` | [.scratch/herdr-app-keybindings/spec.md](../../herdr-app-keybindings/spec.md) |
| `docs/specs/2026-11-08-herdr-gitgraph-spec.md` | [.scratch/herdr-app-gitgraph/spec.md](../../herdr-app-gitgraph/spec.md) |
| `docs/exec-plans/active/2026-11-08-herdr-h01-keybindings.md` | [.scratch/herdr-app-keybindings/issues/01-keybindings.md](../../herdr-app-keybindings/issues/01-keybindings.md) |
| `docs/exec-plans/active/2026-11-08-herdr-h02-gitgraph.md` | [.scratch/herdr-app-gitgraph/issues/01-gitgraph.md](../../herdr-app-gitgraph/issues/01-gitgraph.md) |

## 状态与边界

- H-01 / H-02 分别记录 Legacy ID，按本地一票一文件约定接入；验收清单和原实现边界保留。
- 已撤回的错误 CNB issue 仍保持关闭，不重新使用外部项目 tracker。
- “本仓库尚未初始化”的旧结论已由 main 的实际本地 tracker 配置取代。
- 当前 main 明确禁止 Windows apply；旧分支中的 Windows 管理例外不覆盖新规则。四份 Herdr 配置保留为 source，所有平台均忽略该目录，不执行 apply。
- 两票因原 Windows 部署验收与现行约束尚不一致，状态为 needs-info；不得仅因迁移了文档而标成已就绪或已完成。
- Editor 继续暂缓，保留原调研与探针。参考资料仍在 docs/references，不另造第二份正文。

## 完成检查

- 本分支不再保留 docs/specs 与 docs/exec-plans 的当前工作入口；新位置加入总索引，导航链接按新路径调整。
- 所有既有 main tracker 文档及原有工单保留；根入口使用 main 的 Matt 配置，KEY_INFO 继续保持精简。
- 四个配置文件的 Git blob 与 rebase 前逐项相同；实际产品、Windows HOME 和运行状态均未修改。
- 验证证据见[验证记录](2026-11-08-main-rebase-verification.md)。
