import { useState, useEffect } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { motion, AnimatePresence } from 'framer-motion'
import { useWalletStore } from '../stores/wallets'
import { useBudgetStore } from '../stores/budgets'
import { useExpenseStore } from '../stores/expenses'
import { useThemeStore, themeColors } from '../stores/theme'
import { calculateItemSpent } from '../utils/budgetUtils'
import { 
  PieChart, Pie, Cell, ResponsiveContainer, Tooltip as RechartsTooltip, Legend,
  BarChart, Bar, XAxis, YAxis, CartesianGrid, AreaChart, Area, LineChart, Line, ReferenceLine, ComposedChart
} from 'recharts'
import { 
  TrendingUp, Wallet, CreditCard, Activity, 
  PieChart as PieChartIcon, BarChart as BarChartIcon,
  Filter, ChevronDown, Settings, ArrowUpCircle, ArrowDownCircle, Scale, Check, Inbox, X, Sparkles
} from 'lucide-react'

const COLORS = ['#10B981', '#3B82F6', '#8B5CF6', '#F59E0B', '#EF4444', '#06B6D4', '#84CC16', '#F97316']

// 动画变体
const containerVariants = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: {
      staggerChildren: 0.1
    }
  }
}

const itemVariants = {
  hidden: { y: 20, opacity: 0 },
  visible: {
    y: 0,
    opacity: 1,
    transition: {
      type: 'spring' as const,
      stiffness: 300,
      damping: 30
    }
  }
}

