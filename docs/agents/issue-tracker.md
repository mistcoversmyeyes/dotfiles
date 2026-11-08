# Issue tracker: Local Markdown

本仓库的规格、工单和工作记录位于 `.scratch/`，纳入 Git；总入口为 [工作索引](../../.scratch/index.md)。

## 文件约定

- 每个主题一个目录：`.scratch/<feature-slug>/`。
- 规格正文：`spec.md`。沿用既有规格时直接更新该正文。
- 工单：`issues/<NN>-<slug>.md`，从 `01` 起编号，一票一文件。
- 可选执行计划：`plan.md`；是否编写由任务需要决定。
- 历史计划和证据：`history/`，保留原始日期、状态及验证边界。
- 工单顶部记录 `Status:`，取值见 [triage-labels.md](triage-labels.md)。
- 依赖写为 `Blocked by:`，使用同主题工单编号或跨主题文件链接；无依赖时写 `None`。
- 讨论追加到 `## Comments`，验证结论附证据位置。
- 迁移旧工单时记录 `Legacy ID:` 与原始来源；保留已有验收标准。
- 将新主题及其规格、工单或历史入口加入 `.scratch/index.md`。

## 技能操作

- “publish to the issue tracker”：在对应主题目录创建或更新文件。
- “fetch the relevant ticket”：读取指定工单、依赖和讨论。
- 已有规格是拆票依据时，工单引用该规格，正文保持一个维护位置。
- 迁移历史遗留待办默认 `needs-triage`；只有重新确认范围、前提和验收条件后，才标记 `ready-for-agent`。
- 普通实施工单供 Agent 执行前，必须为 `Status: ready-for-agent` 且所有依赖已 `resolved`；`needs-triage` 先分诊，`needs-info` 先补齐信息，`ready-for-human` 交由人工处理。

## Wayfinding

- 探索地图：`.scratch/<effort>/map.md`，包含 Notes / Decisions-so-far / Fog。
- 子票：`issues/<NN>-<slug>.md`；`Type:` 为 research / prototype / grilling / task。
- Wayfinding 的 frontier 仅包含所选 `map.md` 明确链接的子票；读取该地图的成员关系，不扫描目录内全部工单。
- 决策子票用 `Status: open` / `claimed` / `resolved` 表达生命周期；按类型派发，不要求 `ready-for-agent`。
- 从该地图 `Status: open` 且所有依赖已 `resolved` 的子票中，按编号选择下一票。普通实施工单和历史债务票依照前节的分诊就绪条件执行，不因共享目录而成为地图子票。
- 领取前保存 `Status: claimed`。
- 解决后追加 `## Answer` 和证据，设为 `resolved`，并向地图的 Decisions-so-far 添加结论和链接。
- 探索问题已解决只表示该问题有答案；实现验收按对应 task 的完成条件判断。

## 历史分支接入

旧分支进入 main 前先完成独立迁移提交，具体顺序和完成条件见 [分支约定](../constraints/BRANCHING.md)。路径沿革见 [首次迁移记录](../../.scratch/matt-skills-setup/migration.md)。
