# 青荷记账文档

这里保存当前架构说明、账务规则、功能实现记录、审计报告和历史验收材料。
新读者先看根目录 [README](../README.zh-CN.md)、[贡献指南](../CONTRIBUTING.md)
和 [CHANGELOG](../CHANGELOG.md)。

## 推荐阅读顺序

1. [系统架构与模块边界](01_系统架构与模块边界.md)
2. [数据模型与账务不变量](02_数据模型与账务不变量.md)
3. [数据分析引擎与指标口径](03_数据分析引擎与指标口径.md)
4. [数据可视化设计与交互规范](04_数据可视化设计与交互规范.md)
5. [Android 构建环境](05_Android构建环境与Valora版本对齐.md)
6. [旧版功能兼容策略](06_旧版Qinghe功能交叉引用与兼容策略.md)
7. [备份、恢复与 Schema 迁移](07_备份恢复与Schema迁移.md)
8. [测试、自检、性能与发布验收](08_测试自检性能与发布验收.md)
9. [二次开发指南与路线图](09_二次开发指南与路线图.md)
10. [代码 API 与文件索引](10_代码API与文件索引.md)

## 领域与功能资料

- [原仓库功能还原审计](11_原仓库功能逐项还原审计.md)
- [旧字段与当前行为交叉引用](12_原仓库字段与行为交叉引用.md)
- [本机构建与发布验收清单](13_本机构建与发布验收清单.md)
- [高级分析工作台](14_高级分析工作台与指标实现.md)
- [报告中心](15_报告中心生成对比与导出.md)
- [设置、数据健康与偏好](16_设置数据健康与偏好系统.md)
- [功能补全与验收](17_本次功能补全变更与验收.md)
- [微信与支付宝流水导入](18_微信支付宝流水导入与对账.md)
- [Phosphor 图标与许可](19_Phosphor图标系统桌面图标与许可.md)

## 阶段实施记录

- [流水导入实施与验收](20_微信支付宝流水导入实施计划与验收报告.md)
- [Phosphor 内置图标迁移](21_Phosphor内置图标迁移与验收.md)
- [导入、设置、性能与备份优化](22_导入设置性能与备份优化.md)
- [财务边界与规模化路线](23_财务边界与规模化路线.md)
- [流水筛选、分析跳转与纯色视觉](23_流水筛选分析跳转与纯色视觉重构.md)
- [交互、图表与导航修复](24_交互图表刷新与浮动导航修复.md)
- [预算删除、报告与计算审计](25_预算删除报告仪式与计算审计.md)
- [支付宝收入方向修复](26_支付宝收入方向修复与样例验收.md)
- [分析页参考图实施方案](27_分析页参考图实施方案.md)

这些文档记录对应阶段的设计与验收背景；当前行为以 `main` 分支代码、
[功能矩阵](project/FEATURE_MATRIX.md) 和最新 [CHANGELOG](../CHANGELOG.md)
为准。

## 代码入口

| 入口 | 作用 |
|---|---|
| `lib/main.dart` | Flutter 进程入口与状态初始化 |
| `lib/app.dart` | MaterialApp、主题和根页面 |
| `lib/features/shell.dart` | 五项主导航与一级页面切换 |
| `lib/state/ledger_store.dart` | 状态变更、余额联动与持久化 |
| `lib/core/finance_calculations.dart` | 统一财务计算口径 |
| `lib/features/import/` | 微信 / 支付宝解析、预览与批次导入 |
| `lib/features/analytics/` | 基础分析、详情页与高级分析 |
| `lib/features/reports/` | 报告生成、详情、对比与导出 |

## 归档目录

- `project/`：功能矩阵、实现说明和版本基线
- `audits/`：自检、最终功能核验和财务计算审计
- `validation/legacy/`：历史机器输出与匿名样例检查结果
- `history/changesets/`：阶段变更说明
- `history/deliveries/`：不再代表当前工程状态的旧交付元数据

## 仓库与工具

- 当前 Flutter 代码：<https://github.com/QuentinCrane/Qinghe-Ledger/tree/main>
- 旧 Vue 留档：<https://github.com/QuentinCrane/Qinghe-Ledger/tree/legacy-vue>
- 构建脚本：[`tool/build/`](../tool/build/)
- 验证脚本：[`tool/validation/`](../tool/validation/)
- 发布打包：[`tool/packaging/`](../tool/packaging/)

生成源码发布包时，使用 `python tool/packaging/create_release.py`。输出位于被
Git 忽略的 `dist/releases/`，不会把本机配置、签名材料或构建缓存写回仓库。
