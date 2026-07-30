# 功能覆盖矩阵

> 本矩阵以原仓库 `QuentinCrane/Qinghe-Ledger/app/src` 的页面、Store、工具函数和导出 Schema 为对照基准。这里的“已还原”表示产品能力与账务语义等价，不表示 React 组件逐行翻译。

## 1. 本地核心功能

| 原仓库能力 | Flutter 实现 | 状态 | 说明 |
|---|---|---:|---|
| Home 首页 | `features/home/home_page.dart` | 已还原并增强 | 总资产、本月收入/支出、预算、最近流水、快捷入口、纯色资产主卡 |
| AddExpense | `features/transactions/entry_editor.dart` | 已还原 | 收入/支出、钱包、分类、日期、描述、预算、预算小项、待报销 |
| Transactions | `features/transactions/transactions_page.dart` | 已还原 | 搜索、筛选、编辑、删除及余额反向回滚 |
| Wallets | `features/wallets/wallets_page.dart` | 已还原 | 新增、编辑、删除保护、余额联动 |
| Budgets | `features/budgets/budgets_page.dart` | 已还原并增强 | 自定义周期、预算小项新增/编辑/删除、净占用、归档/恢复 |
| BudgetDetail | `budgets_page.dart` 内预算卡及小项 | 重新组织 | 原独立详情能力合并进移动端预算卡和操作菜单 |
| BudgetSettlement | `budget_settlement_page.dart` | 已还原并增强 | 冻结总额、原始支出、报销、净消耗、分类构成、笔数、备注 |
| Budget templates Store | `budget_templates_page.dart` + Store | 已还原 | 保存模板、编辑、删除、从模板建立独立预算 |
| Reimbursement | `LedgerStore.reimburse` + 交易编辑 | 已还原 | 待报销、部分/全部报销、目标钱包入账、预算净占用 |
| CalendarView | `features/calendar/calendar_page.dart` | 已还原 | 月历、日汇总、每日流水 |
| Goals | `features/goals/goals_page.dart` | 已还原 | 创建、编辑、进度、删除 |
| Analytics | `features/analytics/*` | 已还原并大幅增强 | 基础周期分析 + 自定义日期/钱包/分类/标签/来源筛选、来源构成、星期/时段、周期性消费、异常大额、报销账龄、预算风险、数据质量 |
| FinancialReport | `features/reports/report_composer_page.dart` + `report_detail_page.dart` | 已还原并增强 | 月/季度/年/自定义报告、生成前预览、章节、备注、完整详情和 Markdown 导出 |
| ReportsCenter | `features/reports/reports_page.dart` | 已还原并增强 | 搜索、类型筛选、排序、浏览、删除和任意两份快照对比 |
| Categories Store | `category_manager_page.dart` + Store | 已还原并增强 | 原版稳定 ID、自定义分类新增/编辑/图标、引用计数、删除保护、标签汇总 |
| Theme Store | Settings + `app_theme.dart` | 已还原 | 4种模式、12主题色、强度、密度、声音、隐私、周起始、货币、时间段 |
| User Store | Settings + Store | 本地化还原 | 用户名、头像引用、setup 状态、标签；不再依赖登录账号 |
| Preferences | `preferences_page.dart` + Store | 新增增强 | 默认钱包/分类/类型、分析范围和口径、金额显示、删除确认、健康分开关 |
| Data health | `data_health_page.dart` + Store | 新增增强 | 引用审计、重复流水、非法金额、未来日期、报告区间、修复和诊断摘要 |
| Sound util | `SystemSound` | 等价替代 | 新增流水时系统提示音，可关闭 |
| WidgetUpdater | Android `QingheSummaryWidget` | 已还原为原生小组件 | 总资产、本月支出/收入，账本写入后主动刷新 |
| JSON export/import | Store + MethodChannel | 已还原并增强 | Schema v1–v6、旧字段、原子持久化、SAF 导入导出；报告另支持 Markdown 文档导出 |
| 微信/支付宝官方流水导入 | `features/import/*` + Android MethodChannel | 新增核心能力 | 微信 XLSX、支付宝 GB18030/UTF-8 CSV、动态表头、退款/中性/失败处理、标签分类、去重、批次撤销并接入全部统计 |

## 2. 主动移除，不属于遗漏

| 原功能 | 处理 | 原因 |
|---|---|---|
| Supabase 登录、注册、云同步 | 移除 | 用户明确要求不使用 Supabase |
| Login / Register 页面 | 移除 | 完全本地应用不需要账户入口 |
| Admin 页面和远程管理 | 移除 | 依赖云端身份与管理后台，且不属于本地账本核心 |
| Web/PWA/Capacitor 壳 | 移除 | 当前目标是 Android 原生 Flutter APK |
| 浏览器 localStorage 双模式 | 移除 | 统一为 Android 私有文件与系统文件选择器 |

## 3. 有意重新设计的差异

- 原仓库多个页面分别修改钱包、预算和报销；Flutter 版统一由 `LedgerStore` 执行闭环和反向回滚。
- 原仓库金额多处以元和 JavaScript `number` 表示；Flutter 版内部统一使用整数分。
- 原独立预算详情页合并到适合手机单手操作的预算卡；功能没有删除。
- 原报告统计被扩展为原始支出、报销扣回、净支出、现金流、储蓄率和分类快照。
- 同一支出的多次报销暂时固定首个入账钱包，以保证删除/编辑可确定回滚；若要支持多目标钱包，需要独立报销明细表。

## 4. 后续增强项，不影响当前核心等价

1. Drift/SQLite 数据库与索引（当前使用原子 JSON，减少额外依赖和环境配置）；
2. 独立 `ReimbursementRecord`，支持多次报销到不同钱包；
3. 生物识别应用锁和加密备份；
4. OCR、票据附件、语音记账；
5. 真机 Macrobenchmark 与 60/90/120 Hz 性能基线；
6. iOS 适配。


<!-- 审计关键词：预算模板、预算结算 -->

## 图标与自定义分类

- 全部运行时界面图标通过 `QingheIcons` 使用内置 Phosphor 字体子集。
- 自定义分类支持搜索并选择 170 个财务与生活相关图标。
- Material Icons 与 `phosphoricons_flutter` 均不再作为运行时图标来源。

## 1.8.0 交互修复

- 日期选择卡片：已修复窄屏文字溢出。
- 圆角选择器：导入、钱包和预算小项已接入。
- 钱包与预算小项图标：已支持自定义。
- 分析日历：已支持真实日期选择。
- 消费节奏：已建立独立细节图表。
- 高级分析：已修复累计现金流和分类结构，并增加图表种类。
- 手动刷新：已加入账本与数据二级设置。
- 底部导航：已恢复浮动纯色样式。

## 1.9.0 预算、报告和公式

- 预算安全删除：解除流水关联，不删除流水、不改钱包；结算档案可选删除。
- 报告封存仪式：封面、结果、关键词、完成印章、复制与保存纪念卡。
- 统一计算模块：净支出、实际现金流、储蓄率、预测、波动和健康分不再在页面重复定义。
- 完整公式审计：`../audits/CALCULATION_AUDIT_REPORT.md`。


## 支付宝收益方向与历史修复

- 明确收入：始终导入为收入；
- 退款成功：导入为退款收入，并从净支出中扣回；
- 余额宝收益、利息、分红：即使官方标记“不计收支”，仍导入为投资收入；
- 自动转入、账户互转、更换货基：保持不计收支；
- 旧版本误导入：数据健康页提供保守的原地修复，钱包余额不变。
