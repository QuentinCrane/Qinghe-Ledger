# 文档目录

- `00_技术文档索引.md`：现有编号技术文档的总索引。
- `project/`：功能矩阵、实现约定和版本基线。
- `audits/`：功能核验、自检和计算审计报告。
- `validation/`：静态检查、样例核验和历史机器输出。
- `history/changesets/`：按日期保存的阶段变更说明。
- `history/deliveries/`：不再代表当前工程状态的旧交付元数据。

根目录只保留进入项目、构建和发布时需要优先看到的文件。

新的源码发布包通过 `python tool/packaging/create_release.py` 生成到被 Git
忽略的 `dist/releases/`，不再把 ZIP、文件清单和校验和写回仓库根目录。

维护工具按职责位于 `tool/fonts/`、`tool/validation/` 和
`tool/packaging/`。
