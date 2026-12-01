# 03：本地验证 PR 生命周期

Status: resolved
Type: task
Blocked by: [02 本地扫描并预览登记提案](02-preview-config-registry-proposal.md)

父工单 [01](01-automate-config-registry-reconciliation.md) · [规格](../spec.md)

## 目标

通过同一个整轮任务入口和可控的 CNB 响应，验证自动提案从最新 `main` 创建、复用、替换及关闭的全过程。

## 验收

- [x] 存在可登记缺口时，以本轮固定的 `main` 提交为分支起点，以 `main` 为 PR 目标。PR 包含全部明确缺口，双重归属的说明可供审阅。
- [x] 相同映射集合复用原 PR。映射变化时从最新 `main` 生成完整提案，先成功创建新 PR 并在描述中链接被取代的旧 PR，再关闭旧 PR。
- [x] 成功扫描确认旧 PR 的所有目标均已登记、移除或被 ignore 排除时，关闭该 PR。扫描失败、替代 PR 创建失败或旧目标仍待确认时，保留受影响的旧 PR。
- [x] 无可登记项时不创建 PR。人工 PR 不进入自动处理范围。人工关闭的提案中，未被登记或排除的缺口在后续扫描仍可发现。
- [x] 本地整轮测试核对报告、登记差异、PR 内容和对 CNB 替身发出的操作，直接断言创建替代 PR 与关闭旧 PR 的顺序。

## 验证结果

- `python3 -B -m unittest discover -s .cnb/config-registry/tests` 通过整轮本地测试。PR 替身记录了新建、复用、替换、关闭及失败保护。创建成功但关闭失败的情况可在下一轮使用替代 PR 的关联记录继续处理。
