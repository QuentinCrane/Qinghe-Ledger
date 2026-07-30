# 青荷记账 Flutter 重写版：最终功能核验报告

> 核验日期：2026-07-23  
> 对照仓库：`QuentinCrane/Qinghe-Ledger` 公开 `main` 分支  
> 构建基线：`QuentinCrane/Valora` 公开 `main` 分支

## 1. 对“是否都还原”的准确回答

**在你重新定义的产品边界内，可以确认原仓库公开的本地核心功能已经建立对应实现；不能声称原 React 工程被逐行、逐像素复制，也不能声称未在沙盒编译的代码已经百分之百通过 APK 构建。**

当前目标边界是：

- Flutter 全量重写；
- Android 优先；
- 完全本地；
- 不使用 Supabase；
- 不保留登录、注册和 Admin；
- 重点增强性能、视觉、数据分析和可视化。

在该边界内，原仓库的收支、钱包、预算、预算小项、预算模板、预算结算/归档、报销、日历、目标、分析、报告、分类、主题、本地档案、备份和小组件均有实现。

## 2. 原页面覆盖结论

| 原页面 | 结果 | Flutter 对应 |
|---|---|---|
| Home | 已还原并增强 | `features/home/home_page.dart` |
| AddExpense | 已还原 | `features/transactions/entry_editor.dart` |
| Transactions | 已还原 | `features/transactions/transactions_page.dart` |
| Wallets | 已还原 | `features/wallets/wallets_page.dart` |
| Budgets | 已还原并增强 | `features/budgets/budgets_page.dart` |
| BudgetDetail | 能力已合并 | 预算卡、小项编辑和操作菜单 |
| BudgetSettlement | 已还原并增强 | `budget_settlement_page.dart` |
| CalendarView | 已还原 | `calendar/calendar_page.dart` |
| Goals | 已还原 | `goals/goals_page.dart` |
| Analytics | 已还原并显著增强 | `features/analytics/*` |
| ReportsCenter | 已还原 | `reports/reports_page.dart` |
| FinancialReport | 已还原并增强 | 报告详情与快照 |
| Settings | 已还原并增强 | `settings/settings_page.dart` |
| Login | 主动删除 | 不使用云账号 |
| Register | 主动删除 | 不使用云账号 |
| Admin | 主动删除 | 不使用 Supabase 管理后台 |

## 3. 原 Store 覆盖结论

| 原 Store | 结果 | Flutter 对应 |
|---|---|---|
| `expenses.ts` | 已还原 | `LedgerEntry` + `LedgerStore` |
| `wallets.ts` | 已还原 | `Wallet` + 钱包 API |
| `budgets.ts` | 已还原并增强 | `Budget`、`BudgetItem`、结算档案 |
| `budgetTemplates.ts` | 已还原 | `BudgetTemplate` 与模板页面 |
| `categories.ts` | 已还原 | 默认/自定义分类与引用保护 |
| `goals.ts` | 已还原 | `Goal` 与目标页面 |
| `reports.ts` | 已还原并扩充统计 | `ReportSnapshot` |
| `theme.ts` | 已还原 | 模式、色彩、强度、密度、声音、隐私等 |
| `user.ts` | 本地化还原 | 用户名、头像引用、setup、标签 |
| `auth.ts` | 主动删除 | 无账户系统 |

## 4. 原导出 Schema 覆盖结论

### 4.1 真源字段

以下原字段均存在导入或导出映射：

- `expenses`
- `wallets`
- `budgets`
- `budgetItems`
- `goals`
- `reports`
- `budgetTemplates`
- `categories`
- `theme`
- `user`
- `tags`

### 4.2 派生兼容字段

保留：

- `budgetsNested`
- `archivedBudgets`
- `activeBudgets`
- `stats`
- `meta`

### 4.3 重写版新增字段

- `schemaVersion: 6`
- `budgetSettlements`
- 明确的 `reimbursement_expected`
- 明确的 `reimbursed_amount`
- `reimbursement_status` 支持 `partial`
- 报告中的 `grossExpense`、`reimbursedAmount`、`netExpense`、`cashFlow`、分类快照、来源快照等；
- 微信/支付宝流水元数据与 `importBatches` 批次审计。

## 5. 原业务规则覆盖结论

已复核的核心规则：

1. 支出扣钱包，收入加钱包；
2. 修改交易先撤销旧影响，再施加新影响；
3. 删除已报销支出时回滚原钱包和报销钱包；
4. 预算只统计自身日期区间；
5. 预算占用按 `max(0, amount - reimbursedAmount)`；
6. 报销金额不超过预期报销额；
7. 被引用的钱包、分类和预算小项不能直接删除；
8. 预算模板创建的新预算和小项使用全新 ID；
9. 预算结算生成冻结快照，而不是依赖后续实时数据；
10. 旧备份导入后重建派生预算统计，不信任旧 `spent_amount` 缓存；
11. 金额统一使用整数分，避免浮点累计误差；
12. 导入数据中的孤儿引用会被修复或清除。

