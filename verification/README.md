# 有限域契约验证

- 实现提交 `e2bb1d03a85b4cd83a6033ff644839e701ea5290`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为按 https://github.com/opencontainers/runtime-spec/tree/v1.2.0 检查 Linux OCI 1.1.0 或 1.2.0 配置子集，固定 rootfs、用户与进程参数、绝对工作目录、环境项，要求新建 pid 与 mount 命名空间，拒绝 hooks 和命名空间路径。受信目录单写者按字节比较并原子安装 config.json，截止时间在提交前检查。非完整规范校验，不审查挂载、权限和其他扩展字段，不提供安全隔离或执行容器。
- [独立判据及枚举](model.k) 生成 160 个观察值，期望为真的有 4 个，为假的有 156 个。
- 输入边界为五个 UID、四种 cwd、四种第二命名空间、两个根路径。端到端检查真实目录、符号链接、原子创建与替换、重放和过期保留。未模拟崩溃、竞态、磁盘满或内核调用。
- 契约文件 SHA-256 为 `52a1c111e3b655b65b99d939fa3b43f42cbe5385f6a2c054635e549b34dcc149`。

## 结果

```text
states: 319 generated, 160 distinct, 0 left on queue, depth 2
actions (times enabled): Done=159 Evaluate=159
VERDICT: PASS
states: 321 generated, 161 distinct, 0 left on queue, depth 2
actions (times enabled): Done=160 Evaluate=160
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `!seen[0] || !seen[1]` 改为 `!seen[0] && !seen[1]` 后，第 4 号观察值出现反例。预期 0，实际 1，后置条件 1。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
