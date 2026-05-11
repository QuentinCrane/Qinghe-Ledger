# Project Context & Architecture Documentation（持续更新）

## 1. 项目概览
- **项目名**：生活费预算支配（Budget App / 青荷记账）
- **形态**：Web（PWA）+ Android（Capacitor 容器）
- **核心目标**：记账（收支）、钱包余额、预算占用、统计分析、年度/月度/自定义报告、结算归档等
- **模式**：Local-first（Zustand + localStorage 持久化），可选 Supabase 云端（混合模式）

## 2. 技术栈
- **前端**：React 18 + TypeScript + Vite
- **样式/动画**：Tailwind CSS + Framer Motion
- **状态管理**：Zustand（persist 到 localStorage）
- **可选后端**：Supabase（Auth/DB）
- **移动端**：Capacitor（Android）
- **图表**：Recharts
- **日期**：date-fns
- **图标**：lucide-react

## 3. 目录结构（核心）
```
/src
  /components     # 通用 UI 组件（弹窗/动效/控件/WidgetUpdater 等）
  /lib            # Supabase 配置与开关
  /pages          # 路由页面（Budgets/Transactions/Analytics/ReportsCenter/FinancialReport 等）
  /stores         # Zustand stores（全局单一数据源）
  /utils          # 预算计算、格式化等工具（budgetUtils.ts 是关键）
/android          # Capacitor Android 工程
/dist             # Web 构建产物（Capacitor 会同步到 android/assets）
```

## 4. 核心数据模型（Zustand）
所有 store 在 `src/stores/`，默认持久化到 localStorage（key 见各 store persist name）。

### 4.1 Wallet（钱包）
- 文件：`src/stores/wallets.ts`
- 用途：余额与“支付方式画像”的基础数据

### 4.2 Expense（收支记录）
- 文件：`src/stores/expenses.ts`
- 关键字段（与预算/报销相关）：
  - `type: 'expense' | 'income'`
  - `wallet_id`
  - `budget_id?: string | null`
  - `budget_item_id: string | null`
  - 报销链路：
    - `is_pending_reimbursement?: boolean`
    - `pending_reimbursement_amount?: number`
    - `pending_reimbursement_status?: 'pending' | 'reimbursed'`
    - `reimbursed_at?: string`
    - `reimburse_wallet_id?: string`（报销入账钱包）

### 4.3 Budget / BudgetItem（预算）
- 文件：`src/stores/budgets.ts`
- `BudgetItem` 关键字段：
  - `budget_amount`：预算额
  - `spent_amount`：历史兼容字段（部分流程仍会更新它）
  - `pending_reimbursement_amount?: number`：预算小项层面的“待报销汇总”（目前主要用于本地态展示/聚合）

### 4.4 Report（报告快照）
- 文件：`src/stores/reports.ts`
- `FinancialReport` 支持“实时计算”和“读取历史快照”两种入口（`reportId` vs `dateRange`）

## 5. 关键业务逻辑

### 5.1 预算占用统一口径：净支出（Net）
预算占用不再以 `amount` 直接累加，而是以净支出计算：
- **净支出 = amount - 已报销金额（clamp 0..amount）**
- 工具函数：`src/utils/budgetUtils.ts` 的 `getExpenseBudgetImpact(expense)`
- 预算统计入口：
  - `calculateItemSpent`：按预算周期过滤后求和净支出
  - `calculateBudgetSpent`：预算内所有 item + budget 直连但未选 item 的支出（general）

### 5.2 报销工作流（UI + 数据联动）
1) 在快速记账/新增支出中可标记“待报销”
- 入口：`src/pages/AddExpense.tsx`
- 记录级别：写入 expense 的 pending 字段（pending 状态）
- 小项级别：本地态下会累加 `budgetItem.pending_reimbursement_amount`

