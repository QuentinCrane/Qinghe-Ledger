## 1. 架构设计

```mermaid
graph TD
  A[用户浏览器] --> B[React前端应用]
  B --> C[Supabase SDK]
  C --> D[Supabase服务]
  
  subgraph "前端层"
    B
  end
  
  subgraph "服务层（Supabase提供）"
    D
  end
```

## 2. 技术描述
- 前端：React@18 + TailwindCSS@3 + Vite
- 初始化工具：vite-init
- 后端：Supabase（提供认证、数据库、存储服务）
- 图表库：Chart.js 或 Recharts（用于饼图和环图展示）

## 3. 路由定义
| 路由 | 用途 |
|-------|---------|
| / | 首页，显示钱包概览和快速记账入口 |
| /wallets | 钱包管理页，管理所有钱包账户 |
| /budgets | 预算计划页，创建和管理预算计划 |
| /budgets/:id | 预算详情页，显示特定预算的小项和进度 |
| /analytics | 数据可视化页，展示图表分析 |
| /add-expense | 记账页面，快速记录支出 |

## 4. 数据模型

### 4.1 数据模型定义
```mermaid
erDiagram
  USERS ||--o{ WALLETS : owns
  USERS ||--o{ BUDGETS : creates
  WALLETS ||--o{ EXPENSES : contains
  BUDGETS ||--o{ BUDGET_ITEMS : contains
  BUDGET_ITEMS ||--o{ EXPENSES : categorized

  USERS {
    uuid id PK
    string email
    string name
    timestamp created_at
  }
  
  WALLETS {
    uuid id PK
    uuid user_id FK
    string name
    string type
    decimal balance
    timestamp created_at
  }
  
  BUDGETS {
    uuid id PK
    uuid user_id FK
    string name
    decimal total_amount
    string period
    timestamp created_at
  }
  
  BUDGET_ITEMS {
    uuid id PK
    uuid budget_id FK
    string name
    decimal budget_amount
    decimal spent_amount
    timestamp created_at
  }
  
  EXPENSES {
    uuid id PK
    uuid wallet_id FK
    uuid budget_item_id FK
    decimal amount
    string description
    timestamp expense_date
  }
```

### 4.2 数据定义语言
用户表（users）
```sql
-- 创建用户表
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建钱包表
CREATE TABLE wallets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(20) CHECK (type IN ('daily', 'savings', 'credit', 'other')),
    balance DECIMAL(10,2) DEFAULT 0.00,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建预算表
CREATE TABLE budgets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL,
    period VARCHAR(20) DEFAULT 'monthly',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建预算小项表
CREATE TABLE budget_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    budget_id UUID REFERENCES budgets(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    budget_amount DECIMAL(10,2) NOT NULL,
    spent_amount DECIMAL(10,2) DEFAULT 0.00,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建支出记录表
CREATE TABLE expenses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    wallet_id UUID REFERENCES wallets(id) ON DELETE CASCADE,
    budget_item_id UUID REFERENCES budget_items(id) ON DELETE SET NULL,
    amount DECIMAL(10,2) NOT NULL,
    description TEXT,
    expense_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建索引
CREATE INDEX idx_wallets_user_id ON wallets(user_id);
CREATE INDEX idx_budgets_user_id ON budgets(user_id);
CREATE INDEX idx_budget_items_budget_id ON budget_items(budget_id);
CREATE INDEX idx_expenses_wallet_id ON expenses(wallet_id);
CREATE INDEX idx_expenses_budget_item_id ON expenses(budget_item_id);

-- 设置权限
GRANT SELECT ON wallets TO anon;
GRANT ALL PRIVILEGES ON wallets TO authenticated;
GRANT SELECT ON budgets TO anon;
GRANT ALL PRIVILEGES ON budgets TO authenticated;
GRANT SELECT ON budget_items TO anon;
GRANT ALL PRIVILEGES ON budget_items TO authenticated;
GRANT SELECT ON expenses TO anon;
GRANT ALL PRIVILEGES ON expenses TO authenticated;
```

## 5. 前端状态管理
使用React Context API管理全局状态：
- 用户认证状态
- 钱包列表和当前余额
- 预算计划和进度
- 支出记录缓存

## 6. 响应式布局方案
- 使用TailwindCSS的响应式类名
- 桌面端：1200px以上，采用侧边栏+主内容区布局
- 平板：768px-1199px，采用顶部导航+卡片网格布局
- 手机：375px-767px，采用底部导航+单列布局
- 图表组件使用响应式容器，确保在不同屏幕尺寸下正常显示