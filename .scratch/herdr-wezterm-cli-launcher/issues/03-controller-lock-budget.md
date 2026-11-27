# 03: 锁等待预算短于合法 controller 临界区

Status: needs-triage
Type: task
Legacy ID: TD-2026-08-21-02
Blocked by: None
Source: `docs/exec-plans/tech-debt-tracker.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

> 由未解决技术债迁入；历史现场尚未重新验证，依赖关系需在分诊时复核，None 表示原记录未登记阻塞票。

## 原始记录

- **范围：** 目录锁与全局 Windows interop 锁各等待 10 秒，而持锁 controller 事务依法可运行至 15 秒。
- **风险与证据：** 合法的 10–15 秒事务可使同目录或其他目录的并发调用提前 lock timeout；这是有界 false-timeout/starvation 风险，不是已证明的 deadlock 或 lock leak。锁顺序固定且未发现 cycle，正常现场 registration 约 1–2 秒，最终验收未观察到用户可见事件。
- **建议解决：** 使用单一 end-to-end deadline 并按剩余临界区预算计算锁等待，或让 lock acquisition deadline 以明确余量超过 controller 最大持锁时间；只有证明 query/start/registration 原子性不受影响后才缩小全局锁范围。
- **关闭条件：** 增加同目录与不同目录回归：首个 controller 持续超过 10 秒但少于 15 秒时，第二次调用得到明确规定的排队/超时结果而非意外 lock timeout；测试同时证明无 lock-order cycle、异常退出后锁可释放，并通过真实并发人工验收。

## Comments

- 2026-11-08：迁移记录和原编号，保留原关闭条件与授权边界；待重新分诊。
