import { useNavigate } from 'react-router-dom'
import { useAuthStore } from '../stores/auth'
import { useWalletStore } from '../stores/wallets'
import { useBudgetStore } from '../stores/budgets'
import { isSupabaseConfigured } from '../lib/supabase'

import { useExpenseStore } from '../stores/expenses'
import { useGoalStore } from '../stores/goals'

export default function Admin() {
  const navigate = useNavigate()
  const { setUser, logout, isAuthenticated } = useAuthStore()
  const { setWallets } = useWalletStore()
  const { setBudgets, setBudgetItems, setCurrentBudget } = useBudgetStore()
  const { setExpenses } = useExpenseStore()
  const { setGoals } = useGoalStore()

  const mockLogin = () => {
    const adminUser: any = { id: 'admin-local', email: 'admin@example.com' }
    setUser(adminUser)
    navigate('/')
  }

  const seedDemoData = () => {
    const wallets = [
      { id: 'w1', user_id: 'admin-local', name: '日常消费账户', type: 'daily', balance: 1200, created_at: new Date().toISOString() },
      { id: 'w2', user_id: 'admin-local', name: '储蓄账户', type: 'savings', balance: 5000, created_at: new Date().toISOString() },
      { id: 'w3', user_id: 'admin-local', name: '信用账户', type: 'credit', balance: -300, created_at: new Date().toISOString() },
    ]
    setWallets(wallets as any)

    const budget = { id: 'b1', user_id: 'admin-local', name: '月度生活费', total_amount: 3000, period: 'monthly', created_at: new Date().toISOString() }
    setBudgets([budget] as any)
    setCurrentBudget(budget as any)

    const items = [
      { id: 'bi1', budget_id: 'b1', name: '餐饮', budget_amount: 1200, spent_amount: 450, created_at: new Date().toISOString() },
      { id: 'bi2', budget_id: 'b1', name: '交通', budget_amount: 400, spent_amount: 180, created_at: new Date().toISOString() },
      { id: 'bi3', budget_id: 'b1', name: '娱乐', budget_amount: 600, spent_amount: 320, created_at: new Date().toISOString() },
    ]
    setBudgetItems(items as any)

    // 生成过去7天的模拟支出数据
    const today = new Date()
    const expenses = []
    for (let i = 0; i < 7; i++) {
      const date = new Date(today)
      date.setDate(date.getDate() - i)
      const dateStr = date.toISOString()
      
      expenses.push({
        id: `e${i}_1`,
        wallet_id: 'w1',
        budget_item_id: 'bi1',
        amount: Math.floor(Math.random() * 50) + 30,
        description: '午餐',
        expense_date: dateStr,
        created_at: dateStr
      })
      
      if (i % 2 === 0) {
        expenses.push({
          id: `e${i}_2`,
          wallet_id: 'w1',
          budget_item_id: 'bi2',
          amount: Math.floor(Math.random() * 20) + 10,
          description: '地铁',
          expense_date: dateStr,
          created_at: dateStr
        })
      }
    }
    setExpenses(expenses as any)
  }

  const clearDemoData = () => {
    setWallets([])
    setBudgets([] as any)
    setBudgetItems([])
    setExpenses([])
    setGoals([])
    setCurrentBudget(null)
  }

  return (
    <div className="min-h-screen flex items-center justify-center bg-gray-50 py-12 px-4 sm:px-6 lg:px-8">
      <div className="max-w-2xl w-full space-y-6">
        <h1 className="text-2xl font-bold text-gray-900">管理员入口</h1>
        <div className="rounded-lg border border-gray-200 bg-white p-6 space-y-4">
          <div className="text-sm">后端状态：{isSupabaseConfigured ? '已配置' : '未配置（演示模式）'}</div>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
            <button onClick={mockLogin} className="px-4 py-2 rounded-md text-white bg-primary-600 hover:bg-primary-700 transition-colors">模拟登录并进入主页</button>
            <button onClick={() => navigate('/')} className="px-4 py-2 rounded-md text-primary-700 bg-primary-100 hover:bg-primary-200 transition-colors">直接进入主页</button>
            <button onClick={seedDemoData} className="px-4 py-2 rounded-md text-white bg-blue-600 hover:bg-blue-700 transition-colors">加载演示数据</button>
            <button onClick={clearDemoData} className="px-4 py-2 rounded-md text-blue-700 bg-blue-100 hover:bg-blue-200 transition-colors">清空演示数据</button>
            <button onClick={() => { logout() }} className="px-4 py-2 rounded-md text-white bg-gray-600 hover:bg-gray-700 transition-colors">退出模拟登录</button>
          </div>
          <div className="text-xs text-gray-500">当前登录状态：{isAuthenticated ? '已登录' : '未登录'}</div>
        </div>
      </div>
    </div>
  )
}

