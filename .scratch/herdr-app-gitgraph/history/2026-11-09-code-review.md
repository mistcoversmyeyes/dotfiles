# GitGraph code-review

固定开工基线：9bd4a077311bd3582997cbf4e377a6146418567f。审查实现提交 21c3ef4，以及修复提交 e446a91；比较 git diff 9bd4a07...HEAD。按 mattpocock-skills:code-review 使用两个 fresh-context Agent，Standards 与 Spec 独立审查后分别复审，不合并或重排两个轴的发现。

## Standards

0 项发现。部署边界符合 FORCE_CONSTRAIN；topic / 原子提交 / 本地 tracker 状态符合仓库约束，未改 Agent 配置。固定 36 文件与指纹匹配，必要的两文件 NUL 修复、本地补丁和真实 Git 回归均可追溯，无新增规范违规或需处理的代码异味。

复审观察：新测试原先会进入 HOME 的 tests/。它导入仓库 source 路径，适合作为仓库资产，最终已在 .chezmoiignore 精确排除；不改变原有其他 tests 的管理策略。

## Spec

首次发现 P2：已提交中文文件名经 Git core.quotePath 转义后被误当字面路径，diff 查询返回空白。已在 e446a91 修复，独立复跑新回归通过；两个调用消费者均使用 NUL，无旧格式残留，未发现新增实现缺陷或范围扩张。

仍有 1 项验收缺口：G-A03 要求查看能力逐项核对真实 UI，详情/文件统计、已提交 diff、tracked diff、筛选和分页尚未真实交互验收。新增路径回归不能替代真实点击结果。ready-for-human 与保留未通过验收项准确，不将实现已提交误写为全票已验收。

Standards：0 项；Spec：0 项未修复实现问题，1 项已记录的人工验收缺口。
