# k-cloud-oci

K0998 · _runtime运行时规范模型 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

按 https://github.com/opencontainers/runtime-spec/tree/v1.2.0 检查 Linux OCI 1.1.0 或 1.2.0 配置子集，固定 rootfs、用户与进程参数、绝对工作目录、环境项，要求新建 pid 与 mount 命名空间，拒绝 hooks 和命名空间路径。受信目录单写者按字节比较并原子安装 config.json，截止时间在提交前检查。非完整规范校验，不审查挂载、权限和其他扩展字段，不提供安全隔离或执行容器。

## 架构与安装

根门面 [`cloud_oci.k`](cloud_oci.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import cloud_oci;`：

```sh
k add kense-labs/k-cloud-oci --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](cloud_oci.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：五个 UID、四种 cwd、四种第二命名空间、两个根路径。端到端检查真实目录、符号链接、原子创建与替换、重放和过期保留。未模拟崩溃、竞态、磁盘满或内核调用。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
