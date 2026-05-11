import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { supabase, isSupabaseConfigured } from '../lib/supabase'
import { useWalletStore } from '../stores/wallets'
import { useBudgetStore } from '../stores/budgets'
import { useExpenseStore } from '../stores/expenses'
import { useThemeStore } from '../stores/theme'
import { calculateBudgetSpent } from '../utils/budgetUtils'
import { Wallet, TrendingUp, PlusCircle, PiggyBank, CreditCard, DollarSign, ArrowRight, List, Target, Calendar } from 'lucide-react'
import PageTransition from '../components/PageTransition'
import CountUp from '../components/CountUp'
import CircularProgress from '../components/CircularProgress'
import { motion } from 'framer-motion'
import { isSameMonth, isSameDay, parseISO } from 'date-fns'

const walletIcons = {
  daily: DollarSign,
  savings: PiggyBank,
  credit: CreditCard,
  other: Wallet
}

export default function Home() {
  const { wallets, setWallets } = useWalletStore()
  const { budgets, setBudgets, budgetItems } = useBudgetStore()
  const { expenses, setExpenses } = useExpenseStore()
  const { isDarkMode } = useThemeStore()
  const [loading, setLoading] = useState(true)
  const [expiredBudget, setExpiredBudget] = useState<any>(null)
  
  // Calculate spent based on active budgets to match Budgets page
  const monthlySpent = budgets.reduce((sum, budget) => {
    if (budget.status === 'archived') return sum
    return sum + calculateBudgetSpent(budget, budgetItems, expenses)
  }, 0)

  // Check for expired budgets
  useEffect(() => {
    const checkExpiredBudgets = () => {
      const activeBudgets = budgets.filter(b => b.status !== 'archived')
      const today = new Date()
      
      const expired = activeBudgets.find(b => {
        if (b.period === 'monthly') {
          // For monthly budgets, strictly speaking, they don't "expire" date-wise unless we track "month of creation"
          // But usually monthly budgets are recurring. 
          // If the user meant "One-off Monthly Plan", we should check creation date.
          // Assuming "Monthly" means "This Month's Budget", we check if the budget's month has passed.
          // However, standard "Monthly" budgets often reset.
          // Let's assume budgets with specific start/end dates are 'custom'.
          // If 'monthly' is just a type, we might need to look at 'created_at' or if it has an explicit date range.
          // Since the user asked "What happens when the scheduled time arrives?", let's assume they use Custom or Monthly with implicit dates.
          // Let's check 'custom' period budgets with end_date.
          return false
        }
        if (b.period === 'custom' && b.end_date) {
          return new Date(b.end_date) < today
        }
        return false
      })
      
      if (expired) {
        setExpiredBudget(expired)
      }
    }
    
    checkExpiredBudgets()
  }, [budgets])

  // Calculate monthly income
  const monthlyIncome = expenses
    .filter(e => e.type === 'income' && isSameMonth(parseISO(e.expense_date), new Date()))
    .reduce((sum, e) => sum + e.amount, 0)

  // Calculate daily stats
  const dailyIncome = expenses
    .filter(e => e.type === 'income' && isSameDay(parseISO(e.expense_date), new Date()))
    .reduce((sum, e) => sum + e.amount, 0)

  const dailySpent = expenses
    .filter(e => e.type === 'expense' && isSameDay(parseISO(e.expense_date), new Date()))
    .reduce((sum, e) => sum + e.amount, 0)

  useEffect(() => {
    loadData()
  }, [])

  const loadData = async () => {
    if (!isSupabaseConfigured) {
      setLoading(false)
      return
    }
    try {
      const { data: { user } } = await supabase.auth.getUser()
      if (!user) return

      // Load Wallets
      const { data: walletsData } = await supabase
        .from('wallets')
        .select('*')
        .eq('user_id', user.id)

      if (walletsData) setWallets(walletsData)

      // Load Budgets
      const { data: budgetsData } = await supabase
        .from('budgets')
        .select('*')
        .eq('user_id', user.id)

      if (budgetsData) setBudgets(budgetsData)

      // Load Recent Expenses (and all expenses for calculation if needed)
      // Ideally we load all expenses into store for accurate calculations
      const { data: expensesData } = await supabase
        .from('expenses')
        .select('*')
        .order('expense_date', { ascending: false })

      if (expensesData) setExpenses(expensesData)

    } catch (error) {
      console.error('加载数据失败:', error)
    } finally {
      setLoading(false)
    }
  }

  const totalBalance = wallets.reduce((sum, wallet) => sum + wallet.balance, 0)
  
  // Separate savings wallets
  const savingsBalance = wallets
    .filter(w => w.type === 'savings')
    .reduce((sum, w) => sum + w.balance, 0)
  
  const activeBudgetIds = budgets.filter(b => b.status !== 'archived').map(b => b.id)
  const totalBudget = budgetItems
    .filter(item => activeBudgetIds.includes(item.budget_id))
    .reduce((sum, item) => sum + item.budget_amount, 0)

  // Available Balance = Total Balance - Savings - (Remaining Budget needed to be spent)
  // Remaining Budget = Total Budget - Monthly Spent (if positive)
  const remainingBudgetToSpend = Math.max(0, totalBudget - monthlySpent)
  const availableBalance = totalBalance - savingsBalance - remainingBudgetToSpend
  
  const budgetHealth = totalBudget > 0 ? (monthlySpent / totalBudget) * 100 : 0

  if (loading) {
    return (
      <div className="flex items-center justify-center h-64">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-green-600"></div>
      </div>
    )
  }

  return (
    <PageTransition className="space-y-8 pb-24">
      {/* Expired Budget Notification */}
      {expiredBudget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/50 backdrop-blur-sm">
          <motion.div 
            initial={{ scale: 0.9, opacity: 0 }}
            animate={{ scale: 1, opacity: 1 }}
            className="bg-white dark:bg-gray-800 rounded-2xl p-6 shadow-2xl max-w-sm w-full border border-indigo-100 dark:border-indigo-900"
          >
            <div className="w-12 h-12 bg-indigo-100 dark:bg-indigo-900 rounded-full flex items-center justify-center mb-4 mx-auto">
              <Calendar className="w-6 h-6 text-indigo-600 dark:text-indigo-400" />
            </div>
            <h3 className="text-xl font-bold text-center text-gray-900 dark:text-white mb-2">
              预算计划已到期
            </h3>
            <p className="text-gray-500 dark:text-gray-400 text-center mb-6 text-sm">
              您的预算计划 "{expiredBudget.name}" 已经到达结束时间。现在进行结算，释放剩余资金？
            </p>
            <div className="space-y-3">
              <Link
                to={`/budget-settlement/${expiredBudget.id}`}
                className="block w-full bg-indigo-600 hover:bg-indigo-700 text-white text-center py-3 rounded-xl font-semibold transition-colors shadow-lg shadow-indigo-500/30"
              >
                去结算
              </Link>
              <button 
                onClick={() => setExpiredBudget(null)}
                className="block w-full text-gray-500 dark:text-gray-400 text-center py-2 text-sm hover:text-gray-700 dark:hover:text-gray-300"
              >
                稍后再说
              </button>
            </div>
          </motion.div>
        </div>
      )}

      {/* Hero Section */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Total Balance Card */}
        <Link to="/analytics" className="lg:col-span-2 block group">
          <motion.div 
            layoutId="analytics-overview-card"
            whileHover={{ scale: 1.02, y: -4 }}
            whileTap={{ scale: 0.98 }}
            transition={{ type: "spring", stiffness: 300, damping: 30 }}
            className="h-full bg-gradient-to-br from-primary-500 to-primary-700 rounded-[1.5rem] sm:rounded-[2rem] p-6 sm:p-8 text-white shadow-2xl shadow-primary-200/50 dark:shadow-none relative overflow-hidden group-hover:shadow-primary-300/50 transition-shadow"
          >
            <div className="relative z-10 flex flex-col h-full justify-between">
              <div>
                <div className="flex justify-between items-start">
                  <p className="text-primary-100 font-medium mb-2 flex items-center bg-white/10 w-fit px-3 py-1 rounded-full backdrop-blur-sm text-sm sm:text-base">
                    <Wallet className="w-4 h-4 mr-2" />
                    可用资金 (不含储蓄)
                  </p>
                  {savingsBalance > 0 && (
                    <div className="flex items-center bg-blue-500/20 px-3 py-1 rounded-full backdrop-blur-sm border border-blue-400/30">
                      <PiggyBank className="w-3 h-3 text-blue-100 mr-1.5" />
                      <span className="text-xs text-blue-50 font-medium">储蓄: ¥{savingsBalance.toFixed(0)}</span>
                    </div>
                  )}
                </div>
                <div className="text-4xl sm:text-6xl font-bold mb-6 tracking-tight">
                  <CountUp value={availableBalance} prefix="¥" className="privacy-blur" />
                </div>
              </div>
              
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-2 sm:gap-4">
                <div className="bg-white/10 px-2 sm:px-4 py-2 sm:py-3 rounded-2xl backdrop-blur-md overflow-hidden">
                  <p className="text-primary-100 text-[10px] sm:text-xs uppercase tracking-wider mb-1 truncate">本月收入</p>
                  <p className="text-lg sm:text-2xl font-semibold privacy-blur truncate">¥{monthlyIncome.toFixed(0)}</p>
                </div>
                <div className="bg-white/10 px-2 sm:px-4 py-2 sm:py-3 rounded-2xl backdrop-blur-md overflow-hidden">
                  <p className="text-primary-100 text-[10px] sm:text-xs uppercase tracking-wider mb-1 truncate">本月支出</p>
                  <p className="text-lg sm:text-2xl font-semibold privacy-blur truncate">¥{monthlySpent.toFixed(0)}</p>
                </div>
                <div className="bg-white/10 px-2 sm:px-4 py-2 sm:py-3 rounded-2xl backdrop-blur-md overflow-hidden">
                  <p className="text-primary-100 text-[10px] sm:text-xs uppercase tracking-wider mb-1 truncate">今日收入</p>
                  <p className="text-lg sm:text-2xl font-semibold privacy-blur truncate">¥{dailyIncome.toFixed(2)}</p>
                </div>
                <div className="bg-white/10 px-2 sm:px-4 py-2 sm:py-3 rounded-2xl backdrop-blur-md overflow-hidden">
                  <p className="text-primary-100 text-[10px] sm:text-xs uppercase tracking-wider mb-1 truncate">今日支出</p>
                  <p className="text-lg sm:text-2xl font-semibold privacy-blur truncate">¥{dailySpent.toFixed(2)}</p>
                </div>
              </div>
            </div>
            
            {/* Decorative Elements */}
            <div className="absolute top-0 right-0 -mt-20 -mr-20 w-80 h-80 bg-white opacity-10 rounded-full blur-[100px] group-hover:opacity-20 transition-opacity duration-500"></div>
            <div className="absolute bottom-0 left-0 -mb-20 -ml-20 w-60 h-60 bg-yellow-400 opacity-10 rounded-full blur-[80px] group-hover:opacity-20 transition-opacity duration-500"></div>
          </motion.div>
        </Link>

        {/* Budget Health Circle */}
        <Link to="/budgets" className="block group">
          <motion.div 
            layoutId="budget-health-card"
            whileHover={{ scale: 1.02, y: -4 }}
            whileTap={{ scale: 0.98 }}
            transition={{ type: "spring", stiffness: 300, damping: 30 }}
            className="h-full bg-white dark:bg-gray-800 rounded-[1.5rem] sm:rounded-[2rem] p-4 sm:p-6 shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/50 dark:border-gray-700 flex flex-col items-center justify-center relative backdrop-blur-xl"
          >
            <div className="absolute top-6 left-6 bg-gray-50 dark:bg-gray-700 px-3 py-1 rounded-full">
              <h3 className="text-gray-500 dark:text-gray-400 font-medium text-sm">预算消耗</h3>
            </div>
            <CircularProgress 
              value={Math.min(monthlySpent, totalBudget || 1)} 
              max={totalBudget || 1} 
              size={200} 
              strokeWidth={18}
              color={budgetHealth > 90 ? '#EF4444' : budgetHealth > 75 ? '#F59E0B' : '#10B981'}
              trackColor={isDarkMode ? '#374151' : '#F3F4F6'}
              showValue={false}
            >
               <div className="flex flex-col items-center">
                 <span className="text-xs text-gray-400 dark:text-gray-500 font-medium uppercase tracking-wider mb-1">已用额度</span>
                 <span className={`text-3xl font-bold ${monthlySpent > totalBudget ? 'text-red-500' : 'text-gray-900 dark:text-white'}`}>
                   {totalBudget > 0 ? ((monthlySpent / totalBudget) * 100).toFixed(0) : 0}%
                 </span>
                 <span className="text-sm text-gray-400 dark:text-gray-500 mt-1 font-medium privacy-blur">
                   <span className={`${budgetHealth > 90 ? 'text-red-500' : budgetHealth > 75 ? 'text-yellow-500' : 'text-green-500'}`}>¥{monthlySpent.toFixed(2)}</span>
                   <span className="mx-1 text-gray-300 dark:text-gray-600">/</span>
                   <span>¥{totalBudget.toFixed(0)}</span>
                 </span>
                 {monthlySpent > totalBudget && (
                   <span className="text-[10px] text-red-500 font-bold mt-1 px-2 py-0.5 bg-red-50 dark:bg-red-900/20 rounded-full">
                     超支 {((monthlySpent / totalBudget * 100) - 100).toFixed(0)}%
                   </span>
                 )}
               </div>
            </CircularProgress>
          </motion.div>
        </Link>
      </div>

      {/* Quick Actions */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
        {[
          { name: '快速记账', icon: PlusCircle, color: 'bg-purple-50 dark:bg-purple-900/20 text-purple-600 dark:text-purple-400', link: '/add-expense', delay: 0.1 },
          { name: '查看报表', icon: TrendingUp, color: 'bg-blue-50 dark:bg-blue-900/20 text-blue-600 dark:text-blue-400', link: '/analytics', delay: 0.2 },
          { name: '存钱目标', icon: Target, color: 'bg-orange-50 dark:bg-orange-900/20 text-orange-600 dark:text-orange-400', link: '/goals', delay: 0.3 },
          { name: '账单流水', icon: List, color: 'bg-pink-50 dark:bg-pink-900/20 text-pink-600 dark:text-pink-400', link: '/transactions', delay: 0.4 },
        ].map((action) => (
          <Link key={action.name} to={action.link}>
            <motion.div 
              initial={{ opacity: 0, y: 20 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: action.delay }}
              whileHover={{ scale: 1.05, y: -5 }}
              whileTap={{ scale: 0.95 }}
              className="bg-white/80 dark:bg-gray-800/80 backdrop-blur-lg p-4 sm:p-6 rounded-[1rem] sm:rounded-[1.5rem] shadow-lg shadow-gray-100 dark:shadow-none border border-white/60 dark:border-gray-700 flex flex-col items-center justify-center h-32 sm:h-40 transition-all"
            >
              <div className={`w-12 h-12 sm:w-14 sm:h-14 rounded-2xl flex items-center justify-center mb-4 ${action.color} shadow-inner`}>
                <action.icon className="w-6 h-6 sm:w-7 sm:h-7" />
              </div>
              <span className="font-medium text-gray-700 dark:text-gray-300 text-sm sm:text-base">{action.name}</span>
            </motion.div>
          </Link>
        ))}
      </div>

      {/* Recent Transactions & Wallets */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
        {/* Recent Transactions */}
        <motion.div 
          layoutId="transactions-overview-card"
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.2 }}
          className="bg-white/90 dark:bg-gray-800/90 backdrop-blur-xl rounded-[1.5rem] sm:rounded-[2rem] shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/60 dark:border-gray-700 overflow-hidden"
        >
          <div className="p-5 sm:p-8 border-b border-gray-50 dark:border-gray-700 flex justify-between items-center bg-white/50 dark:bg-gray-700/50">
            <h3 className="font-bold text-lg sm:text-xl text-gray-900 dark:text-white">最近交易</h3>
            <Link to="/transactions" className="text-sm text-gray-500 dark:text-gray-400 hover:text-gray-900 dark:hover:text-white font-medium flex items-center px-3 py-1 rounded-full hover:bg-gray-100 dark:hover:bg-gray-700 transition-colors">
              全部 <ArrowRight className="w-4 h-4 ml-1" />
            </Link>
          </div>
          <div className="p-3 sm:p-4">
            {expenses.length === 0 ? (
              <div className="py-12 text-center text-gray-400 text-sm">暂无交易记录</div>
            ) : (
              expenses.slice(0, 4).map((expense, index) => {
                const categoryIcon = budgetItems.find(b => b.id === expense.budget_item_id)?.icon || '💸'
                return (
                <motion.div 
                  key={expense.id}
                  initial={{ opacity: 0, x: -20 }}
                  animate={{ opacity: 1, x: 0 }}
                  transition={{ delay: 0.1 * index }}
                  whileHover={{ scale: 1.02 }}
                  className="p-3 sm:p-4 rounded-2xl flex justify-between items-center transition-all mb-2 last:mb-0 cursor-pointer hover:bg-gray-50 dark:hover:bg-gray-700/50"
                >
                  <div className="flex items-center">
                    <div className={`w-10 h-10 sm:w-12 sm:h-12 rounded-2xl flex items-center justify-center mr-3 sm:mr-5 shadow-sm text-lg sm:text-xl ${expense.type === 'income' ? 'bg-green-50 dark:bg-green-900/20 text-green-500' : 'bg-red-50 dark:bg-red-900/20 text-red-500'}`}>
                      {categoryIcon}
                    </div>
                    <div>
                      <p className="font-bold text-gray-900 dark:text-white text-base sm:text-lg">{expense.description}</p>
                      <p className="text-xs text-gray-500 dark:text-gray-400 font-medium mt-1">{new Date(expense.expense_date).toLocaleDateString()}</p>
                    </div>
                  </div>
                  <span className={`font-bold text-base sm:text-lg privacy-blur ${expense.type === 'income' ? 'text-green-600 dark:text-green-400' : 'text-red-600 dark:text-red-400'}`}>
                    {expense.type === 'income' ? '+' : '-'}¥{Math.abs(expense.amount).toFixed(2)}
                  </span>
                </motion.div>
              )})
            )}
          </div>
        </motion.div>

        {/* My Wallets */}
        <motion.div 
          layoutId="wallets-overview-card"
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.3 }}
          className="bg-white/90 dark:bg-gray-800/90 backdrop-blur-xl rounded-[1.5rem] sm:rounded-[2rem] shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/60 dark:border-gray-700 overflow-hidden"
        >
          <div className="p-5 sm:p-8 border-b border-gray-50 dark:border-gray-700 flex justify-between items-center bg-white/50 dark:bg-gray-700/50">
            <h3 className="font-bold text-lg sm:text-xl text-gray-900 dark:text-white">我的钱包</h3>
            <Link to="/wallets" className="text-sm text-gray-500 dark:text-gray-400 hover:text-gray-900 dark:hover:text-white font-medium flex items-center px-3 py-1 rounded-full hover:bg-gray-100 dark:hover:bg-gray-700 transition-colors">
              管理 <ArrowRight className="w-4 h-4 ml-1" />
            </Link>
          </div>
          <div className="p-3 sm:p-4">
             {wallets.slice(0, 4).map((wallet, index) => {
                const Icon = walletIcons[wallet.type as keyof typeof walletIcons] || Wallet
                return (
                  <Link to="/wallets" key={wallet.id} className="block mb-2 last:mb-0">
                    <motion.div 
                      layoutId={`wallet-card-${wallet.id}`}
                      initial={{ opacity: 0, x: 20 }}
                      animate={{ opacity: 1, x: 0 }}
                      transition={{ delay: 0.1 * index, type: "spring", stiffness: 300, damping: 30 }}
                      whileHover={{ scale: 1.02 }}
                      whileTap={{ scale: 0.98 }}
                      className="p-3 sm:p-4 rounded-2xl flex justify-between items-center transition-all cursor-pointer bg-transparent hover:bg-gray-50/50 dark:hover:bg-gray-700/50"
                    >
                      <div className="flex items-center">
                        <motion.div 
                          layoutId={`wallet-icon-${wallet.id}`}
                          className="w-10 h-10 sm:w-12 sm:h-12 rounded-2xl bg-blue-50 dark:bg-blue-900/20 flex items-center justify-center text-blue-500 dark:text-blue-400 mr-3 sm:mr-5 shadow-sm"
                        >
                          <Icon className="w-5 h-5 sm:w-6 sm:h-6" />
                        </motion.div>
                        <div>
                          <motion.p layoutId={`wallet-name-${wallet.id}`} className="font-bold text-gray-900 dark:text-white text-base sm:text-lg">{wallet.name}</motion.p>
                          <p className="text-xs text-gray-500 dark:text-gray-400 capitalize font-medium mt-1">{wallet.type}</p>
                        </div>
                      </div>
                      <motion.span layoutId={`wallet-balance-${wallet.id}`} className="font-bold text-gray-900 dark:text-white text-base sm:text-lg privacy-blur">¥{wallet.balance.toFixed(2)}</motion.span>
                    </motion.div>
                  </Link>
                )
              })}
          </div>
        </motion.div>
      </div>
    </PageTransition>
  )
}
