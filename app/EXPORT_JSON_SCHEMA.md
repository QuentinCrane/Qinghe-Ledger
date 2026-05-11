# 导出 JSON 数据结构说明（Backup Schema）

本文档定义“设置 → 数据管理 → 备份数据”导出的 JSON 文件结构，面向 AI/开发者解释每个字段代表的数据、字段之间的关系、以及导入后需要如何处理才能保证功能一致。

导出与导入实现位置：
- 导出： [Settings.tsx](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/pages/Settings.tsx)
- 导入： [Settings.tsx](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/pages/Settings.tsx)
- 预算净消耗口径： [getExpenseBudgetImpact](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/utils/budgetUtils.ts#L1-L11)

> 约定：本文使用 TypeScript 风格伪类型描述（例如 `string | null`、`T[]`）。时间字段通常是 ISO 字符串（如 `2025-12-30T12:34:56.000Z`）。

---

## 1. 顶层结构（Top-Level）

导出的 JSON 为一个对象（Object），包含两类字段：
- **可持久化业务数据**：expenses / wallets / budgets / budgetItems / goals / reports / categories / budgetTemplates / user / tags / theme
- **导出时生成的冗余视图与统计信息**：budgetsNested / archivedBudgets / activeBudgets / stats / meta

### 1.1 顶层字段一览

```ts
type ExportJson = {
  expenses?: Expense[]
  wallets?: Wallet[]
  budgets?: Budget[]
  budgetItems?: BudgetItem[]
  goals?: Goal[]
  reports?: Report[]
  budgetTemplates?: BudgetTemplate[]
  categories?: Category[]              // 仅自定义分类（isCustom === true）
  theme?: ThemeExport
  user?: LocalProfile | null
  tags?: string[]                      // 与 user.tags 可能重复；导入会合并

  budgetsNested?: Array<Budget & { items: BudgetItem[] }>
  archivedBudgets?: Budget[]
  activeBudgets?: Budget[]
  stats?: {
    budgetsCount: number
    archivedCount: number
    activeCount: number
  }
  meta?: {
    version: string
    exportDate: string                 // ISO string
    platform: 'mobile' | 'web'
  }
}
```

### 1.2 “真源数据”与“派生数据”

以下字段是**真源数据**（导入后应尽量按此恢复）：
- `expenses`, `wallets`, `budgets`, `budgetItems`, `goals`, `reports`, `budgetTemplates`, `categories`, `theme`, `user`, `tags`

以下字段是**派生/冗余数据**（用于可读性/兼容/调试；可重新计算）：
- `budgetsNested`, `archivedBudgets`, `activeBudgets`, `stats`, `meta`

导入实现对 `budgetsNested` 有更高优先级：如果存在且包含 items，会先用它扁平化得到 budgetItems；否则回退使用 `budgetItems`。

---

## 2. 业务数据定义（Core Entities）

### 2.1 Expense（账单流水：支出/收入）

来源： [stores/expenses.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/expenses.ts)

```ts
type Expense = {
  id: string
  wallet_id: string
  budget_id?: string | null            // 可选：直接关联某预算（不一定关联预算小项）
  budget_item_id: string | null        // 可选：关联预算小项
  amount: number
  description: string
  expense_date: string                 // ISO string（记录发生时间）
  created_at: string                   // ISO string（创建时间）
  type: 'expense' | 'income'
  category?: string                    // 分类 id（可为默认或自定义）

  // 待报销/报销字段（仅对支出有意义）
  is_pending_reimbursement?: boolean
  pending_reimbursement_amount?: number
  pending_reimbursement_status?: 'pending' | 'reimbursed'
  reimbursed_at?: string               // ISO string（入账时间）
  reimburse_wallet_id?: string         // 报销入账钱包（不填则可能回到原钱包）
}
```

**字段语义与关系：**
- `wallet_id`：本条流水影响的钱包（支出扣减、收入增加）。
- `budget_item_id`：如果设置，表示这笔支出计入某预算小项消耗；导入后会用它来重算预算消耗。
- `budget_id`：可选；用于“预算下的泛支出（不指定小项）”，预算统计会计入。
- `pending_reimbursement_*`：用于“待报销 → 报销入账”功能。报销入账时通常会：
  - 让钱包增加报销金额（入账到 `reimburse_wallet_id` 或某钱包）
  - 将 `pending_reimbursement_status` 标记为 `reimbursed`
  - 预算消耗口径上，已报销部分会从预算消耗里扣回（见 3.1）

---

### 2.2 Wallet（钱包）

来源： [stores/wallets.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/wallets.ts)

```ts
type Wallet = {
  id: string
  user_id: string
  name: string
  type: 'daily' | 'savings' | 'credit' | 'other'
  balance: number
  color?: string
  created_at: string
}
```

**字段语义：**
- `balance`：当前余额。导入后直接恢复；后续随着新增/编辑/删除流水变化。

---

### 2.3 Budget（预算计划）

来源： [stores/budgets.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/budgets.ts)

```ts
type Budget = {
  id: string
  user_id: string
  name: string
  total_amount: number
  period: string                       // 'monthly' | 'yearly' | 'custom' 等（页面逻辑支持多值）
  start_date?: string                  // period === 'custom' 时可能存在（ISO date string）
  end_date?: string
  status?: 'active' | 'archived'
  archived_at?: string
  created_at: string
}
```

**字段语义与处理：**
- `status`：归档/活跃。导出的 `archivedBudgets`、`activeBudgets` 是按它派生的。
- `period` 与日期范围：用于统计预算消耗时过滤流水日期（见 calculateBudgetSpent）。

---

### 2.4 BudgetItem（预算小项）

来源： [stores/budgets.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/budgets.ts)

```ts
type BudgetItem = {
  id: string
  budget_id: string
  name: string
  budget_amount: number
  spent_amount: number                 // 导入后会被重算（见 3.2）
  pending_reimbursement_amount?: number
  category?: string
  icon?: string
  color?: string
  created_at: string

  calculation_type?: 'manual' | 'formula' | 'calendar'
  formula_params?: { days: number; daily_cost: number }
  allocations?: Array<{ date: string; amount: number }>
}
```

**字段语义与处理：**
- `spent_amount`：历史上可能被当作缓存字段；导入后为了避免不一致，会依据 `expenses` 重算。
- `pending_reimbursement_amount`：用于“预算小项维度”的待报销统计/扣减（与流水上的 `pending_reimbursement_amount` 有联动关系）。

---

### 2.5 BudgetTemplate（预算模板）

来源： [stores/budgetTemplates.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/budgetTemplates.ts)

```ts
type BudgetTemplate = {
  id: string
  name: string
  items: Array<Omit<BudgetItem, 'id' | 'budget_id' | 'spent_amount' | 'created_at'>>
  totalAmount: number
}
```

**字段语义：**
- 模板 items 是“预算小项的配置快照”，不包含运行时字段（id/budget_id/spent_amount/created_at）。

---

### 2.6 Category（分类）

来源： [stores/categories.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/categories.ts)

```ts
type Category = {
  id: string
  name: string
  icon: string
  type: 'expense' | 'income'
  isCustom?: boolean
}
```

**导出策略：**
- 导出只包含自定义分类（`isCustom === true`），默认分类不会写入 JSON。

**导入策略：**
- 导入时会把“当前应用内的默认分类（非自定义）”与 JSON 内 `categories` 合并，形成最终分类表。

---

### 2.7 Goal（存钱目标）

来源： [stores/goals.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/goals.ts)

```ts
type Goal = {
  id: string
  user_id: string
  name: string
  target_amount: number
  current_amount: number
  deadline?: string
  icon: string
  color: string
  created_at: string
}
```

---

### 2.8 Report（分析报告/快照）

来源： [stores/reports.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/reports.ts)

```ts
type Report = {
  id: string
  title: string
  period: string
  type?: 'year' | 'month' | 'custom'
  dateRange?: { start: string; end: string }
  generatedAt: string
  stats: ReportStats
}

type ReportStats = {
  totalSpent: number
  totalIncome: number
  transactionCount: number
  topCategory: [string, number]
  peakDay: [string, number] | undefined
  persona: string
  healthScore?: number
  healthBreakdown?: Array<{ key: string; label: string; score: number; detail: string }>
  compare?: {
    prev: { totalSpent: number; totalIncome: number; transactionCount: number }
    delta: { totalSpent: number; totalIncome: number; transactionCount: number; net: number }
  }
  trendData?: Array<{ date: string; amount: number }>
  peakHourStr?: string
  categoryData?: Array<{ name: string; value: number; color: string }>
  categoryCountData?: Array<{ name: string; count: number; color?: string }>
  monthIntensity?: number[]
}
```

**字段语义：**
- Report 本质是“报告页面的计算结果快照”，用于快速回看/分享，不是账本真源数据。

---

### 2.9 User / Tags（本地用户档案）

来源： [stores/user.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/user.ts)

```ts
type LocalProfile = {
  username: string
  avatar?: string
  setupCompleted: boolean
  tags?: string[]
}
```

**导入策略：**
- 如果 `json.user` 存在，会用它更新 profile。
- 如果 `json.tags` 存在，会与当前 profile.tags 合并去重，再写回 profile.tags。

---

### 2.10 ThemeExport（主题与偏好设置）

来源： [stores/theme.ts](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/stores/theme.ts)

```ts
type ThemeExport = {
  themeMode: 'light' | 'dark' | 'system' | 'time'
  themeColor: string
  themeIntensity: 'bold' | 'subtle'
  layoutDensity: 'standard' | 'compact'
  soundEnabled: boolean
  privacyMode: boolean
  weekStart: 0 | 1
  currency: 'CNY' | 'USD' | 'EUR' | 'GBP' | 'JPY'
  darkStartTime: string                // 'HH:mm'
  darkEndTime: string                  // 'HH:mm'
  isDarkMode: boolean                  // 历史字段/兼容字段（导入会优先 themeMode）
}
```

**导入策略：**
- 优先使用 `themeMode` 恢复模式。
- 若没有 `themeMode`，再兼容旧字段 `isDarkMode`（通过 toggleDarkMode 让状态一致）。

---

## 3. 一致性口径（AI 必须知道的“怎么算”）

### 3.1 预算消耗口径：净消耗（已报销扣回）

预算相关统计不直接使用 `expense.amount`，而使用“对预算的净影响”：

```ts
netImpact = max(0, expense.amount - reimbursedPart)
reimbursedPart = (expense.pending_reimbursement_status === 'reimbursed')
  ? clamp(expense.pending_reimbursement_amount, 0..expense.amount)
  : 0
```

实现： [getExpenseBudgetImpact](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/utils/budgetUtils.ts#L1-L11)

意义：
- 支出 100，已报销 60，则预算消耗只计 40。
- 这是“资金支配情况/预算剩余/预算占用”等显示正确的关键。

---

### 3.2 导入后的预算缓存字段必须重算：BudgetItem.spent_amount

原因：
- `budgetItems[].spent_amount` 可能与 `expenses` 不一致（例如编辑/删除流水、报销入账等）。
- 导入时不能盲信 JSON 内的 spent_amount，否则会导致“资金支配情况额度不对”等问题。

导入处理（现状）：
- 将所有 budgetItems 的 `spent_amount` 先清零
- 遍历 `expenses` 中所有 `type === 'expense' && budget_item_id != null` 的流水
- 按 `budget_item_id` 累加 `getExpenseBudgetImpact(expense)`

代码位置： [Settings.tsx](file:///c:/Users/CyanCrane/Desktop/%E5%89%8D%E7%AB%AFdemo/%E7%94%9F%E6%B4%BB%E8%B4%B9%E9%A2%84%E7%AE%97%E6%94%AF%E9%85%8D/src/pages/Settings.tsx#L682-L701)

---

## 4. budgetsNested（预算-小项嵌套视图）

```ts
type BudgetsNested = Array<Budget & { items: BudgetItem[] }>
```

用途：
- 让备份文件更“可读”（每个预算下直接带 items）
- 导入时可用它恢复 budgetItems（优先级高于 budgetItems 字段）

注意：
- `budgetsNested` 与 `budgets`/`budgetItems` 是冗余关系，真源仍是 budgets + budgetItems + expenses。

---

## 5. 导入策略总结（How to Handle Import）

当 AI/程序读取此 JSON 并恢复为应用状态时，应遵循以下顺序（与现实现保持一致）：

1. 直接设置真源列表：
   - `expenses`, `wallets`, `budgets`, `goals`, `reports`
2. 恢复预算小项（budgetsNested 优先）：
   - 若 `budgetsNested` 存在且 items 非空：扁平化得到 budgetItems
   - 否则使用 `budgetItems`
3. 恢复模板：
   - `budgetTemplates` 优先；兼容老字段 `templates`
4. 恢复用户档案与标签：
   - `user` 用于更新 profile
   - `tags` 与现有 tags 合并去重
5. 恢复分类：
   - 仅导入自定义分类，与本地默认分类合并
6. 恢复主题与偏好设置：
   - 优先使用 `themeMode`；否则使用 `isDarkMode` 兼容
7. 重算预算缓存字段：
   - `budgetItems[].spent_amount` 使用 `getExpenseBudgetImpact` 从 expenses 重算
8. 刷新应用：
   - 当前实现会在导入成功后 reload（保证各页面组件以一致状态初始化）

---

## 6. meta / stats（导出元信息与统计）

```ts
type Meta = {
  version: string
  exportDate: string
  platform: 'mobile' | 'web'
}

type Stats = {
  budgetsCount: number
  archivedCount: number
  activeCount: number
}
```

用途：
- 版本/平台/导出时间记录，便于 AI 决策兼容策略与排查问题。

注意：
- `meta.version` 是“导出器版本”概念，不一定等于 package.json version。
- stats/archivedBudgets/activeBudgets 可完全由 budgets 派生，属于冗余信息。

---

## 7. 示例（最小可用备份示意）

```json
{
  "meta": {
    "version": "1.1.3",
    "exportDate": "2025-12-30T12:00:00.000Z",
    "platform": "web"
  },
  "expenses": [],
  "wallets": [],
  "budgets": [],
  "budgetItems": [],
  "goals": [],
  "reports": [],
  "budgetTemplates": [],
  "categories": [],
  "theme": {
    "themeMode": "system",
    "themeColor": "emerald",
    "themeIntensity": "bold",
    "layoutDensity": "standard",
    "soundEnabled": true,
    "privacyMode": false,
    "weekStart": 1,
    "currency": "CNY",
    "darkStartTime": "18:00",
    "darkEndTime": "06:00",
    "isDarkMode": false
  },
  "user": {
    "username": "CyanCrane",
    "setupCompleted": true,
    "tags": []
  },
  "tags": []
}
```

---

## 8. 常见坑（AI 处理备份时务必避免）

1. 不要直接相信 `budgetItems[].spent_amount`  
   - 必须从 `expenses` 用净消耗口径重算，否则导入后额度会错误。

2. 报销字段必须原样保留  
   - `pending_reimbursement_status/reimbursed_at/reimburse_wallet_id` 影响预算净消耗与报销入账展示。

3. 分类只导出自定义项  
   - 导入时必须与默认分类合并，否则历史流水的 `category` 可能找不到显示名/图标。

4. theme 可能存在旧格式  
   - 老备份可能只有 `theme: { themeColor, isDarkMode }`；需要兼容处理。

5. budgetsNested 是冗余视图  
   - 若同时存在 budgetsNested 与 budgetItems，以 budgetsNested 为准（当前实现如此）。

