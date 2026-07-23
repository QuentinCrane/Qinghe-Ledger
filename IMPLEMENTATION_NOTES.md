# 实现说明

## 数据链路

```text
Flutter Widget
  ↓ 用户事件
LedgerStore（业务不变量与回滚）
  ↓ JSON Schema v6
PlatformStorage MethodChannel
  ↓
Android 私有文件 qinghe_ledger.json
  ↓ 每次成功提交后
QingheSummaryWidget 原生桌面小组件刷新
```

## Schema 版本

- v1：旧 Web 数据，金额通常是“元”的小数；导入时转换为整数分。
- v2：首次使用整数分；当前仍完整兼容。
- v3：在 v2 基础上加入预算模板、预算结算、本地档案和增强报告字段。
- v4：加入默认记账与分析偏好、金额展示与确认偏好，以及报告章节、备注和更详细的快照。
- v5：补充视觉呈现与启动图标偏好。
- v6：补充微信/支付宝流水元数据、导入批次、去重与批次撤销。

## 关键决定

- 不使用 Supabase、账号系统或 release 网络权限。
- 依赖版本对齐 Valora：Dart 约束、`liquid_glass_easy`、Gradle、AGP、Kotlin、JDK 与 minSdk。
- 当前不引入 Drift/Riverpod/GoRouter，避免在用户已有 Valora 环境外增加插件和生成代码配置；功能边界仍保留未来替换接口。
- 金额一律整数分；UI 输入/输出才做元与分转换。
- 新增、更新、删除、报销必须先撤销旧钱包影响，再施加新影响。
- 文件持久化使用 tmp → bak → target 原子替换策略。
- 分析计算集中在 `AnalyticsEngine`，图表只消费快照，不在 `build()` 中重复聚合账本。
