# 首次文档迁移验证记录

日期：2026-11-08

## 范围

对照 [迁移映射](../migration.md) 中的 `0c34a1074464c44bb9951607456a83afa5078a19` 基线验证。本次只验证文档、路径和部署边界，未运行 Herdr 现场验收或真实 HOME apply。

## 内容与导航

- 通过 `git show <baseline>:<old-path>` 读取 4 份规格与 2 份执行计划；去除声明的状态、来源、归档说明并归一化导航路径后，正文与基线逐份相同。
- 3 条未解决技术债和 1 条已解决产品债的原记录正文完整保留，原编号唯一；迁入状态分别为 `needs-triage`、`resolved`。
- 所有 Markdown 导航链接检查目标存在，并检查本地 Markdown 标题锚点；代码围栏中的历史命令不作为当前导航。
- 旧目录已移除，当前入口无旧路径；旧路径仅用于来源、迁移映射和标注的历史记录。
- 三个技能配置存在，五个 canonical role 原名映射，根入口只有一个 Agent skills 区块。
- 仓库范围内没有 Agent TOML 配置，本次未创建或修改 Agent/Skill 配对。
- `git diff --check` 通过；变更限于文档、导航及 `.chezmoiignore`。

会话核验脚本：`/tmp/verify_matt_migration.py`。该临时脚本逐项执行以上断言，不属于仓库运行时或持久测试套件。

## chezmoi 隔离验证

复制实际 `.scratch/`、`docs/agents/`、根维护文档和 `.chezmoiignore` 到临时 source，添加 `.config/sentinel.txt` 的 source fixture 以及嵌套技能文档。使用临时 config、destination、cache 和 persistent-state；关闭 externals 刷新。

- 使用 `--override-data` 分别指定 Linux、Windows，并用 `execute-template '{{ .chezmoi.os }}'` 确认模板实际看到的 OS。
- Linux：managed 文件列表只含现有 4 个根维护文档与 runtime sentinel，共 5 个；`.scratch/`、`docs/agents/` 及其嵌套文件均不进入 target。
- Windows：managed 文件列表为空。
- 初次 fixture 使用空 config 时，chezmoi 的 override-data 出现 nil-map panic；临时 config 添加 `[data]` 后复测通过。该现象未触发对仓库运行时配置的修改。

会话核验脚本：`/tmp/verify_matt_boundary.py`。验证使用独立临时目录，不读取 1Password，不执行任何 apply。

## 后续消费

本地工单规则供 `to-spec`、`to-tickets`、`triage`、`wayfinder` 等工程技能读取；领域文档规则供探索、评审和 domain-modeling 使用。后续可直接维护 `docs/agents/*.md`。

## 合入前复核修正

独立复核发现，原“未关闭、未领取且依赖已解决”的领取条件未区分地图决策子票与普通实施工单。已明确：普通实施工单执行前必须为 `ready-for-agent` 且依赖已解决；Wayfinding 仅选择所选地图明确链接的子票，以 `open` / `claimed` / `resolved` 表达生命周期，不要求 triage 就绪标签。共享目录中的历史债务和普通实施工单不会自动成为地图子票。