export default function Analytics() {
  const { wallets } = useWalletStore()
  const { budgetItems, currentBudget, budgets } = useBudgetStore()
  const { expenses } = useExpenseStore()
  const { themeColor, isDarkMode } = useThemeStore()
  
  
  const [activeTab, setActiveTab] = useState<'overview' | 'budget' | 'spending' | 'income' | 'comparison' | 'spend-frequency'>('overview')
  const [timeRange, setTimeRange] = useState<'month' | 'year' | 'all'>('month')
  const [animatedTotalAssets, setAnimatedTotalAssets] = useState(0)
  
  // New State for Wallet Selection and Remaining Assets
  const [selectedWalletIds, setSelectedWalletIds] = useState<string[]>([])
  const [showRemainingAssets, setShowRemainingAssets] = useState(false)
  const [isWalletFilterOpen, setIsWalletFilterOpen] = useState(false)

  useEffect(() => {
    const saved = localStorage.getItem('analytics_selected_wallets')
    if (saved) {
      try {
        setSelectedWalletIds(JSON.parse(saved))
      } catch (e) {
        setSelectedWalletIds(wallets.map(w => w.id))
      }
    } else {
      setSelectedWalletIds(wallets.map(w => w.id))
    }
  }, [wallets.length]) // Re-init if wallet count changes significantly, or just on mount

  const toggleWalletSelection = (id: string) => {
    const newSelection = selectedWalletIds.includes(id)
      ? selectedWalletIds.filter(wId => wId !== id)
      : [...selectedWalletIds, id]
    setSelectedWalletIds(newSelection)
    localStorage.setItem('analytics_selected_wallets', JSON.stringify(newSelection))
  }

  const handleWalletCardClick = (id: string | null) => {
    let newSelection: string[] = []
    
    if (id === null) {
       // "All" clicked
       newSelection = wallets.map(w => w.id)
    } else {
       // Specific wallet clicked
       const isAllSelected = selectedWalletIds.length === wallets.length
       
       if (isAllSelected) {
         // Switch to Focus Mode
         newSelection = [id]
       } else {
         if (selectedWalletIds.includes(id) && selectedWalletIds.length === 1) {
            // Clicked the only selected one -> Toggle back to All
            newSelection = wallets.map(w => w.id)
         } else {
            // Clicked a different one -> Switch to that one (Focus)
            newSelection = [id]
         }
       }
    }
    setSelectedWalletIds(newSelection)
    localStorage.setItem('analytics_selected_wallets', JSON.stringify(newSelection))
  }

  // 图表配置状态
  const [budgetChartType, setBudgetChartType] = useState<'bar-horizontal' | 'bar-vertical' | 'line'>('bar-horizontal')
  const [trendChartType, setTrendChartType] = useState<'area-horizontal' | 'area-vertical' | 'bar-horizontal' | 'bar-vertical' | 'line'>('area-horizontal')
  const [incomeChartType, setIncomeChartType] = useState<'bar' | 'pie' | 'line'>('bar')
  const [comparisonChartType, setComparisonChartType] = useState<'bidirectional' | 'net-balance'>('bidirectional')
  const [spendFreqChartType, setSpendFreqChartType] = useState<'line' | 'bar' | 'pie'>('line')
  
  // 详情弹窗状态
  const [activeModal, setActiveModal] = useState<'budget' | 'spent' | null>(null)

  // Category frequency will be integrated into charts; no separate metric toggle

  const navigate = useNavigate()

  // 计算总资产 (Filtered)
  const filteredTotalAssets = wallets
    .filter(w => selectedWalletIds.length === 0 || selectedWalletIds.includes(w.id))
    .reduce((sum, w) => sum + w.balance, 0)
  
  // 计算总预算和总支出
  const relevantBudgetItems = budgetItems

  // Calculate total budget (Only include ACTIVE budgets)
  const totalBudget = relevantBudgetItems
    .filter(item => {
      const budget = budgets.find(b => b.id === item.budget_id)
      // Default to active if status is undefined (backward compatibility)
      return budget && (budget.status === 'active' || budget.status === undefined)
    })
    .reduce((sum, i) => sum + i.budget_amount, 0)

  // Determine displayed value based on toggle
  const displayValue = showRemainingAssets ? (filteredTotalAssets - totalBudget) : filteredTotalAssets
  


  // 筛选支出数据
  const filteredExpenses = expenses.filter(e => {
    // Filter by Wallet Selection
    if (selectedWalletIds.length > 0 && !selectedWalletIds.includes(e.wallet_id)) {
      return false
    }

    if (timeRange === 'all') return true
    const date = new Date(e.expense_date)
    const now = new Date()
    if (timeRange === 'month') {
      return date.getMonth() === now.getMonth() && date.getFullYear() === now.getFullYear()
    }
    if (timeRange === 'year') {
      return date.getFullYear() === now.getFullYear()
    }
    return true
  })

  // Calculate total spent based on FILTERED expenses (respects time range)
  const totalSpent = filteredExpenses
    .filter(e => e.type === 'expense')
    .reduce((sum, e) => sum + e.amount, 0)

  useEffect(() => {
    // 简单的数字增长动画
    const start = 0
    const end = displayValue
    const duration = 1000
    const startTime = performance.now()

    const animate = (currentTime: number) => {
      const elapsed = currentTime - startTime
      const progress = Math.min(elapsed / duration, 1)
      
      // easeOutQuart
      const ease = 1 - Math.pow(1 - progress, 4)
      
      setAnimatedTotalAssets(start + (end - start) * ease)

      if (progress < 1) {
        requestAnimationFrame(animate)
      }
    }

    requestAnimationFrame(animate)
  }, [displayValue])

  // 数据处理
  const walletData = wallets
    .filter(w => selectedWalletIds.length === 0 || selectedWalletIds.includes(w.id))
    .map(w => ({
    name: w.name,
    value: Math.max(0, w.balance), // 只显示正资产用于饼图
    originalValue: w.balance
  })).filter(d => d.value > 0)

  // Category Data for Single Wallet View (or general view if preferred)
  const categoryAgg = filteredExpenses
    .filter(e => e.type === 'expense')
    .reduce((acc: Record<string, { amount: number; count: number }>, curr) => {
      let category = curr.category
      if (!category && curr.budget_item_id) {
         const item = budgetItems.find(i => i.id === curr.budget_item_id)
         if (item) category = item.name
      }
      category = category || '其他'
      const prev = acc[category] || { amount: 0, count: 0 }
      acc[category] = { amount: prev.amount + curr.amount, count: prev.count + 1 }
      return acc
    }, {})
  const categoryData = Object.entries(categoryAgg)
    .map(([name, v]) => ({ name, value: v.amount as number }))
    .sort((a, b) => b.value - a.value)
  const categoryCountMap: Record<string, number> = Object.entries(categoryAgg)
    .reduce((m, [name, v]) => { m[name] = v.count; return m }, {} as Record<string, number>)

  const budgetPerformanceData = relevantBudgetItems
    .filter(item => item.budget_amount > 0)
    .map(item => {
      const budget = budgets.find(b => b.id === item.budget_id)
      // Use filteredExpenses to ensure consistency with the time range filter and other charts
      const spent = budget ? calculateItemSpent(item, budget, filteredExpenses) : item.spent_amount
      return {
        name: item.name,
        预算: item.budget_amount,
        支出: spent,
        剩余: Math.max(0, item.budget_amount - spent)
      }
    })

  // 模拟每日支出趋势 (如果有真实数据则使用真实数据)
  const getTrendData = () => {
    // 简单的按日期聚合
    const grouped = filteredExpenses.reduce((acc: any, curr) => {
      const date = curr.expense_date.split('T')[0]
      acc[date] = (acc[date] || 0) + curr.amount
      return acc
    }, {})
    return Object.entries(grouped)
      .map(([date, amount]) => ({ date, amount }))
      .sort((a: any, b: any) => new Date(a.date).getTime() - new Date(b.date).getTime())
  }

  const trendData = getTrendData()

  // 收入数据处理
  const incomeExpenses = filteredExpenses.filter(e => e.type === 'income')
  const incomeData = Object.entries(incomeExpenses.reduce((acc: any, curr) => {
    const date = curr.expense_date.split('T')[0]
    acc[date] = (acc[date] || 0) + curr.amount
    return acc
  }, {})).map(([date, amount]) => ({ date, amount: amount as number }))
  .sort((a: any, b: any) => new Date(a.date).getTime() - new Date(b.date).getTime())

  // 收入 vs 支出 对比数据
  const comparisonData = Object.entries(filteredExpenses.reduce((acc: any, curr) => {
    const date = curr.expense_date.split('T')[0]
    if (!acc[date]) acc[date] = { date, income: 0, expense: 0, net: 0 }
    if (curr.type === 'income') {
        acc[date].income += curr.amount
    } else {
        acc[date].expense += curr.amount
    }
    acc[date].net = acc[date].income - acc[date].expense
    return acc
  }, {})).map(([, data]) => data as any)
  .sort((a: any, b: any) => new Date(a.date).getTime() - new Date(b.date).getTime())
  .map((d: any) => ({
      ...d,
      // 可视化数据：支出向上(+)，收入向下(-)
      visualIncome: -d.income, 
      visualExpense: d.expense
  }))

  const chartTextColor = isDarkMode ? '#9CA3AF' : '#4B5563'
  const chartGridColor = isDarkMode ? '#374151' : '#E5E7EB'

  return (
    <div className="pb-20 lg:pb-8">
      <motion.div 
        className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8"
        variants={containerVariants}
        initial="hidden"
        animate="visible"
      >
          {/* 顶部标题和筛选 */}
        <motion.div variants={itemVariants} className="flex flex-col sm:flex-row sm:items-center justify-between mb-8">
          <div>
            <h1 className="text-2xl font-bold text-gray-900 dark:text-white">数据分析中心</h1>
            <p className="mt-1 text-sm text-gray-500 dark:text-gray-400">全方位透视您的财务状况</p>
          </div>
          <div className="mt-4 sm:mt-0 flex space-x-2 items-center">
            {/* Report Entry */}
            <div className="mr-2">
              <motion.button
                 whileHover={{ scale: 1.05 }}
                 whileTap={{ scale: 0.95 }}
                 onClick={() => navigate('/reports-center')}
                 className="flex items-center px-4 py-2 bg-gradient-to-r from-indigo-500 to-purple-600 text-white rounded-full text-sm font-bold shadow-lg shadow-indigo-500/30 hover:shadow-indigo-500/50 transition-all"
              >
                <Sparkles className="w-4 h-4 mr-2" />
                报告中心
              </motion.button>
            </div>

            {/* 次数已整合到图表 Tooltip 中 */}

            <div className="relative inline-block text-left">
              <select
                value={timeRange}
                onChange={(e) => setTimeRange(e.target.value as any)}
                className="block w-full pl-3 pr-10 py-2 text-base border-gray-300 dark:border-gray-700 focus:outline-none focus:ring-primary-500 focus:border-primary-500 sm:text-sm rounded-md bg-white dark:bg-gray-800 text-gray-900 dark:text-white"
              >
                <option value="month">本月</option>
                <option value="year">本年</option>
                <option value="all">全部</option>
              </select>
            </div>
          </div>
        </motion.div>

        {/* 钱包筛选卡片 - Wallet Selector Cards */}
        <motion.div 
          variants={itemVariants} 
          className="mb-8 overflow-x-auto pb-2 -mx-4 px-4 sm:mx-0 sm:px-0 scrollbar-hide"
        >
          <div className="flex space-x-4 min-w-max">
            {/* "全部" 卡片 */}
            <motion.button
              whileTap={{ scale: 0.95 }}
              onClick={() => handleWalletCardClick(null)}
              className={`relative flex flex-col items-start justify-between w-32 h-20 p-3 rounded-2xl border transition-all duration-200 ${
                selectedWalletIds.length === wallets.length
                  ? 'bg-gray-900 dark:bg-gray-700 border-gray-900 dark:border-gray-700 text-white shadow-lg shadow-gray-200 dark:shadow-none'
                  : 'bg-white dark:bg-gray-800 border-gray-200 dark:border-gray-700 text-gray-500 dark:text-gray-400 hover:border-gray-300 dark:hover:border-gray-600'
              }`}
            >
              <div className="flex items-center justify-between w-full">
                <span className="text-xs font-medium opacity-80">全部钱包</span>
                {selectedWalletIds.length === wallets.length && <Check className="w-3 h-3" />}
              </div>

              
              <div className="font-bold text-lg">
                ¥{wallets.reduce((acc, w) => acc + w.balance, 0).toFixed(0)}
              </div>
            </motion.button>

            {/* 单个钱包卡片 */}
            {wallets.map(wallet => {
              const isSelected = selectedWalletIds.includes(wallet.id) && selectedWalletIds.length < wallets.length
              const isOnlySelected = selectedWalletIds.length === 1 && selectedWalletIds[0] === wallet.id
              
              return (
                <motion.button
                  key={wallet.id}
                  whileTap={{ scale: 0.95 }}
                  onClick={() => handleWalletCardClick(wallet.id)}
                  className={`relative flex flex-col items-start justify-between w-36 h-20 p-3 rounded-2xl border transition-all duration-200 ${
                    isOnlySelected
                      ? 'bg-primary-500 border-primary-500 text-white shadow-lg shadow-primary-200/50 dark:shadow-none'
                      : isSelected
                        ? 'bg-primary-50 dark:bg-primary-900/20 border-primary-200 dark:border-primary-800 text-primary-700 dark:text-primary-400'
                        : 'bg-white dark:bg-gray-800 border-gray-200 dark:border-gray-700 text-gray-600 dark:text-gray-300 hover:border-primary-300 dark:hover:border-primary-700'
                  }`}
                >
                  <div className="flex items-center justify-between w-full">
                    <span className="text-xs font-medium opacity-80 truncate max-w-[80%]">{wallet.name}</span>
                    {isOnlySelected && <Check className="w-3 h-3" />}
                  </div>
                  <div className="font-bold text-lg truncate w-full text-left">
                    ¥{wallet.balance.toFixed(2)}
                  </div>
                </motion.button>
              )
            })}
          </div>
        </motion.div>

        {/* 概览卡片 */}
        <div className="grid grid-cols-1 gap-5 sm:grid-cols-3 mb-8">
          <motion.div 
            layoutId="analytics-overview-card"
            className="bg-gradient-to-br from-gray-900 to-gray-800 dark:from-black dark:to-gray-900 shadow-2xl shadow-gray-200 dark:shadow-none rounded-[2rem] text-white relative group"
          >
            <div className="p-8 relative z-10">
              <div className="flex items-center justify-between mb-4">
                <div className="flex items-center">
                  <div className="flex-shrink-0 bg-white/10 backdrop-blur-md rounded-2xl p-3">
                    <Wallet className="h-6 w-6 text-white" />
                  </div>
                  <div className="ml-5">
                    <p className="text-sm font-medium text-gray-300 truncate">
                      {showRemainingAssets ? '剩余资产 (资产 - 预算)' : '总资产'}
                    </p>
                    <p className="text-2xl font-bold text-white mt-1">
                      ¥{animatedTotalAssets.toFixed(2)}
                    </p>
                  </div>
                </div>
                
                {/* Settings / Filter */}
                <div className="relative">
                  <button 
                    onClick={() => setIsWalletFilterOpen(!isWalletFilterOpen)}
                    className="p-2 hover:bg-white/10 rounded-full transition-colors"
                  >
                    <Settings className="h-5 w-5 text-gray-400" />
                  </button>
                  
                  {isWalletFilterOpen && (
                    <div className="absolute right-0 top-full mt-2 w-72 bg-white dark:bg-gray-800 rounded-xl shadow-xl border border-gray-100 dark:border-gray-700 z-50 overflow-hidden text-gray-900 dark:text-white">
                      <div className="p-3 border-b border-gray-100 dark:border-gray-700 font-medium text-sm bg-gray-50 dark:bg-gray-700/50 flex justify-between items-center">
                        <span>资产配置</span>
                        <button onClick={() => setIsWalletFilterOpen(false)} className="text-gray-400 hover:text-gray-600">
                          <ChevronDown className="h-4 w-4 rotate-180" />
                        </button>
                      </div>
                      <div className="p-2 max-h-[300px] overflow-y-auto custom-scrollbar">
                        <div className="mb-2 px-1">
                           <div 
                             onClick={(e) => {
                               e.stopPropagation()
                               setShowRemainingAssets(!showRemainingAssets)
                             }}
                             className="flex items-center space-x-3 text-sm cursor-pointer p-2 hover:bg-gray-50 dark:hover:bg-gray-700 rounded-lg transition-colors select-none"
                           >
                             <div className={`w-5 h-5 rounded border flex items-center justify-center transition-colors ${showRemainingAssets ? 'bg-primary-500 border-primary-500' : 'border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-700'}`}>
                               {showRemainingAssets && <Check className="w-3 h-3 text-white" />}
                             </div>
                             <span>显示剩余资产 (扣除预算)</span>
                           </div>
                        </div>
                        <div className="px-3 text-xs text-gray-500 dark:text-gray-400 font-medium mb-1 mt-2 uppercase tracking-wider">参与统计的钱包</div>
                        {wallets.map(wallet => {
                          const isSelected = selectedWalletIds.length === 0 || selectedWalletIds.includes(wallet.id)
                          return (
                            <div 
                              key={wallet.id} 
                              onClick={(e) => {
                                e.stopPropagation()
                                toggleWalletSelection(wallet.id)
                              }}
                              className="flex items-center space-x-3 text-sm cursor-pointer p-2 hover:bg-gray-50 dark:hover:bg-gray-700 rounded-lg transition-colors select-none"
                            >
                              <div className={`w-5 h-5 rounded border flex items-center justify-center transition-colors ${isSelected ? 'bg-primary-500 border-primary-500' : 'border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-700'}`}>
                                {isSelected && <Check className="w-3 h-3 text-white" />}
                              </div>
                              <span className="truncate flex-1 font-medium text-gray-700 dark:text-gray-300">{wallet.name}</span>
                              <span className="text-xs text-gray-400 font-mono">¥{wallet.balance.toFixed(0)}</span>
                            </div>
                          )
                        })}
                      </div>
                    </div>
                  )}
                </div>
              </div>
            </div>
            {/* Decorative Elements */}
            <div className="absolute inset-0 overflow-hidden rounded-[2rem] z-0 pointer-events-none">
              <div className="absolute top-0 right-0 -mt-10 -mr-10 w-40 h-40 bg-primary-500 opacity-20 rounded-full blur-[50px]"></div>
              <div className="absolute bottom-0 left-0 -mb-10 -ml-10 w-32 h-32 bg-primary-600 opacity-20 rounded-full blur-[40px]"></div>
            </div>
          </motion.div>

          <motion.div 
            variants={itemVariants}
            whileHover={{ scale: 1.02, y: -4 }}
            onClick={() => setActiveModal('budget')}
            className="bg-white/80 dark:bg-gray-800/80 backdrop-blur-xl overflow-hidden shadow-xl shadow-gray-100/50 dark:shadow-none rounded-[2rem] border border-white/60 dark:border-gray-700 cursor-pointer transition-all duration-300 hover:shadow-2xl hover:shadow-primary-100/50 dark:hover:shadow-none"
          >
            <div className="p-8">
              <div className="flex items-center justify-between">
                <div className="flex items-center">
                  <div className="flex-shrink-0 bg-primary-50 dark:bg-primary-900/20 rounded-2xl p-3">
                    <Activity className="h-6 w-6 text-primary-600 dark:text-primary-400" />
                  </div>
                  <div className="ml-5">
                    <dl>
                      <dt className="text-sm font-medium text-gray-500 dark:text-gray-400 truncate">本月预算</dt>
                      <dd className="flex items-baseline">
                        <div className="text-2xl font-bold text-gray-900 dark:text-white mt-1">
                          ¥{totalBudget.toFixed(2)}
                        </div>
                      </dd>
                    </dl>
                  </div>
                </div>
              </div>
            </div>
          </motion.div>

          <motion.div 
            variants={itemVariants}
            whileHover={{ scale: 1.02, y: -4 }}
            onClick={() => setActiveModal('spent')}
            className="bg-white/80 dark:bg-gray-800/80 backdrop-blur-xl overflow-hidden shadow-xl shadow-gray-100/50 dark:shadow-none rounded-[2rem] border border-white/60 dark:border-gray-700 cursor-pointer transition-all duration-300 hover:shadow-2xl hover:shadow-red-100/50 dark:hover:shadow-none"
          >
            <div className="p-8">
              <div className="flex items-center justify-between">
                <div className="flex items-center">
                  <div className="flex-shrink-0 bg-red-50 dark:bg-red-900/20 rounded-2xl p-3">
                    <CreditCard className="h-6 w-6 text-red-600 dark:text-red-400" />
                  </div>
                  <div className="ml-5">
                    <dl>
                      <dt className="text-sm font-medium text-gray-500 dark:text-gray-400 truncate">已支出</dt>
                      <dd className="flex items-baseline">
                        <div className="text-2xl font-bold text-gray-900 dark:text-white mt-1">
                          ¥{totalSpent.toFixed(2)}
                        </div>
                        <div className={`ml-2 flex items-baseline text-sm font-bold ${
                          totalSpent > totalBudget ? 'text-red-600 dark:text-red-400' : 'text-green-600 dark:text-green-400'
                        }`}>
                          {totalBudget > 0 ? ((totalSpent / totalBudget) * 100).toFixed(1) : 0}%
                        </div>
                      </dd>
                    </dl>
                  </div>
                </div>
              </div>
            </div>
          </motion.div>
        </div>

        {/* 弹窗模态层 */}
        <AnimatePresence>
          {activeModal && (
            <>
              <motion.div
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                onClick={() => setActiveModal(null)}
                className="fixed inset-0 bg-black/30 backdrop-blur-sm z-[60] flex items-center justify-center"
              >
                <motion.div
                  initial={{ opacity: 0, scale: 0.95, y: 20 }}
                  animate={{ opacity: 1, scale: 1, y: 0 }}
                  exit={{ opacity: 0, scale: 0.95, y: 20 }}
                  onClick={(e) => e.stopPropagation()}
                  className="w-full max-w-lg mx-4 bg-white dark:bg-gray-800 rounded-3xl shadow-2xl dark:shadow-none border border-transparent dark:border-gray-700 overflow-hidden flex flex-col max-h-[80vh]"
                >
                  <div className="p-6 border-b border-gray-100 dark:border-gray-700 flex justify-between items-center bg-gray-50/50 dark:bg-gray-700/50">
                    <div className="flex items-center space-x-3">
                      <div className={`p-2 rounded-xl ${activeModal === 'budget' ? 'bg-primary-50 text-primary-600 dark:bg-primary-900/20 dark:text-primary-400' : 'bg-red-50 text-red-600 dark:bg-red-900/20 dark:text-red-400'}`}>
                        {activeModal === 'budget' ? <Activity className="h-6 w-6" /> : <CreditCard className="h-6 w-6" />}
                      </div>
                      <h3 className="text-xl font-bold text-gray-900 dark:text-white">
                        {activeModal === 'budget' ? '本月预算详情' : '支出结构分析'}
                      </h3>
                    </div>
                    <button 
                      onClick={() => setActiveModal(null)}
                      className="p-2 hover:bg-gray-100 dark:hover:bg-gray-600 rounded-full transition-colors text-gray-400 hover:text-gray-600 dark:hover:text-gray-300"
                    >
                      <X className="h-6 w-6" />
                    </button>
                  </div>
                  
                  <div className="flex-1 overflow-y-auto custom-scrollbar p-6">
                    {activeModal === 'budget' ? (
                    <div className="space-y-6">
                      {relevantBudgetItems.length > 0 ? (
                        relevantBudgetItems.map((item) => {
                           const budget = budgets.find(b => b.id === item.budget_id)
                           // Use 0 if budget not found or calculation fails
                           let spent = 0
                           if (budget) {
                             try {
                               spent = calculateItemSpent(item, budget, expenses)
                             } catch (e) {
                               console.error("Error calculating spent:", e)
                             }
                           }
                           
                           const safeSpent = isNaN(spent) ? 0 : spent
                           const safeBudget = (isNaN(item.budget_amount) || item.budget_amount === 0) ? 1 : item.budget_amount
                           const percent = (safeSpent / safeBudget) * 100
                           const safePercent = isNaN(percent) || !isFinite(percent) ? 0 : percent
                           const isOverBudget = safePercent > 100
                           
                           return (
                             <div key={item.id} className="bg-gray-50 dark:bg-gray-700/30 rounded-2xl p-4">
                               <div className="flex justify-between items-start mb-2">
                                 <div>
                                   <span className="font-bold text-gray-900 dark:text-white block">{item.name}</span>
                                   <span className="text-xs text-gray-500 dark:text-gray-400">预算限额: ¥{item.budget_amount.toFixed(2)}</span>
                                 </div>
                                 <div className="text-right">
                                   <span className={`font-bold block ${isOverBudget ? 'text-red-600 dark:text-red-400' : 'text-gray-900 dark:text-gray-200'}`}>
                                     ¥{safeSpent.toFixed(2)}
                                   </span>
                                   <span className={`text-xs font-medium px-2 py-0.5 rounded-full ${
                                     isOverBudget ? 'bg-red-100 text-red-600 dark:bg-red-900/30 dark:text-red-400' : 'bg-primary-100 text-primary-600 dark:bg-primary-900/30 dark:text-primary-400'
                                   }`}>
                                     {safePercent.toFixed(1)}%
                                   </span>
                                 </div>
                               </div>
                               <div className="w-full bg-gray-200 dark:bg-gray-600 rounded-full h-2.5 overflow-hidden">
                                 <motion.div 
                                   initial={{ width: 0 }}
                                   animate={{ width: `${Math.min(safePercent, 100)}%` }}
                                   transition={{ duration: 1, ease: "easeOut" }}
                                   className={`h-full rounded-full ${isOverBudget ? 'bg-red-500' : 'bg-primary-500'}`}
                                 />
                               </div>
                             </div>
                           )
                        })
                      ) : (
                        <div className="text-center py-10 text-gray-500">
                          <Inbox className="h-12 w-12 mx-auto text-gray-300 mb-3" />
                          <p>暂无预算项目</p>
                        </div>
                      )}
                    </div>
                  ) : (
                    <div className="space-y-6">
                      {categoryData.length > 0 ? (
                        categoryData.map((item, index) => {
                          const safeValue = isNaN(item.value) ? 0 : item.value
                          const safeTotal = (isNaN(totalSpent) || totalSpent === 0) ? 1 : totalSpent
                          const percent = (safeValue / safeTotal) * 100
                          const safePercent = isNaN(percent) || !isFinite(percent) ? 0 : percent
                          
                          return (
                            <div key={index} className="flex items-center space-x-4">
                              <div 
                                className="flex-shrink-0 w-10 h-10 rounded-full flex items-center justify-center text-sm font-bold border"
                                style={{ 
                                  backgroundColor: `${COLORS[index % COLORS.length]}20`, 
                                  color: COLORS[index % COLORS.length],
                                  borderColor: `${COLORS[index % COLORS.length]}40`
                                }}
                              >
                                {index + 1}
                              </div>
                              <div className="flex-1">
                                <div className="flex justify-between text-sm mb-1">
                                  <span className="font-medium text-gray-900 dark:text-white">{item.name}</span>
                                  <span className="font-bold text-gray-900 dark:text-white">¥{safeValue.toFixed(2)}</span>
                                </div>
                                <div className="w-full bg-gray-100 dark:bg-gray-700 rounded-full h-2">
                                  <motion.div 
                                    initial={{ width: 0 }}
                                    animate={{ width: `${Math.min(safePercent, 100)}%` }}
                                    transition={{ duration: 1, delay: index * 0.05 }}
                                    className="h-2 rounded-full"
                                    style={{ backgroundColor: COLORS[index % COLORS.length] }}
                                  />
                                </div>
                              </div>
                            </div>
                          )
                        })
                      ) : (
                        <div className="text-center py-10 text-gray-500">
                          <Inbox className="h-12 w-12 mx-auto text-gray-300 mb-3" />
                          <p>暂无支出数据</p>
                        </div>
                      )}
                    </div>
                  )}
                </div>
                
                <div className="p-4 border-t border-gray-100 dark:border-gray-700 bg-white dark:bg-gray-800">
                  <button
                    onClick={() => setActiveModal(null)}
                    className="w-full py-3 bg-gray-100 hover:bg-gray-200 dark:bg-gray-700 dark:hover:bg-gray-600 text-gray-900 dark:text-white font-medium rounded-xl transition-colors"
                  >
                    关闭
                  </button>
                </div>
              </motion.div>
              </motion.div>
            </>
          )}
        </AnimatePresence>

        {/* 图表标签页切换 */}
        <motion.div variants={itemVariants} className="mb-6">
          <div className="sm:hidden">
            <select
              id="tabs"
              name="tabs"
              className="block w-full pl-3 pr-10 py-2 text-base border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-800 text-gray-900 dark:text-white focus:outline-none focus:ring-primary-500 focus:border-primary-500 sm:text-sm rounded-md"
              value={activeTab}
              onChange={(e) => setActiveTab(e.target.value as any)}
            >
              <option value="overview">全景概览</option>
              <option value="budget">预算执行</option>
              <option value="spending">支出趋势</option>
              <option value="income">收入分析</option>
              <option value="comparison">收支对比</option>
              <option value="spend-frequency">支出频率</option>
            </select>
          </div>
          <div className="hidden sm:block">
            <div className="border-b border-gray-200 dark:border-gray-700">
              <nav className="-mb-px flex space-x-8" aria-label="Tabs">
                {[
                  { id: 'overview', name: '全景概览', icon: PieChartIcon },
                  { id: 'budget', name: '预算执行', icon: BarChartIcon },
                  { id: 'spending', name: '支出趋势', icon: TrendingUp },
                  { id: 'income', name: '收入分析', icon: ArrowDownCircle },
                  { id: 'comparison', name: '收支对比', icon: Scale },
                  { id: 'spend-frequency', name: '支出频率', icon: Activity },
                ].map((tab) => (
                  <button
                    key={tab.id}
                    onClick={() => setActiveTab(tab.id as any)}
                    className={`${
                      activeTab === tab.id
                        ? 'border-primary-500 text-primary-600 dark:text-primary-400'
                        : 'border-transparent text-gray-500 dark:text-gray-400 hover:text-gray-700 dark:hover:text-gray-200 hover:border-gray-300 dark:hover:border-gray-600'
                    } group inline-flex items-center py-4 px-1 border-b-2 font-medium text-sm transition-colors duration-200`}
                  >
                    <tab.icon className={`${
                      activeTab === tab.id ? 'text-primary-500' : 'text-gray-400 dark:text-gray-500 group-hover:text-gray-500 dark:group-hover:text-gray-400'
                    } -ml-0.5 mr-2 h-5 w-5`} />
                    {tab.name}
                  </button>
                ))}
              </nav>
            </div>
          </div>
        </motion.div>

        {/* 图表内容区域 */}
        <AnimatePresence mode="sync">
          {activeTab === 'overview' && (
            <motion.div
              key="overview"
              initial={{ opacity: 0, x: 16 }}
              animate={{ opacity: 1, x: 0 }}
              exit={{ opacity: 0, x: -12 }}
              transition={{ duration: 0.22 }}
              className="grid grid-cols-1 lg:grid-cols-2 gap-8"
            >
              {/* 资产分布 OR 支出结构 */}
              <div className="bg-white dark:bg-gray-800 p-6 rounded-lg shadow dark:shadow-none dark:border dark:border-gray-700 transition-colors">
                <h3 className="text-lg font-medium text-gray-900 dark:text-white mb-4">
                  {selectedWalletIds.length === 1 ? '支出结构 (筛选范围)' : '资产分布'}
                </h3>
                <div className="h-80">
                  <ResponsiveContainer width="100%" height="100%">
                    <PieChart>
                      <Pie
                        data={selectedWalletIds.length === 1 ? categoryData : walletData}
                        cx="50%"
                        cy="50%"
                        innerRadius={60}
                        outerRadius={100}
                        paddingAngle={5}
                        dataKey="value"
                        animationBegin={0}
                        animationDuration={1000}
                      >
                        {(selectedWalletIds.length === 1 ? categoryData : walletData).map((_, index) => (
                          <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} stroke={isDarkMode ? '#1F2937' : '#fff'} />
                        ))}
                      </Pie>
                      <RechartsTooltip 
                        formatter={(value: number) => `¥${value.toFixed(2)}`}
                        contentStyle={{ 
                          backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                          borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                          color: isDarkMode ? '#F9FAFB' : '#111827' 
                        }}
                        itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                      />
                      <Legend verticalAlign="bottom" height={36} wrapperStyle={{ color: isDarkMode ? '#9CA3AF' : '#4B5563' }} />
                    </PieChart>
                  </ResponsiveContainer>
                </div>
              </div>


              {/* 预算占比 */}
              <div className="bg-white dark:bg-gray-800 p-6 rounded-lg shadow dark:shadow-none dark:border dark:border-gray-700 transition-colors">
                <h3 className="text-lg font-medium text-gray-900 dark:text-white mb-4">预算占比</h3>
                <div className="h-80">
                  {budgetPerformanceData.length > 0 ? (
                    <ResponsiveContainer width="100%" height="100%">
                      <PieChart>
                        <Pie
                          data={budgetPerformanceData}
                          cx="50%"
                          cy="50%"
                          outerRadius={100}
                          dataKey="预算"
                          animationBegin={0}
                          animationDuration={1000}
                        >
                          {budgetPerformanceData.map((_, index) => (
                            <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} stroke={isDarkMode ? '#1F2937' : '#fff'} />
                          ))}
                        </Pie>
                        <RechartsTooltip 
                          formatter={(value: number) => `¥${value.toFixed(2)}`}
                          contentStyle={{ 
                            backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                            borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                            color: isDarkMode ? '#F9FAFB' : '#111827' 
                          }}
                          itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                        />
                        <Legend verticalAlign="bottom" height={36} wrapperStyle={{ color: isDarkMode ? '#9CA3AF' : '#4B5563' }} />
                      </PieChart>
                    </ResponsiveContainer>
                  ) : (
                    <div className="h-full flex flex-col items-center justify-center text-gray-400 dark:text-gray-500">
                      <div className="bg-gray-50 dark:bg-gray-700/50 p-4 rounded-full mb-3">
                        <Inbox className="w-8 h-8 opacity-50" />
                      </div>
                      <p className="text-sm font-medium">暂无预算数据</p>
                      <p className="text-xs text-gray-400 dark:text-gray-500 mt-1">请前往预算页面添加预算</p>
                    </div>
                  )}
                </div>
              </div>
            </motion.div>
          )}

          {activeTab === 'spend-frequency' && (
            <motion.div
              key="spend-frequency"
              initial={{ opacity: 0, x: 16 }}
              animate={{ opacity: 1, x: 0 }}
              exit={{ opacity: 0, x: -12 }}
              transition={{ duration: 0.22 }}
              className="bg-white dark:bg-gray-800 p-6 rounded-lg shadow dark:shadow-none dark:border dark:border-gray-700"
            >
              <div className="flex items-center justify-between mb-4">
                <h3 className="text-lg font-medium text-gray-900 dark:text-white">支出频率</h3>
                <div className="mt-2 sm:mt-0 flex items-center space-x-2">
                  <Settings className="w-4 h-4 text-gray-400" />
                  <select
                    value={spendFreqChartType}
                    onChange={(e) => setSpendFreqChartType(e.target.value as any)}
                    className="block w-full pl-3 pr-10 py-1.5 text-sm border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-800 text-gray-900 dark:text-white focus:outline-none focus:ring-primary-500 focus:border-primary-500 rounded-md"
                  >
                    <option value="line">每日次数折线</option>
                    <option value="bar">类别次数Top柱</option>
                    <option value="pie">类别次数占比饼</option>
                  </select>
                </div>
              </div>
              <div className="h-80">
                <ResponsiveContainer width="100%" height="100%">
                  {spendFreqChartType === 'line' ? (
                    <LineChart data={(() => {
                      const grouped = filteredExpenses.reduce((acc: any, curr) => {
                        const date = curr.expense_date.split('T')[0]
                        acc[date] = (acc[date] || 0) + (curr.type === 'expense' ? 1 : 0)
                        return acc
                      }, {})
                      return Object.entries(grouped)
                        .map(([date, count]) => ({ date, count }))
                        .sort((a: any, b: any) => new Date(a.date).getTime() - new Date(b.date).getTime())
                    })()} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                      <CartesianGrid strokeDasharray="3 3" stroke={chartGridColor} vertical={false} />
                      <XAxis dataKey="date" tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                      <YAxis width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                      <RechartsTooltip 
                        formatter={(value: number) => [`${value} 次`, '次数']}
                        contentStyle={{ 
                          backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                          borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                          color: isDarkMode ? '#F9FAFB' : '#111827' 
                        }}
                        itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                      />
                      <Line type="monotone" dataKey="count" stroke="#60A5FA" strokeWidth={3} dot={{ r: 4 }} activeDot={{ r: 6 }} />
                    </LineChart>
                  ) : spendFreqChartType === 'bar' ? (
                    <BarChart data={Object.entries(categoryCountMap).map(([name, count]) => ({ name, count })).sort((a, b) => b.count - a.count).slice(0, 8)}>
                      <CartesianGrid strokeDasharray="3 3" stroke={chartGridColor} vertical={false} />
                      <XAxis dataKey="name" tick={{ fill: isDarkMode ? '#F9FAFB' : '#111827' }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                      <YAxis width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                      <RechartsTooltip 
                        formatter={(value: number) => [`${value} 次`, '次数']}
                        contentStyle={{ 
                          backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                          borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                          color: isDarkMode ? '#F9FAFB' : '#111827' 
                        }}
                        itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                      />
                      <Bar dataKey="count" fill="#60A5FA" radius={[6,6,0,0]} />
                    </BarChart>
                  ) : (
                    <PieChart>
                      <Pie
                        data={Object.entries(categoryCountMap).map(([name, count]) => ({ name, value: count }))}
                        cx="50%"
                        cy="50%"
                        innerRadius={60}
                        outerRadius={100}
                        paddingAngle={4}
                        dataKey="value"
                      >
                        {Object.entries(categoryCountMap).map((_, index) => (
                          <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} stroke={isDarkMode ? '#1F2937' : '#fff'} />
                        ))}
                      </Pie>
                      <RechartsTooltip 
                        formatter={(value: number) => [`${value} 次`, '次数']}
                        contentStyle={{ 
                          backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                          borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                          color: isDarkMode ? '#F9FAFB' : '#111827' 
                        }}
                        itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                      />
                      <Legend verticalAlign="bottom" height={36} wrapperStyle={{ color: isDarkMode ? '#9CA3AF' : '#4B5563' }} />
                    </PieChart>
                  )}
                </ResponsiveContainer>
              </div>
            </motion.div>
          )}

          {activeTab === 'income' && (
            <motion.div
              key="income"
              initial={{ opacity: 0, x: 16 }}
              animate={{ opacity: 1, x: 0 }}
              exit={{ opacity: 0, x: -12 }}
              transition={{ duration: 0.22, delay: 0.04 }}
              className="bg-white dark:bg-gray-800 p-6 rounded-lg shadow dark:shadow-none dark:border dark:border-gray-700 transition-colors"
            >
              <div className="flex flex-col sm:flex-row justify-between items-center mb-6">
                <h3 className="text-lg font-medium text-gray-900 dark:text-white">收入分析</h3>
                <div className="mt-2 sm:mt-0 flex items-center space-x-2">
                  <Settings className="w-4 h-4 text-gray-400" />
                  <select
                    value={incomeChartType}
                    onChange={(e) => setIncomeChartType(e.target.value as any)}
                    className="block w-full pl-3 pr-10 py-1.5 text-sm border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-800 text-gray-900 dark:text-white focus:outline-none focus:ring-primary-500 focus:border-primary-500 rounded-md"
                  >
                    <option value="bar">柱状趋势</option>
                    <option value="line">折线趋势</option>
                    <option value="pie">饼图占比</option>
                  </select>
                </div>
              </div>
              <div className="h-96">
                {incomeData.length > 0 ? (
                  <ResponsiveContainer width="100%" height="100%">
                    {incomeChartType === 'pie' ? (
                        <PieChart>
                           <Pie
                             data={incomeData} // 注意：这里其实应该按类别聚合，但目前先按日期演示，或之后优化为类别
                             cx="50%"
                             cy="50%"
                             innerRadius={60}
                             outerRadius={100}
                             paddingAngle={5}
                             dataKey="amount"
                             nameKey="date"
                           >
                             {incomeData.map((_, index) => (
                               <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} stroke={isDarkMode ? '#1F2937' : '#fff'} />
                             ))}
                           </Pie>
                           <RechartsTooltip 
                             formatter={(value: number) => `¥${value.toFixed(2)}`}
                             contentStyle={{ 
                               backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                               borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                               color: isDarkMode ? '#F9FAFB' : '#111827' 
                             }}
                             itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                           />
                           <Legend wrapperStyle={{ color: isDarkMode ? '#9CA3AF' : '#4B5563' }} />
                        </PieChart>
                      ) : incomeChartType === 'line' ? (
                        <LineChart data={incomeData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                          <CartesianGrid strokeDasharray="3 3" stroke={chartGridColor} vertical={false} />
                          <XAxis dataKey="date" tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          <YAxis width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          <RechartsTooltip 
                             formatter={(value: number) => `¥${value.toFixed(2)}`}
                             contentStyle={{ 
                               backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                               borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                               color: isDarkMode ? '#F9FAFB' : '#111827' 
                             }}
                             itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                           />
                          <Line type="monotone" dataKey="amount" stroke="#10B981" strokeWidth={3} activeDot={{ r: 8 }} />
                        </LineChart>
                      ) : (
                        <BarChart data={incomeData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                          <CartesianGrid strokeDasharray="3 3" stroke={chartGridColor} vertical={false} />
                          <XAxis dataKey="date" tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          <YAxis width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          <RechartsTooltip 
                             formatter={(value: number) => `¥${value.toFixed(2)}`}
                             contentStyle={{ 
                               backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                               borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                               color: isDarkMode ? '#F9FAFB' : '#111827' 
                             }}
                             itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                           />
                          <Bar dataKey="amount" fill="#10B981" radius={[4, 4, 0, 0]} />
                        </BarChart>
                      )}
                  </ResponsiveContainer>
                ) : (
                  <div className="h-full flex flex-col items-center justify-center text-gray-400 dark:text-gray-500">
                    <div className="bg-gray-50 dark:bg-gray-700/50 p-4 rounded-full mb-3">
                      <Inbox className="w-8 h-8 opacity-50" />
                    </div>
                    <p className="text-sm font-medium">暂无收入数据</p>
                    <p className="text-xs text-gray-400 dark:text-gray-500 mt-1">请尝试调整时间范围或添加记录</p>
                  </div>
                )}
              </div>
            </motion.div>
          )}

          {activeTab === 'comparison' && (
            <motion.div
              key="comparison"
              initial={{ opacity: 0, x: 16 }}
              animate={{ opacity: 1, x: 0 }}
              exit={{ opacity: 0, x: -12 }}
              transition={{ duration: 0.22, delay: 0.04 }}
              className="bg-white dark:bg-gray-800 p-6 rounded-lg shadow dark:shadow-none dark:border dark:border-gray-700 transition-colors"
            >
              <div className="flex flex-col sm:flex-row justify-between items-center mb-6">
                <h3 className="text-lg font-medium text-gray-900 dark:text-white">收支对比与结余</h3>
                <div className="mt-2 sm:mt-0 flex items-center space-x-2">
                  <Settings className="w-4 h-4 text-gray-400" />
                  <select
                    value={comparisonChartType}
                    onChange={(e) => setComparisonChartType(e.target.value as any)}
                    className="block w-full pl-3 pr-10 py-1.5 text-sm border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-800 text-gray-900 dark:text-white focus:outline-none focus:ring-primary-500 focus:border-primary-500 rounded-md"
                  >
                    <option value="bidirectional">收支双向图</option>
                    <option value="net-balance">净结余趋势</option>
                  </select>
                </div>
              </div>
              <div className="h-96">
                {comparisonData.length > 0 ? (
                  <ResponsiveContainer width="100%" height="100%">
                    {comparisonChartType === 'net-balance' ? (
                      <ComposedChart data={comparisonData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                        <CartesianGrid strokeDasharray="3 3" stroke={chartGridColor} vertical={false} />
                        <XAxis dataKey="date" tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                        <YAxis width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                        <RechartsTooltip 
                          formatter={(value: number) => `¥${value.toFixed(2)}`}
                          contentStyle={{ 
                            backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                            borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                            color: isDarkMode ? '#F9FAFB' : '#111827' 
                          }}
                          itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                        />
                        <Legend wrapperStyle={{ color: isDarkMode ? '#9CA3AF' : '#4B5563' }} />
                        <ReferenceLine y={0} stroke={isDarkMode ? '#4B5563' : '#000'} />
                        <Line type="monotone" dataKey="net" name="净结余" stroke={themeColors[themeColor][600]} strokeWidth={3} dot={{ r: 4 }} />
                        <Bar dataKey="visualIncome" name="收入" fill="#10B981" barSize={20} fillOpacity={0.3} />
                        <Bar dataKey="visualExpense" name="支出" fill="#EF4444" barSize={20} fillOpacity={0.3} />
                      </ComposedChart>
                    ) : (
                      <BarChart 
                        data={comparisonData} 
                        stackOffset="sign"
                        margin={{ top: 10, right: 10, left: 0, bottom: 0 }}
                      >
                        <CartesianGrid strokeDasharray="3 3" stroke={chartGridColor} vertical={false} />
                        <XAxis dataKey="date" tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                        <YAxis width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                        <RechartsTooltip 
                          formatter={(value: number, name: string) => [
                            `¥${Math.abs(value).toFixed(2)}`, 
                            name
                          ]}
                          contentStyle={{ 
                            backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                            borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                            color: isDarkMode ? '#F9FAFB' : '#111827' 
                          }}
                          itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                        />
                        <Legend wrapperStyle={{ color: isDarkMode ? '#9CA3AF' : '#4B5563' }} />
                        <ReferenceLine y={0} stroke={isDarkMode ? '#4B5563' : '#000'} />
                        <Bar dataKey="visualExpense" name="支出" fill="#EF4444" stackId="stack" />
                        <Bar dataKey="visualIncome" name="收入" fill="#10B981" stackId="stack" />
                      </BarChart>
                    )}
                  </ResponsiveContainer>
                ) : (
                  <div className="h-full flex flex-col items-center justify-center text-gray-400 dark:text-gray-500">
                    <div className="bg-gray-50 dark:bg-gray-700/50 p-4 rounded-full mb-3">
                      <Inbox className="w-8 h-8 opacity-50" />
                    </div>
                    <p className="text-sm font-medium">暂无收支对比数据</p>
                    <p className="text-xs text-gray-400 dark:text-gray-500 mt-1">请尝试调整时间范围或添加记录</p>
                  </div>
                )}
              </div>
            </motion.div>
          )}

          {activeTab === 'budget' && (
            <motion.div
              key="budget"
              initial={{ opacity: 0, x: 16 }}
              animate={{ opacity: 1, x: 0 }}
              exit={{ opacity: 0, x: -12 }}
              transition={{ duration: 0.22, delay: 0.04 }}
              className="bg-white dark:bg-gray-800 p-6 rounded-lg shadow dark:shadow-none dark:border dark:border-gray-700 transition-colors"
            >
              <div className="flex flex-col sm:flex-row justify-between items-center mb-6">
                <h3 className="text-lg font-medium text-gray-900 dark:text-white">预算 vs 实际支出</h3>
                <div className="mt-2 sm:mt-0 flex items-center space-x-2">
                  <Settings className="w-4 h-4 text-gray-400" />
                  <select
                    value={budgetChartType}
                    onChange={(e) => setBudgetChartType(e.target.value as any)}
                    className="block w-full pl-3 pr-10 py-1.5 text-sm border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-800 text-gray-900 dark:text-white focus:outline-none focus:ring-primary-500 focus:border-primary-500 rounded-md"
                  >
                    <option value="bar-horizontal">横向柱状图</option>
                    <option value="bar-vertical">纵向柱状图</option>
                    <option value="line">折线图</option>
                  </select>
                </div>
              </div>
              <div className="h-96">
                {budgetPerformanceData.length > 0 ? (
                  <ResponsiveContainer width="100%" height="100%">
                    {budgetChartType === 'line' ? (
                      <LineChart
                        data={budgetPerformanceData}
                        margin={{ top: 10, right: 10, left: 0, bottom: 0 }}
                      >
                        <CartesianGrid strokeDasharray="3 3" stroke={chartGridColor} vertical={false} />
                        <XAxis dataKey="name" interval={0} tick={{ fontSize: 10, fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                        <YAxis width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                        <RechartsTooltip 
                          formatter={(value: number) => `¥${value.toFixed(2)}`}
                          contentStyle={{ 
                            backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                            borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                            color: isDarkMode ? '#F9FAFB' : '#111827' 
                          }}
                          itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                        />
                        <Legend wrapperStyle={{ color: isDarkMode ? '#9CA3AF' : '#4B5563' }} />
                        <Line type="monotone" dataKey="预算" stroke={themeColors[themeColor][500]} strokeWidth={2} activeDot={{ r: 8 }} />
                        <Line type="monotone" dataKey="支出" stroke="#EF4444" strokeWidth={2} activeDot={{ r: 8 }} />
                      </LineChart>
                    ) : (
                      <BarChart
                        layout={budgetChartType === 'bar-horizontal' ? 'vertical' : 'horizontal'}
                        data={budgetPerformanceData}
                        margin={{ top: 10, right: 10, left: 0, bottom: 0 }}
                      >
                        <CartesianGrid strokeDasharray="3 3" horizontal={budgetChartType === 'bar-vertical'} vertical={budgetChartType === 'bar-horizontal'} stroke={chartGridColor} />
                        {budgetChartType === 'bar-horizontal' ? (
                          <>
                            <XAxis type="number" tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                            <YAxis dataKey="name" type="category" width={80} tick={{ fontSize: 10, fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          </>
                        ) : (
                          <>
                            <XAxis dataKey="name" interval={0} tick={{ fontSize: 10, fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                            <YAxis type="number" width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          </>
                        )}
                        <RechartsTooltip 
                          formatter={(value: number) => `¥${value.toFixed(2)}`}
                          contentStyle={{ 
                            backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                            borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                            color: isDarkMode ? '#F9FAFB' : '#111827' 
                          }}
                          itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                        />
                        <Legend wrapperStyle={{ color: isDarkMode ? '#9CA3AF' : '#4B5563' }} />
                        <Bar dataKey="预算" fill={themeColors[themeColor][500]} radius={budgetChartType === 'bar-horizontal' ? [0, 4, 4, 0] : [4, 4, 0, 0]} />
                        <Bar dataKey="支出" fill="#EF4444" radius={budgetChartType === 'bar-horizontal' ? [0, 4, 4, 0] : [4, 4, 0, 0]} />
                      </BarChart>
                    )}
                  </ResponsiveContainer>
                ) : (
                  <div className="h-full flex flex-col items-center justify-center text-gray-400 dark:text-gray-500">
                    <div className="bg-gray-50 dark:bg-gray-700/50 p-4 rounded-full mb-3">
                      <Inbox className="w-8 h-8 opacity-50" />
                    </div>
                    <p className="text-sm font-medium">暂无预算数据</p>
                    <p className="text-xs text-gray-400 dark:text-gray-500 mt-1">请前往预算页面添加预算</p>
                  </div>
                )}
              </div>
            </motion.div>
          )}

          {activeTab === 'spending' && (
            <motion.div
              key="spending"
              initial={{ opacity: 0, x: 20 }}
              animate={{ opacity: 1, x: 0 }}
              exit={{ opacity: 0, x: -20 }}
              transition={{ duration: 0.3 }}
              className="bg-white dark:bg-gray-800 p-6 rounded-lg shadow dark:shadow-none dark:border dark:border-gray-700"
            >
              <div className="flex flex-col sm:flex-row justify-between items-center mb-6">
                <h3 className="text-lg font-medium text-gray-900 dark:text-white">每日支出趋势</h3>
                <div className="mt-2 sm:mt-0 flex items-center space-x-2">
                  <Settings className="w-4 h-4 text-gray-400" />
                  <select
                    value={trendChartType}
                    onChange={(e) => setTrendChartType(e.target.value as any)}
                    className="block w-full pl-3 pr-10 py-1.5 text-sm border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-800 text-gray-900 dark:text-white focus:outline-none focus:ring-primary-500 focus:border-primary-500 rounded-md"
                  >
                    <option value="area-horizontal">横向面积图</option>
                    <option value="area-vertical">纵向面积图</option>
                    <option value="bar-horizontal">横向柱状图</option>
                    <option value="bar-vertical">纵向柱状图</option>
                    <option value="line">折线图</option>
                  </select>
                </div>
              </div>
              <div className="h-96">
                {trendData.length > 0 ? (
                  <ResponsiveContainer width="100%" height="100%">
                    {trendChartType === 'line' ? (
                      <LineChart
                        data={trendData}
                        margin={{ top: 10, right: 10, left: 0, bottom: 0 }}
                      >
                        <CartesianGrid strokeDasharray="3 3" stroke={chartGridColor} vertical={false} />
                        <XAxis dataKey="date" tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                        <YAxis width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                        <RechartsTooltip 
                          formatter={(value: number) => `¥${value.toFixed(2)}`}
                          contentStyle={{ 
                            backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                            borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                            color: isDarkMode ? '#F9FAFB' : '#111827' 
                          }}
                          itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                        />
                        <Line type="monotone" dataKey="amount" stroke={themeColors[themeColor][500]} strokeWidth={3} dot={{ r: 4 }} activeDot={{ r: 8 }} />
                      </LineChart>
                    ) : trendChartType.startsWith('bar') ? (
                      <BarChart
                        layout={trendChartType === 'bar-horizontal' ? 'vertical' : 'horizontal'}
                        data={trendData}
                        margin={{ top: 10, right: 10, left: 0, bottom: 0 }}
                      >
                        <CartesianGrid strokeDasharray="3 3" horizontal={trendChartType === 'bar-vertical'} vertical={trendChartType === 'bar-horizontal'} stroke={chartGridColor} />
                        {trendChartType === 'bar-horizontal' ? (
                          <>
                            <XAxis type="number" tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                            <YAxis dataKey="date" type="category" width={50} tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fontSize: 10, fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          </>
                        ) : (
                          <>
                            <XAxis dataKey="date" tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                            <YAxis type="number" width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          </>
                        )}
                        <RechartsTooltip 
                          formatter={(value: number) => `¥${value.toFixed(2)}`}
                          contentStyle={{ 
                            backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                            borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                            color: isDarkMode ? '#F9FAFB' : '#111827' 
                          }}
                          itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                        />
                        <Bar dataKey="amount" fill={themeColors[themeColor][500]} radius={trendChartType === 'bar-horizontal' ? [0, 4, 4, 0] : [4, 4, 0, 0]} />
                      </BarChart>
                    ) : (
                      <AreaChart
                        layout={trendChartType === 'area-horizontal' ? 'vertical' : 'horizontal'}
                        data={trendData}
                        margin={{ top: 10, right: 10, left: 0, bottom: 0 }}
                      >
                        <defs>
                          <linearGradient id="colorAmount" x1="0" y1="0" x2="1" y2="0">
                            <stop offset="5%" stopColor={themeColors[themeColor][500]} stopOpacity={0.8}/>
                            <stop offset="95%" stopColor={themeColors[themeColor][500]} stopOpacity={0}/>
                          </linearGradient>
                          <linearGradient id="colorAmountVertical" x1="0" y1="0" x2="0" y2="1">
                            <stop offset="5%" stopColor={themeColors[themeColor][500]} stopOpacity={0.8}/>
                            <stop offset="95%" stopColor={themeColors[themeColor][500]} stopOpacity={0}/>
                          </linearGradient>
                        </defs>
                        <CartesianGrid strokeDasharray="3 3" horizontal={trendChartType === 'area-vertical'} vertical={trendChartType === 'area-horizontal'} stroke={chartGridColor} />
                        {trendChartType === 'area-horizontal' ? (
                          <>
                            <XAxis type="number" tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                            <YAxis dataKey="date" type="category" width={50} tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fontSize: 10, fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          </>
                        ) : (
                          <>
                            <XAxis dataKey="date" tickFormatter={(val) => val.split('-').slice(1).join('-')} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                            <YAxis type="number" width={35} tick={{ fill: chartTextColor }} axisLine={{ stroke: chartGridColor }} tickLine={{ stroke: chartGridColor }} />
                          </>
                        )}
                        <RechartsTooltip 
                          formatter={(value: number) => `¥${value.toFixed(2)}`}
                          contentStyle={{ 
                            backgroundColor: isDarkMode ? '#1F2937' : '#fff', 
                            borderColor: isDarkMode ? '#374151' : '#e5e7eb', 
                            color: isDarkMode ? '#F9FAFB' : '#111827' 
                          }}
                          itemStyle={{ color: isDarkMode ? '#F9FAFB' : '#111827' }}
                        />
                        <Area 
                          type="monotone" 
                          dataKey="amount" 
                          stroke={themeColors[themeColor][500]} 
                          fillOpacity={1} 
                          fill={trendChartType === 'area-horizontal' ? "url(#colorAmount)" : "url(#colorAmountVertical)"} 
                        />
                      </AreaChart>
                    )}
                  </ResponsiveContainer>
                ) : (
                  <div className="h-full flex flex-col items-center justify-center text-gray-400 dark:text-gray-500">
                    <div className="bg-gray-50 dark:bg-gray-700/50 p-4 rounded-full mb-3">
                      <Inbox className="w-8 h-8 opacity-50" />
                    </div>
                    <p className="text-sm font-medium">暂无支出数据</p>
                    <p className="text-xs text-gray-400 dark:text-gray-500 mt-1">请尝试调整时间范围或添加记录</p>
                  </div>
                )}
              </div>
            </motion.div>
          )}
        </AnimatePresence>
      </motion.div>
    </div>
  )
}
