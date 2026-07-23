# 代码 API 与文件索引

## 1. `entities.dart`

### 枚举

- `EntryType`：expense / income；
- `WalletType`：daily / savings / credit / other；
- `BudgetStatus`：active / archived；
- `ReimbursementStatus`：none / pending / partial / reimbursed。

### 工具

- `newId()`；
- `moneyFromYuan()`；
- `moneyText()`；
- `moneyFromStoredValue()`；
- `colorFromStoredValue()`。

### 实体

- `Wallet`；
- `Category`；
- `LedgerEntry`；
- `Budget`；
- `BudgetItem`；
- `Goal`；
- `ReportSnapshot`；
- `ImportBatch`、`ImportApplyResult`。

## 2. `LedgerStore` 公开写操作

| 方法 | 作用 |
|---|---|
| `initialize()` | 加载或创建种子数据 |
| `addEntry()` | 新增交易并改变钱包 |
| `updateEntry()` | 撤销旧交易后应用新交易 |
| `deleteEntry()` | 回滚交易和报销后删除 |
| `reimburse()` | 部分或全部报销入账 |
| `addWallet()` / `updateWallet()` | 钱包维护 |
| `deleteWallet()` | 有引用时拒绝删除 |
| `addBudget()` / `updateBudget()` | 预算维护 |
| `archiveBudget()` | 归档预算 |
| `addBudgetItem()` / `deleteBudgetItem()` | 预算项维护 |
| `addGoal()` / `updateGoal()` / `deleteGoal()` | 目标维护 |
| `addCategory()` | 自定义分类 |
| `createReport()` / `deleteReport()` | 生成带章节、备注、趋势、来源、退款、对比和建议的报告快照 |
| `importStatementBatch()` | 写入已预览的微信/支付宝流水并生成批次审计 |
| `undoImportBatch()` | 删除整批导入流水并按余额策略反向回滚 |
| `updatePreferences()` | 默认记账、分析和金额展示偏好 |
| `repairReferencesAndPersist()` | 修复无效引用并原子保存 |
| `removeExactDuplicateEntries()` | 删除精确重复流水并回滚钱包影响 |
| `setDarkMode()` | 主题切换 |
| `setReducedMotion()` | 动画降级 |
| `importJson()` / `exportJson()` | Schema 转换 |
| `importFromFile()` / `exportToFile()` | Android 文件选择器 |
| `reset()` | 清空并重建默认数据 |

### 只读查询

- `totalBalance`；
- `entriesIn()`；
- `expenseIn()`；
- `incomeIn()`；
- `spentForBudget()`；
- `spentForItem()`；
- `walletById()`；
- `categoryById()`；
- `budgetById()`。

## 3. Analytics API

### 周期

- `AnalyticsPeriod.fromAnchor()`；
- `shift()`；
- `previous`；
- `calendarDays`。

### 构建

```dart
final snapshot = AnalyticsEngine.build(
  period: period,
  entries: store.entries,
  categories: store.categories,
  wallets: store.wallets,
  budgets: store.budgets,
  budgetItems: store.budgetItems,
);
```

### 输出模型

- `AnalyticsSnapshot`；
- `AnalyticsSeriesPoint`；
- `CategoryAnalytics`；
- `WalletAnalytics`；
- `BudgetAnalytics`；
- `HeatmapDay`；
- `FinancialInsight`。

### 高级分析

- `DeepDiveFilter`：日期、钱包、分类、标签、来源和净/原始支出筛选；
- `DeepDiveEngine.build()`：生成高级分析快照；
- `DeepDiveSnapshot`：趋势、行为、风险、报销和数据质量；
- `RecurringPattern`、`OutlierTransaction`、`BudgetRiskItem`、`DataQualitySignal`。

## 4. 图表组件

- `InteractiveTrendChart`；
- `CumulativeCashFlowChart`；
- `DonutBreakdownChart`；
- `SpendingHeatmap`；
- `CashFlowBridgeChart`；
- `WalletFlowBars`。

## 5. Android MethodChannel

Channel：

```text
qinghe/storage
```

方法：

| Method | 参数 | 返回 |
|---|---|---|
| `readData` | 无 | JSON 字符串 |
| `writeData` | `data` | 成功标记 |
| `exportBackup` | `data` | URI 或 null |
| `importBackup` | 无 | JSON 字符串或 null |
| `importStatement` | 无 | `fileName/mimeType/rows` 表格载荷或 null |
| `exportDocument` | `data/fileName/mimeType` | 保存 URI 或 null |

## 6. 主要页面

- `HomePage`；
- `TransactionsPage`；
- `EntryEditor`；
- `WalletsPage`；
- `BudgetsPage`；
- `CalendarPage`；
- `GoalsPage`；
- `AnalyticsPage`；
- `DeepDiveAnalyticsPage`；
- `ReportComposerPage`；
- `ReportsPage`；
- `ReportDetailPage`；
- `SettingsPage`；
- `PreferencesPage`；
- `CategoryManagerPage`；
- `DataHealthPage`；
- `StatementImportPage`；
- `AboutPage`。

## 7. 修改前必读

- 改交易：读 `02_数据模型与账务不变量.md`；
- 改分析：读 `03_数据分析引擎与指标口径.md` 和 `14_高级分析工作台与指标实现.md`；
- 改图表：读 `04_数据可视化设计与交互规范.md`；
- 改报告：读 `15_报告中心生成对比与导出.md`；
- 改设置和维护：读 `16_设置数据健康与偏好系统.md`；
- 改构建：读 `05_Android构建环境与Valora版本对齐.md`；
- 改备份：读 `07_备份恢复与Schema迁移.md`；
- 改微信/支付宝流水：读 `18_微信支付宝流水导入与对账.md` 和 `20_微信支付宝流水导入实施计划与验收报告.md`。
