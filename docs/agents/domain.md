# Domain Docs

本仓库采用 single-context 领域文档布局。

## 探索前按需阅读

- 根目录 `GLOSSARY.md`：读取相关领域术语。
- `docs/adr/`：读取与当前问题有关的架构决策。
- 当前主题的 `.scratch/<feature>/spec.md`：读取现行设计及其状态。

GLOSSARY 或 ADR 尚未存在时直接继续；由 domain-modeling 在术语或决策确实明确后按需创建。

## 使用规则

- 命名领域概念时使用 glossary 定义的术语；遇到真实缺口，留待 domain-modeling 澄清。
- 输出与已有 ADR 冲突时，指出冲突的 ADR 和建议重议的原因。
- `.scratch/<feature>/history/` 和带 Deprecated 标记的规格用于追溯；先依据现行仓库约束与当前规格作决定。
- 历史计划中的技能要求和执行命令属于当时记录，不自动启动新的工作流。
