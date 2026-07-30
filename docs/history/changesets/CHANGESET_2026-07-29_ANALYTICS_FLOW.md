# 2026-07-29 分析页资金分流改造

## 修改范围

- `lib/features/analytics/analytics_page.dart`
- `lib/features/analytics/analytics_charts.dart`

## 主要实现

1. 新增 `AnimatedMoneyFlowChart`，使用 `CustomPainter` 绘制一个流入节点、中心分流点和三个资金去向分支。
2. 使用 `AnimationController` 驱动沿路径移动的光点；系统开启“减少动态效果”时停止连续动画并保留静态状态。
3. 支持点击任一去向卡片聚焦该分支，其他分支自动降低不透明度。
4. 当净现金流为负时，“资金缺口”分支的光点反向移动，表达需要外部资金补充，而不是普通资金流出。
5. 使用纯色路径和透明度层次，不引入装饰性渐变。
6. 资金流入口径：
   - 本期实际流入 = 原始支出 + 净现金流，即普通收入、本期到账报销与平台退款扣回之和。
   - 必要支出与弹性消费合计等于原始支出。
   - 正现金流显示为储蓄沉淀；负现金流显示为资金缺口。
   - 必要支出占比依据分类名称启发式估算，分类不足时使用 65% 兜底，仅用于洞察展示。

## 页面结构

分析总览依次展示：财务脉搏、核心指标摘要、资金去向、收支趋势、消费结构、消费节奏、支出日历与自动洞察。趋势、结构、预算和高级分析入口继续保留。

## 验证

- 离线 Dart/Java 括号与字符串结构扫描通过。
- 相对 Dart import 检查通过。
- 原项目静态检查中已有的 Schema v6 文档标记、直接 Material 图标和缺少测试源码问题仍然存在，本次未扩大处理范围。
- `flutter analyze --no-pub`（两处触碰文件）通过且无问题。
- `flutter test --no-pub test/analytics_engine_test.dart test/calculation_consistency_test.dart test/recovery_events_test.dart`：8 项通过。
- `flutter build apk --release --no-pub` 通过，生成 26,472,932 字节的 Release APK。