## 6. 分析和可视化增强结论

原仓库 Analytics 的图表、可支配资产和预算表现目标已经保留，并扩充为基础分析与高级分析工作台：

- 月/季度/年多周期；
- 与上一周期对比；
- 原始支出与净支出并列；
- 报销扣回；
- 现金流和累计现金流；
- 分类结构与分类排行；
- 钱包流量；
- 预算时间进度与超支预测；
- 日历热力图；
- 中位数、波动系数、无支出日；
- 财务健康分；
- 自动洞察与风险提示；
- 交互点选、分区查看、减少动态效果降级。

该模块是“功能语义增强”，不是对 Recharts 图表的像素复制。

## 6.1 第二轮详细补全

新增自定义日期、钱包/分类/标签筛选、星期与时段分布、周期性消费候选、IQR 异常大额、报销账龄、待报销明细和数据质量信号。报告中心新增生成前预览、季度类型、章节选择、复盘备注、搜索筛选排序、跨报告对比、Markdown 复制和系统文件保存。设置新增默认记账值、分析口径、金额格式、分类标签管理、数据健康审计、引用修复和精确重复清理。详细见 `docs/14`–`docs/17`。

## 6.2 微信与支付宝官方流水导入

在原仓库本地功能基础上新增完整官方账单导入链：

- 微信：`服务 → 钱包 → 账单 → 更多（三个点） → 下载账单 → 用于个人对账`；
- 支付宝：`我的 → 账单 → 更多（三个点） → 开具交易流水证明 → 用于个人对账`；
- 微信 XLSX 动态表头、共享字符串和 Excel 日期序列；
- 支付宝 GB18030/UTF-8 CSV、引号、逗号、换行和制表符清理；
- 目标钱包、批次标签、平台标签、原分类标签、支付方式标签；
- 自动分类、默认分类、逐笔分类覆盖和逐笔追加标签；
- 支出、收入、退款、中性、无效行筛选；
- 订单号优先去重、导入批次审计和整批撤销；
- 默认不影响当前钱包余额，用户可主动开启；
- 导入结果进入交易、首页、日历、标签、来源分析和报告。

平台退款被保存为 `isRefund=true` 的扣回记录：不会计入普通收入，并会从全局净支出、来源净支出和报告现金流中扣除。无法可靠关联原消费分类的退款不会被擅自倒扣到某个分类，分类结构与总净支出会分别呈现。

真实样例的匿名结构核验见 `STATEMENT_SAMPLE_VALIDATION.txt`。样例原文件包含私人账务数据，未放入交付包。

## 6.3 Phosphor 内置图标迁移

根据用户提供的 `phosphor-icons(1).zip`，导航、操作、分析、报告、设置、导入和分类图标已统一替换为 Phosphor Icons。工程直接内置裁剪后的 Regular、Bold、Fill 字体子集，不再依赖第三方 Flutter 图标包。

- 运行时代码中直接 Material `Icons.*` 引用：0；
- 内置字形总数：237；
- 自定义分类可选择 170 个经过筛选的财务与生活相关图标；
- 旧分类 icon key 保持兼容；
- README 与设置页鸣谢 https://phosphoricons.com；
- 原始完整图标 ZIP、PNG、SVG 不进入交付包。

## 7. 有意差异与未宣称等价项

### 7.1 主动删除

- Supabase；
- Login/Register；
- Admin；
- Web/PWA/Capacitor；
- 浏览器 localStorage/Supabase 双模式。

### 7.2 有意重构

- 页面不再直接修改多个 Store；
- 核心账务统一进入 `LedgerStore`；
- 独立 BudgetDetail 合并为移动端预算交互；
- 报告中心与报告详情统一为一个 Flutter 模块；
- 持久化改为 Android 私有原子 JSON 文件。

### 7.3 当前边界

- 多次报销到不同钱包尚未拆成独立报销记录表；
- 支付平台退款通常无法可靠回连原消费分类，因此分类分布保留原消费结构，退款在净支出和来源层单独扣回；
- 没有 OCR、票据附件、语音记账和生物识别；
- 没有云同步；
- 没有在本沙盒实际编译 APK；
- 没有真机性能基准。

## 8. 最终字段级审计补丁

最终打包前额外完成了以下兼容修复：

