# 旧版 Qinghe 功能交叉引用与兼容策略

## 1. 交叉引用目的

本工程是全量重写，不复制旧 React 组件，但需要保留产品功能和账务语义。旧版仓库是功能清单与数据语义的依据：

- 页面目录：<https://github.com/QuentinCrane/Qinghe-Ledger/tree/legacy-vue/app/src/pages>
- Store 目录：<https://github.com/QuentinCrane/Qinghe-Ledger/tree/legacy-vue/app/src/stores>
- Utils：<https://github.com/QuentinCrane/Qinghe-Ledger/tree/legacy-vue/app/src/utils>
- 导出 Schema：<https://github.com/QuentinCrane/Qinghe-Ledger/blob/legacy-vue/app/EXPORT_JSON_SCHEMA.md>
- 项目背景：<https://github.com/QuentinCrane/Qinghe-Ledger/blob/legacy-vue/app/PROJECT_CONTEXT.md>

## 2. 页面映射

| 旧版页面 | Flutter 重写位置 | 策略 |
|---|---|---|
| `Home.tsx` | `features/home/home_page.dart` | 重做信息层级，不复制 Web 布局 |
| `AddExpense.tsx` | `features/transactions/entry_editor.dart` | 表单与业务写入分离 |
| `Transactions.tsx` | `features/transactions/transactions_page.dart` | 搜索、筛选、编辑、删除、报销 |
| `Wallets.tsx` | `features/wallets/wallets_page.dart` | 保留多钱包与删除保护 |
| `Budgets.tsx` | `features/budgets/budgets_page.dart` | 预算与小项统一管理 |
| `BudgetDetail.tsx` | 预算页内详情卡 | 当前合并，减少一级页面 |
| `BudgetSettlement.tsx` | 预算归档/报告 | 保留核心结算含义，后续可拆专页 |
| `CalendarView.tsx` | `features/calendar/calendar_page.dart` | 原生月历式查看 |
| `Goals.tsx` | `features/goals/goals_page.dart` | 保留目标进度 |
| `Analytics.tsx` | `features/analytics/*` | 重点重写，增加分析引擎和自绘图表 |
| `FinancialReport.tsx` | `features/reports/reports_page.dart` | 快照回看 |
| `ReportsCenter.tsx` | `features/reports/reports_page.dart` | 合并报告中心 |
| `Settings.tsx` | `features/settings/settings_page.dart` | 主题、分类、备份恢复 |
| `Login/Register/Admin` | 移除 | 用户明确不使用 Supabase/账号 |

## 3. Store 映射

| 旧 Store | 新实现 |
|---|---|
| `expenses.ts` | `LedgerStore.entries` + 交易公开方法 |
| `wallets.ts` | `LedgerStore.wallets` + 钱包方法 |
| `budgets.ts` | `budgets` / `budgetItems` + 动态重算 |
| `categories.ts` | 默认分类 + 自定义分类 |
| `goals.ts` | `goals` |
| `reports.ts` | `reports` |
| `theme.ts` | `darkMode` / `reducedMotion` |
| `auth.ts` / `user.ts` | 移除 |
| `budgetTemplates.ts` | 当前未一比一实现，列入增强路线图 |

## 4. 旧版主要架构问题与重写处理

### 4.1 页面承担账务联动

旧版在添加、编辑和删除页面中同时处理钱包、预算与报销，容易产生重复规则。重写版将其集中到 `LedgerStore`。

### 4.2 `spent_amount` 缓存不一致

旧版 Schema 已说明导入后需要重算预算消耗。重写版默认始终从流水计算，不把 `spent_amount` 当真源。

### 4.3 本地/云端双分支

旧版存在本地 Store 与 Supabase 分支。重写版移除云端，所有 UI 只面对一个本地状态源。

### 4.4 Web 视觉对移动端的限制

旧版基于 React/Vite/Tailwind/Framer Motion/Capacitor。重写版使用 Flutter Canvas、手势和自定义绘制，避免 WebView 的渲染与交互限制。

## 5. 导入兼容

兼容旧顶层字段：

```text
expenses
wallets
budgets
budgetItems
budgetsNested
goals
reports
categories
theme
```

兼容规则：

- 若 `budgetsNested` 含 items，可扁平化预算小项；
- 旧版无 `schemaVersion` 时金额按元读取；
- 新版 Schema v2–v6 金额按分读取；
- 默认分类与自定义分类合并；
- 不存在的引用自动修复；
- 派生统计和缓存字段忽略并重算。

## 6. 有意不保留的内容

- Supabase 登录、注册、管理员、云端表；
- Web 路由和 PWA；
- Capacitor 配置；
- 旧 UI 的逐像素复刻；
- `.env` 中的服务配置；
- 仅为旧技术栈存在的插件和适配代码。

## 7. 尚未完全等价的功能

- 预算模板；
- 完整预算结算工作流；
- 用户资料与标签的全部旧字段；
- 多钱包多次报销历史；
- 旧版所有实验性入口；
- 云同步。

这些差异在 `project/FEATURE_MATRIX.md` 和路线图中明确列出，不应被描述成已完成。

## 9. 2026-07 最终还原补充

早期草稿中把预算模板和结算列为待办，最终代码已经实现：

- `features/budgets/budget_templates_page.dart`：模板创建、编辑、删除、复用；
- `features/budgets/budget_settlement_page.dart`：结算列表与详情；
- `LedgerStore.saveBudgetAsTemplate/createBudgetFromTemplate/settleBudget`：业务实现；
- `BudgetTemplate/BudgetSettlement`：Schema v3 起引入并由 v6 延续的实体；
- `QingheSummaryWidget.java`：替代旧 `WidgetUpdater` 的 Android 原生概览小组件；
- Settings 与 Store 已补全本地用户、标签和原 `theme.ts` 的完整偏好字段。

最终逐项结果以 `11_原仓库功能逐项还原审计.md` 和 `project/FEATURE_MATRIX.md` 为准。
