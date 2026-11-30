# 01: VS Code 系统开发常用文件格式编辑体验优化

Status: needs-triage
Type: task
Legacy ID: DEV-01
Blocked by: None
Source: `docs/exec-plans/dev-tools-backlog.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> 由系统开发工具体验优化 Backlog 迁入；Nix／CMake／DeviceTree／Kconfig 批次与 CUDA 确认已完成，其余格式（如汇编、链接脚本等）按需继续，依赖关系与后续范围需在分诊时复核，None 表示原记录未登记阻塞票。

## 原始记录

- **范围：** 合并原“系统开发常用文件格式的编辑支持”和“Makefile 编辑体验”；关注补全、说明、定义跳转、符号搜索及 snippets，并考虑插件开销。
- **原状态：** Nix／CMake／DeviceTree／Kconfig 批次已验收并合入 `integrate/systemetic-dev-tools-optimize`；CUDA 基础编辑由用户确认完成；其他格式按需继续。

### DEV-01 已完成批次与整合记录（2026-11-05）

- Nix、CMake、DeviceTree、Kconfig 已完成真实 Default／WSL 验收；规格和实施计划随 `feat/vscode-system-editing` 合入 `integrate/systemetic-dev-tools-optimize`。见[规格](../../vscode-system-formats/spec.md)、[完成计划](../../vscode-system-formats/history/2026-10-17-vscode-system-formats.md)及[验收结果](../../../docs/generated/vscode-devicetree-client-acceptance.md)。
- CUDA 基础编辑插件由用户于 2026-10-27 确认已配置完成；本次合入只记录该确认，没有新增 CUDA 配置，也不处理工具链维护。GPU 调试与性能分析未纳入本轮实施范围。
- 本次使用普通 merge 保留四个已发布功能提交，不重写共享历史、不推送、不执行 HOME apply。此前验收报告中的“尚未合入”保留为当时快照，当前整合状态以本条和 Git 历史为准；更广泛的格式覆盖仍可按实际需求继续。

## Comments

- 2026-11-27：自 `docs/exec-plans/dev-tools-backlog.md` 迁入，保留原编号 `DEV-01`、已完成批次记录与后续扩展边界；默认标为 `needs-triage`。
