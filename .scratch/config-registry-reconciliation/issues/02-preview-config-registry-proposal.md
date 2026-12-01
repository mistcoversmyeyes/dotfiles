# 02：本地扫描并预览登记提案

Status: resolved
Type: task
Blocked by: None

父工单 [01](01-automate-config-registry-reconciliation.md) · [规格](../spec.md)

## 目标

维护者可以在本地对固定的 `main` 快照运行一次完整预览，查看登记差异、归属理由和扫描报告。

## 验收

- [x] 在隔离的真实 Git 和 chezmoi 快照上整轮运行。首次扫描发现存量登记缺口，重扫仍发现当前缺口。已有单文件登记、递归目录登记和 ignore 均按规格判定。
- [x] 预览按实际用途优先复用登记名称，并为新用途建议名称。纯配置目录可整目录登记，混合目录逐文件登记。CLI 未安装时仍可为其受管配置生成映射。
- [x] 登记差异只包含确认缺失的映射。双重归属有可审阅的理由，待确认项和失效登记出现在报告中。待确认项与明确缺口同时存在时，仍产出明确缺口的提案。
- [x] 无可登记项时输出报告。整轮预览通过可控的分类结果验证以上行为，运行中不发起 CNB 写操作。

## 验证结果

- 运行 `python3 -B -m unittest discover -s .cnb/config-registry/tests -p 'test_preview.py'`，通过隔离 Git 和 chezmoi 快照的整轮验收。
- 使用 `python3 -B .cnb/config-registry/run.py --ref main` 预览本地 `main` 的 `32007cb`，列出 111 个待归类候选及 0 条失效登记。可用 `--classification` 提交 JSON 归类结果并预览登记差异。