1. 默认分类恢复为原仓库 15 个稳定 ID，补回 `education`、`medical`、`clothing`、`investment`、`part_time`、`gift`、`other_income`；
2. 早期重写别名不仅修流水，也修预算小项和预算模板；
3. 自定义分类支持编辑，默认分类保持不可编辑；
4. 钱包、预算、预算小项和目标保留旧 JSON 的 `user_id/created_at`；
5. Schema v2–v6 中即使金额以 `1234.0` 表示，也按 1234 分规范化，不会误作 1234 元；
6. 增加分类别名、元数据往返和分类编辑的测试源码。

## 9. 构建版本对齐结论

项目采用：

- Dart `>=3.3.0 <4.0.0`；
- `liquid_glass_easy 2.0.1`；
- 内置 Phosphor Icons 2.1 字体子集；
- Android API 24 起；
- Gradle 8.14；
- AGP 8.11.1；
- Kotlin 2.2.20；
- JDK/JVM Target 17。

这些值与 Valora 当前公开配置一致。工程没有额外引入需要单独安装的全局构建工具；Gradle Wrapper 已随项目提供。Flutter SDK 继续使用能够编译 Valora 的现有安装。

## 10. 最终判定

### 功能恢复判定

- 本地账本核心：通过文件级映射审计；
- 原 Schema：通过字段级兼容审计；
- 钱包/预算/报销联动：通过代码推演和测试源码覆盖；
- 分析与报告：已恢复且增强；
- 云端与账户：按需求主动删除；
- 逐行/逐像素复制：不属于目标，也未作此声明。

### 工程验证判定

- 离线结构检查：通过；
- 文档与源码映射：通过；
- ZIP 完整性与校验和：最终打包后执行并在顶层附带结果；
- Flutter 编译、测试和 APK：必须在本机执行，当前环境无法证明。

因此，这个交付包适合作为完整重写工程继续编译和迭代，但在本机 `flutter analyze`、`flutter test` 和 APK 构建通过之前，不应把它称为已经发布验证的最终成品 APK。


## 10. 1.8.0 用户反馈修复核验

| 问题 | 处理结果 | 主要实现 |
|---|---|---|
| 导入日期文字越界 | 已修复 | 日期卡片单行缩放、固定间距与两位日期 |
| 下拉层为直角 | 已修复 | `QingheSelectField`、全局 Sheet/Menu 圆角、剩余 Dropdown 显式圆角 |
| 流水页重复导入条 | 已移除 | 仅保留 AppBar 导入按钮 |
| 新建预算窗口太小 | 已放大 | 约 82% 屏高表单 |
| 消费节奏详情不足 | 已拆分 | 每日收支、平滑趋势、星期偏好、热力和峰值日 |
| 高级图表种类和稳定性 | 已增强 | 分段现金流、每日柱状、分类排行；累计现金流边界修复 |
| 分析日历无响应 | 已修复 | 真实日期选择器 |
| 缺少手动刷新 | 已增加 | 从磁盘刷新和派生数据重算 |
| 底部导航不浮动 | 已恢复 | 纯色圆角悬浮 NavigationBar |
| 钱包/小项不能选图标 | 已增加 | 完整 Phosphor 图标选择器与钱包 icon 字段 |

本轮没有改变 1.7.0 的纯色、克制、无装饰性渐变视觉方向。


## 10. 1.9.0 追加核验

- 预算支持可控删除；删除不会改动流水、报销或钱包余额。
- 结算档案默认保留，也可在明确确认后同步删除。
- 报告生成进入四阶段封存流程，并支持摘要复制和 Markdown 纪念卡保存。
- `FinancialCalculations` 统一实时分析、高级分析和报告的核心公式。
- 已修复平台退款高于本期支出时现金流被净支出下限吞掉的问题。
- 完整公式、边界和已知限制见 `CALCULATION_AUDIT_REPORT.md`。


## 11. 1.9.1 支付宝方向与计算复核

- 用户样例支付宝 CSV 为 GB18030，表头位于第 24 行，共 436 条明细；
- 原文件明确且状态有效的普通收入为 6 条；
- 176 条“余额宝-收益发放”虽然原方向为“不计收支”，现按投资收入导入，合计 12.75 元；
- 6 条自动转入、账户互转或更换货基记录继续保持中性；
- 支出字段优先级高于退款关键字，避免“退款保障”等商品文字把真实支出误改收入；
- 历史修复只匹配支付宝、投资理财、中性旧记录和高度明确的收益特征，不修改钱包余额；
- 预算占用、结算、预测和健康统计排除不计收支记录；
- 导入跳过数不再重复包含重复数；
- 基础分析、高级分析和报告继续共享 `FinancialCalculations`。

原始样例包含私人账务信息，不进入交付包；匿名结果保存在 `../validation/legacy/ALIPAY_DIRECTION_VALIDATION.txt`。
