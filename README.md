# k-cloud-oci

K0998 · _runtime运行时规范模型 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

按 https://github.com/opencontainers/runtime-spec/tree/v1.2.0 检查 Linux OCI 1.1.0 或 1.2.0 配置子集，固定 rootfs、用户与进程参数、绝对工作目录、环境项，要求新建 pid 与 mount 命名空间，拒绝 hooks 和命名空间路径。受信目录单写者按字节比较并原子安装 config.json，截止时间在提交前检查。非完整规范校验，不审查挂载、权限和其他扩展字段，不提供安全隔离或执行容器。

## 使用与验证

在消费项目运行 `k add kense-labs/k-cloud-oci` 和 `k lock`，然后在源码中使用 `import cloud_oci;`。

[实现](cloud_oci.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

五个 UID、四种 cwd、四种第二命名空间、两个根路径。端到端检查真实目录、符号链接、原子创建与替换、重放和过期保留。未模拟崩溃、竞态、磁盘满或内核调用。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