2) 在预算页对“待报销”支出执行“报销入账”
- 入口：`src/pages/Budgets.tsx`
- 行为：
  - 报销金额入账到选定钱包
  - expense 标记为 `reimbursed`，记录 `reimbursed_at` 与 `reimburse_wallet_id`
  - 本地态下会把关联 `budgetItem.pending_reimbursement_amount` 扣回去（避免一直累加）
  - Supabase 模式下会同时更新远端 wallets/expenses

3) 在交易页编辑/删除支出时的同步（重要）
- 入口：`src/pages/Transactions.tsx`
- 删除：
  - 回滚原始交易对钱包的影响
  - 若该支出已报销，还会回滚“报销入账”对报销钱包的影响（按 `reimburse_wallet_id`）
  - 若是待报销支出且关联预算小项，会同步扣减 `budgetItem.pending_reimbursement_amount`（本地态）
- 编辑：
  - 金额变化会同步调整 `budget_items.spent_amount`（历史兼容口径）
  - 若该记录仍处于待报销 pending 状态，会同步调整本地 `pending_reimbursement_amount`

## 6. 主要页面职责（快速定位）
- `src/pages/Transactions.tsx`：交易列表 + 编辑/删除（与钱包/预算同步最集中）
- `src/pages/Budgets.tsx`：预算总览 + 待报销列表 + 报销入账
- `src/pages/Analytics.tsx`：分析中心（图表、可支配资产逻辑、预算表现）
- `src/pages/ReportsCenter.tsx`：报告中心（生成、保存、历史）
- `src/pages/FinancialReport.tsx`：报告叙事页（含报销统计口径已对齐）
- `src/components/WidgetUpdater.tsx`：小组件数据同步（预算统计口径已对齐）

## 7. 构建与发布

### 7.1 Web 构建
- `npm run dev`
- `npm run build` → 产物在 `dist/`

### 7.2 Android（Capacitor）构建 APK（Windows）
构建步骤（当前已验证可用）：
1. `npm run build`
2. `npx cap sync android`（把 `dist/` 同步到 `android/app/src/main/assets/public`）
3. `cd android` → `.\gradlew.bat assembleRelease`

产物输出：
- `android/app/build/outputs/apk/release/app-release.apk`

### 7.3 Android 签名（本仓库现状）
签名配置位置：
- `android/app/build.gradle` → `android.signingConfigs.release`

当前签名要点（不在文档中重复敏感明文）：
- **keystore 文件**：`android/app/budget-release.keystore`
- **alias**：`budget_key`
- **签名口令**：目前以明文形式存在于 `android/app/build.gradle`（安全风险，建议尽快迁移到本机环境变量/CI Secret，并更换 keystore）

说明：
- 仓库中还存在 `android/app/release-key.keystore`（历史/备用用途不明，需人工确认是否应移除或替换）

## 8. 最近一次改动（2025-12-26）
- 统一预算占用口径为“净支出”（`getExpenseBudgetImpact`），报告/小组件/预算统计对齐
- 修复交易删除/编辑时的报销联动：删除已报销支出会回滚报销入账的钱包余额；待报销汇总本地态同步扣减
- 预算页“报销入账”在 Supabase 模式下补齐远端更新（wallets/expenses），并同步本地 pending 汇总
- 已完成 Release APK 构建并验证输出路径：`android/app/build/outputs/apk/release/app-release.apk`

## 9. 给下一个 AI 的无缝接入指南
- 优先阅读：`src/stores/*`（数据结构是所有逻辑的起点）
- 预算统计/占用：优先用 `src/utils/budgetUtils.ts`，避免直接依赖 `spent_amount`
- 报销相关改动请优先检查三处联动是否一致：
  - `Budgets.tsx`（报销入账）
  - `Transactions.tsx`（编辑/删除同步）
  - `FinancialReport.tsx` / `WidgetUpdater.tsx`（展示与统计口径）
- Supabase 模式下：尽量让“本地 store 更新”和“远端更新”成对出现，避免 UI 先变但远端未落库导致下次刷新不一致
