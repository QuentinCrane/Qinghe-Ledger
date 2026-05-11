import { useState, useEffect } from 'react'
import { createPortal } from 'react-dom'
import { useParams, useNavigate } from 'react-router-dom'
import { supabase, isSupabaseConfigured } from '../lib/supabase'
import { useBudgetStore, Budget, BudgetItem } from '../stores/budgets'
import { useWalletStore } from '../stores/wallets'
import { useExpenseStore } from '../stores/expenses'
import { useCategoryStore } from '../stores/categories'
import { Plus, Edit, Trash2, TrendingUp, DollarSign, Calendar, ArrowLeft, PieChart as PieChartIcon, Activity, X, Calculator, CheckCircle2, CheckCircle } from 'lucide-react'
import { PieChart, Pie, Cell, ResponsiveContainer, Tooltip, Legend, AreaChart, Area, XAxis, YAxis, CartesianGrid } from 'recharts'
import PageTransition from '../components/PageTransition'
import ProgressBar from '../components/ProgressBar'
import CountUp from '../components/CountUp'
import { motion, AnimatePresence } from 'framer-motion'
import { format, startOfMonth, endOfMonth, endOfYear, eachDayOfInterval, isSameDay, getDay, differenceInCalendarDays, parseISO } from 'date-fns'
import { zhCN } from 'date-fns/locale'
import { soundManager } from '../utils/sound'
import { calculateBudgetSpent, calculateItemSpent } from '../utils/budgetUtils'
import BudgetItemDetailModal from '../components/BudgetItemDetailModal'

export default function BudgetDetail() {
  const { id } = useParams<{ id: string }>()
  const navigate = useNavigate()
  const { budgets, currentBudget, setCurrentBudget, budgetItems, setBudgetItems, addBudgetItem } = useBudgetStore()
  const { expenses } = useExpenseStore()
  const { categories } = useCategoryStore()
  
  // Strict Isolation: Filter items that belong ONLY to this budget
  const currentBudgetItems = budgetItems.filter(item => item.budget_id === id)

  const [showModal, setShowModal] = useState(false)
  const [editingItem, setEditingItem] = useState<BudgetItem | null>(null)
  const [detailItem, setDetailItem] = useState<BudgetItem | null>(null)
  
  // Calculation Mode State
  const [calcMode, setCalcMode] = useState<'manual' | 'formula' | 'calendar'>('manual')
  const [formulaParams, setFormulaParams] = useState({ days: 1, daily_cost: 0 })
  const [allocations, setAllocations] = useState<{date: string, amount: number}[]>([])
  const [selectedDates, setSelectedDates] = useState<string[]>([])
  const [batchAmount, setBatchAmount] = useState<string>('')

  const [formData, setFormData] = useState({
    name: '',
    budget_amount: 0,
    category: 'other',
    icon: '💡',
    color: '#10B981'
  })
  const [selectedCategory, setSelectedCategory] = useState('all')
  const [expensesTrend, setExpensesTrend] = useState<any[]>([])

  // const CATEGORIES = [ ... ] - Replaced by useCategoryStore

  const getCategory = (name: string) => {
    const n = name.toLowerCase()
    // Simple heuristic - can be improved or removed if we rely on user selection
    if (/(餐|饭|食|饮|food)/.test(n)) return 'food'
    if (/(交通|车|出行|transport)/.test(n)) return 'transport'
    if (/(娱乐|电影|观影|game|movie)/.test(n)) return 'entertainment'
    if (/(住宿|房|住|hotel)/.test(n)) return 'housing'
    if (/(购物|买|商店|shop)/.test(n)) return 'shopping'
    if (/(教育|书|学习)/.test(n)) return 'education'
    if (/(医疗|药)/.test(n)) return 'medical'
    return 'other'
  }

  const COLORS = ['#10B981', '#3B82F6', '#8B5CF6', '#F59E0B', '#EF4444', '#06B6D4', '#84CC16', '#F97316']
  const getEmoji = (categoryId: string) => {
    const category = categories.find(c => c.id === categoryId)
    return category ? category.icon : '💡'
  }

  useEffect(() => {
    if (id) {
      loadBudgetDetail(id)
    }
  }, [id])

  const loadBudgetDetail = async (budgetId: string) => {
    if (!isSupabaseConfigured) {
      const budget = budgets.find(b => b.id === budgetId) || null
      setCurrentBudget(budget as any)

      // Calculate trend for local mode
      const currentItems = budgetItems.filter(i => i.budget_id === budgetId)
      // REMOVED: setBudgetItems(relatedItems) - this was causing data loss by overwriting the global store with a filtered subset.
      // In local mode, we rely on the global store containing all items.

      // Calculate Trend
      const itemIds = currentItems.map(i => i.id)
      const sevenDaysAgo = new Date()
      sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 6)
      sevenDaysAgo.setHours(0, 0, 0, 0)

      const trendMap = new Map<string, number>()
      for(let i=0; i<7; i++) {
          const d = new Date()
          d.setDate(d.getDate() - (6 - i))
          const dateStr = d.toLocaleDateString('zh-CN', { month: 'numeric', day: 'numeric' })
          trendMap.set(dateStr, 0)
      }

      expenses.forEach(e => {
        if (itemIds.includes(e.budget_item_id)) {
           const d = new Date(e.expense_date)
           if (d >= sevenDaysAgo) {
             const dateStr = d.toLocaleDateString('zh-CN', { month: 'numeric', day: 'numeric' })
             if (trendMap.has(dateStr)) {
               trendMap.set(dateStr, (trendMap.get(dateStr) || 0) + e.amount)
             }
           }
        }
      })

      const trend = Array.from(trendMap.entries()).map(([date, amount]) => ({ date, amount }))
      setExpensesTrend(trend)
      return
    }
    try {
      // 获取预算信息
      const budget = budgets.find(b => b.id === budgetId)
      if (!budget) {
        const { data: budgetData } = await supabase
          .from('budgets')
          .select('*')
          .eq('id', budgetId)
          .single()
        
        if (budgetData) {
          setCurrentBudget(budgetData)
        }
      } else {
        setCurrentBudget(budget)
      }

      // 获取预算小项
      const { data: itemsData } = await supabase
        .from('budget_items')
        .select('*')
        .eq('budget_id', budgetId)
        .order('created_at', { ascending: false })

      if (itemsData) {
        setBudgetItems(itemsData)
        
        // Fetch real expenses for trend
        const itemIds = itemsData.map(item => item.id)
        if (itemIds.length > 0) {
          const sevenDaysAgo = new Date()
          sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 6)
          sevenDaysAgo.setHours(0, 0, 0, 0)
          
          const { data: expensesData } = await supabase
            .from('expenses')
            .select('amount, expense_date')
            .in('budget_item_id', itemIds)
            .gte('expense_date', sevenDaysAgo.toISOString())
          
          // Process data into trend format
          const trendMap = new Map<string, number>()
          // Initialize last 7 days with 0
          for(let i=0; i<7; i++) {
              const d = new Date()
              d.setDate(d.getDate() - (6 - i))
              const dateStr = d.toLocaleDateString('zh-CN', { month: 'numeric', day: 'numeric' })
              trendMap.set(dateStr, 0)
          }
          
          if (expensesData) {
            expensesData.forEach(e => {
                const d = new Date(e.expense_date)
                const dateStr = d.toLocaleDateString('zh-CN', { month: 'numeric', day: 'numeric' })
                // Only add if it matches one of our labels (handles timezone edge cases simply)
                // Or just use the map key directly if we trust locale consistency
                if (trendMap.has(dateStr)) {
                    trendMap.set(dateStr, (trendMap.get(dateStr) || 0) + e.amount)
                } else {
                    // Try to match by day/month manually if string differs slightly or just ignore
                    // Ideally we normalize dates better, but for this demo this is likely sufficient
                }
            })
          }
          
          const trend = Array.from(trendMap.entries()).map(([date, amount]) => ({ date, amount }))
          setExpensesTrend(trend)
        } else {
            // Fallback if no items: Empty trend with zeros
            const trend = Array.from({ length: 7 }, (_, i) => {
              const date = new Date()
              date.setDate(date.getDate() - (6 - i))
              return {
                date: date.toLocaleDateString('zh-CN', { month: 'numeric', day: 'numeric' }),
                amount: 0
              }
            })
            setExpensesTrend(trend)
        }
      }
    } catch (error) {
      console.error('加载预算详情失败:', error)
    }
  }

  const handleDelete = async (itemId: string) => {
    if (!window.confirm('确定要删除这个预算项吗？')) return

    if (!isSupabaseConfigured) {
      setBudgetItems(budgetItems.filter(i => i.id !== itemId))
      soundManager.playDelete()
      return
    }

    try {
      const { error } = await supabase
        .from('budget_items')
        .delete()
        .eq('id', itemId)
      
      if (error) throw error
      
      setBudgetItems(budgetItems.filter(i => i.id !== itemId))
      soundManager.playDelete()
    } catch (error) {
      console.error('删除失败:', error)
    }
  }

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    
    if (!id) return
    
    const itemData = {
      ...formData,
      calculation_type: calcMode,
      formula_params: calcMode === 'formula' ? formulaParams : undefined,
      allocations: calcMode === 'calendar' ? allocations : undefined
    }

    if (!isSupabaseConfigured) {
      if (editingItem) {
        setBudgetItems(budgetItems.map(b => b.id === editingItem.id ? { ...editingItem, ...itemData } as any : b))
      } else {
        const newItem: BudgetItem = {
          id: `local-${Date.now()}`,
          budget_id: id,
          spent_amount: 0,
          created_at: new Date().toISOString(),
          ...itemData
        }
        addBudgetItem(newItem)
      }
      soundManager.playSuccess()
      resetForm()
      return
    }

    try {
      // Supabase implementation omitted for brevity as requested to prioritize local features first
      // But preserving structure for future
      // Note: Supabase schema might need updates to store these new JSON fields
      // For now assuming local storage or that we don't need to persist complex fields to Supabase yet
      if (editingItem) {
         // Update logic
      } else {
         // Insert logic
      }
      // Fallback to local update for immediate feedback
      if (editingItem) {
        setBudgetItems(budgetItems.map(b => b.id === editingItem.id ? { ...editingItem, ...itemData } as any : b))
      } else {
         const newItem: BudgetItem = {
          id: `local-${Date.now()}`,
          budget_id: id,
          spent_amount: 0,
          created_at: new Date().toISOString(),
          ...itemData
        }
        addBudgetItem(newItem)
      }
      soundManager.playSuccess()
      resetForm()
    } catch (error) {
      console.error('保存预算小项失败:', error)
    }
  }

  const handleEdit = (item: BudgetItem) => {
    setEditingItem(item)
    setFormData({
      name: item.name,
      budget_amount: item.budget_amount,
      category: item.category || getCategory(item.name),
      icon: item.icon || getEmoji(item.category || getCategory(item.name)),
      color: item.color || '#10B981'
    })
    
    if (item.calculation_type) {
      setCalcMode(item.calculation_type)
      if (item.formula_params) setFormulaParams(item.formula_params)
      if (item.allocations) setAllocations(item.allocations)
    } else {
      setCalcMode('manual')
    }
    
    setShowModal(true)
  }

  const resetForm = () => {
    setFormData({ name: '', budget_amount: 0, category: 'other', icon: '💡', color: '#10B981' })
    setEditingItem(null)
    setCalcMode('manual')
    setFormulaParams({ days: 1, daily_cost: 0 })
    setAllocations([])
    setSelectedDates([])
    setBatchAmount('')
    setShowModal(false)
  }

  // Formula Logic
  useEffect(() => {
    if (calcMode === 'formula') {
      const total = formulaParams.days * formulaParams.daily_cost
      setFormData(prev => ({ ...prev, budget_amount: total }))
    }
  }, [formulaParams, calcMode])

  // Calendar Logic
  useEffect(() => {
    if (calcMode === 'calendar') {
      const total = allocations.reduce((sum, item) => sum + item.amount, 0)
      setFormData(prev => ({ ...prev, budget_amount: total }))
    }
  }, [allocations, calcMode])

  const toggleDate = (dateStr: string) => {
    setSelectedDates(prev => {
      if (prev.includes(dateStr)) return prev.filter(d => d !== dateStr)
      return [...prev, dateStr]
    })
  }

  const applyBatchAmount = () => {
    const amount = parseFloat(batchAmount)
    if (isNaN(amount)) return

    setAllocations(prev => {
      const newAllocations = [...prev]
      selectedDates.forEach(date => {
        const index = newAllocations.findIndex(a => a.date === date)
        if (index >= 0) {
          if (amount === 0) newAllocations.splice(index, 1)
          else newAllocations[index].amount = amount
        } else if (amount > 0) {
          newAllocations.push({ date, amount })
        }
      })
      return newAllocations
    })
    setSelectedDates([])
    setBatchAmount('')
  }

  const selectMonthDays = () => {
    const start = startOfMonth(new Date())
    const end = endOfMonth(new Date())
    const days = eachDayOfInterval({ start, end }).map(d => format(d, 'yyyy-MM-dd'))
    setSelectedDates(days)
  }

  if (!currentBudget) {
    return (
      <div className="flex items-center justify-center h-screen">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-green-600"></div>
      </div>
    )
  }

  // Calculate stats
  const totalBudgeted = currentBudgetItems.reduce((sum, item) => sum + item.budget_amount, 0)
  const totalSpent = calculateBudgetSpent(currentBudget, currentBudgetItems, expenses)
  const remaining = totalBudgeted - totalSpent
  const today = new Date()
  let remainingDays = 0
  if (currentBudget.period === 'monthly') {
    remainingDays = differenceInCalendarDays(endOfMonth(today), today) + 1
  } else if (currentBudget.period === 'yearly') {
    remainingDays = differenceInCalendarDays(endOfYear(today), today) + 1
  } else if (currentBudget.period === 'custom' && currentBudget.start_date && currentBudget.end_date) {
    const start = parseISO(currentBudget.start_date)
    const end = parseISO(currentBudget.end_date)
    const from = today < start ? start : today
    remainingDays = from > end ? 0 : (differenceInCalendarDays(end, from) + 1)
  } else {
    remainingDays = Math.max(differenceInCalendarDays(endOfMonth(today), today) + 1, 0)
  }
  const dailyBudget = remainingDays > 0 ? remaining / remainingDays : 0

  const filteredItems = currentBudgetItems.filter(item => {
    if (selectedCategory === 'all') return true
    const category = item.category || getCategory(item.name)
    return category === selectedCategory
  })

  return (
    <PageTransition className="space-y-8 pb-24">
      {/* Header with Layout Transition */}
      <motion.div 
        layoutId={`budget-card-${id}`}
        className="bg-white dark:bg-gray-800 rounded-[2rem] p-8 shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/50 dark:border-gray-700 relative overflow-hidden will-change-transform"
      >
        <div className="flex items-center justify-between relative z-10">
          <div>
            <motion.button
              initial={{ opacity: 0, x: -20 }}
              animate={{ opacity: 1, x: 0 }}
              transition={{ delay: 0.2 }}
              onClick={() => navigate('/budgets')}
              className="mb-4 inline-flex items-center text-sm text-gray-500 dark:text-gray-400 hover:text-gray-900 dark:hover:text-gray-200 transition-colors"
            >
              <ArrowLeft className="w-4 h-4 mr-1" />
              返回列表
            </motion.button>
            <motion.h1 layoutId={`budget-title-${id}`} className="text-3xl font-bold text-gray-900 dark:text-white will-change-transform">{currentBudget.name}</motion.h1>
            <div className="flex items-center mt-2 space-x-4">
              <span className="inline-flex items-center px-3 py-1 rounded-full text-xs font-medium bg-green-100 text-green-800">
                <Calendar className="w-3 h-3 mr-1" />
                {currentBudget.period === 'monthly' ? '月度预算' : '年度预算'}
              </span>
              <span className="text-gray-500 text-sm">
                总预算：¥{totalBudgeted.toFixed(2)}
              </span>
            </div>
          </div>
          <div className="text-right flex flex-col items-end">
             <button
              onClick={() => navigate(`/budgets/${id}/settle`)}
              className="mb-2 px-4 py-1.5 bg-gray-900/5 hover:bg-gray-900/10 dark:bg-white/10 dark:hover:bg-white/20 text-gray-700 dark:text-gray-200 text-xs font-medium rounded-full transition-colors flex items-center"
            >
              <CheckCircle className="w-3.5 h-3.5 mr-1" />
              结算归档
            </button>
            <p className="text-sm text-gray-500 mb-1">已使用</p>
            <p className="text-4xl font-bold text-gray-900">
              <CountUp value={totalSpent} prefix="¥" />
            </p>
          </div>
        </div>
        
        {/* Decorative background */}
        <div className="absolute top-0 right-0 -mt-10 -mr-10 w-64 h-64 bg-green-50 rounded-full blur-[80px] opacity-60"></div>
        <div className="absolute bottom-0 left-0 -mb-10 -ml-10 w-64 h-64 bg-blue-50 rounded-full blur-[80px] opacity-60"></div>
      </motion.div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
        {[
          { title: '剩余预算', value: remaining, icon: DollarSign, color: 'bg-green-50 text-green-600', desc: remaining < 0 ? '已超支' : '保持良好' },
          { title: '每日建议', value: Math.max(dailyBudget, 0), icon: Calendar, color: 'bg-purple-50 text-purple-600', desc: `剩余 ${Math.max(remainingDays, 0)} 天` },
          { title: '预算执行率', value: totalBudgeted > 0 ? (totalSpent / totalBudgeted) * 100 : 0, suffix: '%', icon: Activity, color: 'bg-blue-50 text-blue-600', desc: '当前进度' }
        ].map((stat, index) => (
          <motion.div 
            key={stat.title}
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.1 * index + 0.2 }}
            whileHover={{ scale: 1.02, y: -4 }}
            className="bg-white/80 dark:bg-gray-800/80 backdrop-blur-md p-6 rounded-[1.5rem] shadow-lg shadow-gray-100/50 dark:shadow-none border border-white/60 dark:border-gray-700 will-change-transform"
          >
             <div className="flex items-center justify-between mb-4">
               <div className={`p-3 rounded-xl ${stat.color} dark:bg-opacity-20`}>
                 <stat.icon className="w-6 h-6" />
               </div>
             </div>
             <p className="text-sm font-medium text-gray-500 dark:text-gray-400">{stat.title}</p>
             <p className="text-2xl font-bold text-gray-900 dark:text-white mt-1">
               {stat.suffix ? (
                 <>
                   <CountUp value={stat.value} />
                   <span className="text-lg ml-1">{stat.suffix}</span>
                 </>
               ) : (
                 <CountUp value={stat.value} prefix="¥" />
               )}
             </p>
             <p className={`text-xs mt-2 font-medium ${stat.value < 0 && !stat.suffix ? 'text-red-500' : 'text-gray-400'}`}>
               {stat.desc}
             </p>
          </motion.div>
        ))}
      </div>

      {/* Charts Section */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        {/* Spending Trend Area Chart */}
        <motion.div 
          initial={{ opacity: 0, x: -20 }}
          animate={{ opacity: 1, x: 0 }}
          transition={{ delay: 0.4 }}
          className="lg:col-span-2 bg-white dark:bg-gray-800 p-5 sm:p-8 rounded-[1.5rem] sm:rounded-[2rem] shadow-xl shadow-gray-100/50 dark:shadow-none border border-gray-100 dark:border-gray-700 will-change-transform"
        >
          <div className="flex items-center justify-between mb-6">
            <h2 className="text-lg font-bold text-gray-900 dark:text-white flex items-center">
              <TrendingUp className="w-5 h-5 mr-2 text-green-500" />
              支出趋势
            </h2>
          </div>
          <div className="h-60 sm:h-72">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={expensesTrend}>
                <defs>
                  <linearGradient id="colorAmount" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#10B981" stopOpacity={0.3}/>
                    <stop offset="95%" stopColor="#10B981" stopOpacity={0}/>
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f0f0f0" />
                <XAxis dataKey="date" axisLine={false} tickLine={false} tick={{fill: '#9CA3AF', fontSize: 12}} />
                <YAxis axisLine={false} tickLine={false} tick={{fill: '#9CA3AF', fontSize: 12}} />
                <Tooltip 
                  contentStyle={{ borderRadius: '12px', border: 'none', boxShadow: '0 4px 6px -1px rgba(0, 0, 0, 0.1)' }}
                />
                <Area type="monotone" dataKey="amount" stroke="#10B981" strokeWidth={3} fillOpacity={1} fill="url(#colorAmount)" />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </motion.div>

        {/* Distribution Pie Chart */}
        <motion.div 
          initial={{ opacity: 0, x: 20 }}
          animate={{ opacity: 1, x: 0 }}
          transition={{ delay: 0.5 }}
          className="bg-white dark:bg-gray-800 p-5 sm:p-8 rounded-[1.5rem] sm:rounded-[2rem] shadow-xl shadow-gray-100/50 dark:shadow-none border border-gray-100 dark:border-gray-700 will-change-transform"
        >
          <h2 className="text-lg font-bold text-gray-900 dark:text-white mb-6 flex items-center">
            <PieChartIcon className="w-5 h-5 mr-2 text-blue-500" />
            支出分布
          </h2>
          <div className="h-60 sm:h-72">
            {currentBudgetItems.length > 0 ? (
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie
                    data={currentBudgetItems.map(item => ({ name: item.name, value: item.budget_amount }))}
                    cx="50%"
                    cy="50%"
                    innerRadius={60}
                    outerRadius={80}
                    paddingAngle={5}
                    dataKey="value"
                    stroke="none"
                  >
                    {currentBudgetItems.map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} />
                    ))}
                  </Pie>
                  <Tooltip 
                    formatter={(value: number) => `¥${value.toFixed(2)}`}
                    contentStyle={{ borderRadius: '12px', border: 'none', boxShadow: '0 4px 6px -1px rgba(0, 0, 0, 0.1)' }}
                  />
                  <Legend verticalAlign="bottom" height={36} iconType="circle" />
                </PieChart>
              </ResponsiveContainer>
            ) : (
              <div className="h-full flex items-center justify-center text-gray-400 text-sm">
                暂无数据
              </div>
            )}
          </div>
        </motion.div>
      </div>

      {/* Budget Items List */}
      <motion.div 
        initial={{ opacity: 0, y: 20 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ delay: 0.6 }}
        className="bg-white dark:bg-gray-800 rounded-[1.5rem] sm:rounded-[2rem] shadow-xl shadow-gray-100/50 dark:shadow-black/20 border border-gray-100 dark:border-gray-700 overflow-hidden will-change-transform"
      >
        <div className="p-5 sm:p-8 border-b border-gray-50 dark:border-gray-700 flex justify-between items-center bg-white/50 dark:bg-gray-800/50 backdrop-blur-sm">
          <div>
            <h2 className="text-lg sm:text-xl font-bold text-gray-900 dark:text-white">预算细项</h2>
            <p className="text-xs sm:text-sm text-gray-500 dark:text-gray-400 mt-1">管理您的具体预算分配</p>
          </div>
          <button
            onClick={() => setShowModal(true)}
            className="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-xl text-white bg-primary-600 hover:bg-primary-700 transition-all shadow-lg shadow-primary-200/50 dark:shadow-none"
          >
            <Plus className="h-4 w-4 mr-2" />
            添加项目
          </button>
        </div>
        
        <div className="px-8 py-4 border-b border-gray-50 dark:border-gray-700 overflow-x-auto no-scrollbar bg-gray-50/50 dark:bg-gray-900/50">
          <div className="flex space-x-2">
            <button
              onClick={() => setSelectedCategory('all')}
              className={`
                flex items-center px-4 py-2 rounded-xl text-sm font-medium whitespace-nowrap transition-all
                ${selectedCategory === 'all' 
                  ? 'bg-white dark:bg-gray-700 text-gray-900 dark:text-white shadow-md shadow-gray-100 dark:shadow-none' 
                  : 'bg-transparent text-gray-500 dark:text-gray-400 hover:bg-white/50 dark:hover:bg-gray-700/50 hover:text-gray-700 dark:hover:text-gray-200'}
              `}
            >
              <span className="mr-2">🔍</span>
              全部
            </button>
            {categories.filter(c => c.type === 'expense').map(cat => (
              <button
                key={cat.id}
                onClick={() => setSelectedCategory(cat.id)}
                className={`
                  flex items-center px-4 py-2 rounded-xl text-sm font-medium whitespace-nowrap transition-all
                  ${selectedCategory === cat.id 
                    ? 'bg-white dark:bg-gray-700 text-gray-900 dark:text-white shadow-md shadow-gray-100 dark:shadow-none' 
                    : 'bg-transparent text-gray-500 dark:text-gray-400 hover:bg-white/50 dark:hover:bg-gray-700/50 hover:text-gray-700 dark:hover:text-gray-200'}
                `}
              >
                <span className="mr-2">{cat.icon}</span>
                {cat.name}
              </button>
            ))}
          </div>
        </div>

        <div className="divide-y divide-gray-50 dark:divide-gray-700">
          <AnimatePresence mode="popLayout">
            {filteredItems.map((item) => {
               const itemSpent = calculateItemSpent(item, currentBudget, expenses)
              const percent = (itemSpent / item.budget_amount) * 100
              let color = '#10B981' // Green
               if (percent > 100) color = '#EF4444' // Red
               else if (percent > 80) color = '#F59E0B' // Orange

               return (
                <motion.div 
                  key={item.id}
                  layout
                  initial={{ opacity: 0, scale: 0.98 }}
                  animate={{ opacity: 1, scale: 1 }}
                  exit={{ opacity: 0, scale: 0.98 }}
                  onClick={() => setDetailItem(item)}
                  className="p-4 sm:p-6 hover:bg-gray-50 dark:hover:bg-gray-700/50 transition-colors group cursor-pointer will-change-transform"
                >
                  <div className="flex items-center justify-between mb-3">
                    <div className="flex items-center min-w-0">
                      <div 
                        className="w-10 h-10 sm:w-12 sm:h-12 rounded-2xl flex items-center justify-center text-xl sm:text-2xl mr-3 sm:mr-4 flex-shrink-0 transition-transform group-hover:scale-110 shadow-sm"
                        style={{ backgroundColor: item.color || '#F3F4F6' }}
                      >
                        <span className="drop-shadow-sm filter">{item.icon || getEmoji(item.category || getCategory(item.name))}</span>
                      </div>
                      <div className="min-w-0">
                        <h3 className="text-sm sm:text-base font-bold text-gray-900 dark:text-white truncate pr-2">{item.name}</h3>
                        <p className="text-xs text-gray-500 dark:text-gray-400 mt-0.5">预算 ¥{item.budget_amount.toFixed(0)}</p>
                      </div>
                    </div>
                    <div className="flex items-center space-x-1 sm:space-x-2 opacity-100 sm:opacity-0 sm:group-hover:opacity-100 transition-opacity flex-shrink-0">
                      <button onClick={(e) => { e.stopPropagation(); handleEdit(item) }} className="p-1.5 sm:p-2 text-gray-400 hover:text-primary-500 hover:bg-primary-50 dark:hover:bg-primary-900/30 rounded-lg transition-all">
                        <Edit className="w-4 h-4" />
                      </button>
                      <button onClick={(e) => { e.stopPropagation(); handleDelete(item.id) }} className="p-1.5 sm:p-2 text-gray-400 hover:text-red-500 hover:bg-red-50 dark:hover:bg-red-900/30 rounded-lg transition-all">
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </div>
                  </div>
                  
                  <div className="flex items-center justify-between text-xs font-medium text-gray-500 mb-2">
                    <span>已用: ¥{itemSpent.toFixed(2)}</span>
                    <span style={{ color }} className={`font-bold transition-all ${percent > 100 ? 'text-base sm:text-lg scale-110 origin-right' : ''}`}>
                      {percent.toFixed(0)}%
                    </span>
                  </div>
                  
                  <ProgressBar 
                    value={itemSpent} 
                    max={item.budget_amount} 
                    color={color} 
                    height={10} 
                  />
                </motion.div>
               )
            })}
          </AnimatePresence>
          
          {filteredItems.length === 0 && (
            <div className="p-20 text-center text-gray-400">
              <TrendingUp className="mx-auto h-16 w-16 mb-4 opacity-10" />
              <p className="text-lg">{currentBudgetItems.length === 0 ? '还没有设置预算项目' : '该分类下暂无预算项目'}</p>
              <p className="text-sm opacity-60 mt-2">点击右上角添加按钮开始规划</p>
            </div>
          )}
        </div>
      </motion.div>

      {/* Modal Portal */}
      {createPortal(
        <AnimatePresence>
          {showModal && (
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4 sm:p-6">
              <motion.div
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                onClick={resetForm}
                className="fixed inset-0 bg-black/30 backdrop-blur-sm"
              />
              
              <motion.div 
                initial={{ opacity: 0, scale: 0.95, y: 20 }}
                animate={{ opacity: 1, scale: 1, y: 0 }}
                exit={{ opacity: 0, scale: 0.95, y: 20 }}
                className="bg-white rounded-[2rem] shadow-2xl w-full max-w-lg relative z-10 overflow-hidden flex flex-col max-h-[90vh]"
              >
                <div className="p-6 sm:p-8 border-b border-gray-100 flex justify-between items-center bg-white sticky top-0 z-20">
                   <h3 className="text-xl sm:text-2xl font-bold text-gray-900">
                    {editingItem ? '编辑预算项目' : '添加预算项目'}
                  </h3>
                  <button onClick={resetForm} className="p-2 hover:bg-gray-100 rounded-full transition-colors">
                    <X className="w-6 h-6 text-gray-500" />
                  </button>
                </div>

                <div className="p-6 sm:p-8 overflow-y-auto custom-scrollbar flex-1">
                  <form id="budget-item-form" onSubmit={handleSubmit} className="space-y-6">
                    <div>
                      <label className="block text-sm font-medium text-gray-700 mb-1">项目名称</label>
                      <input
                        type="text"
                        required
                        className="block w-full border border-gray-200 rounded-xl shadow-sm py-3 px-4 focus:outline-none focus:ring-2 focus:ring-green-500 focus:border-transparent transition-all bg-gray-50 focus:bg-white"
                        placeholder="例如：餐饮美食"
                        value={formData.name}
                        onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                      />
                    </div>
                    
                    {/* Calculation Mode Switcher */}
                    <div className="bg-gray-50 p-1 rounded-xl flex space-x-1 mb-6 border border-gray-100">
                      {[
                        { id: 'manual', label: '直接输入', icon: DollarSign },
                        { id: 'formula', label: '公式计算', icon: Calculator },
                        { id: 'calendar', label: '日历规划', icon: Calendar }
                      ].map(mode => (
                        <button
                          key={mode.id}
                          type="button"
                          onClick={() => setCalcMode(mode.id as any)}
                          className={`flex-1 flex items-center justify-center py-2.5 rounded-lg text-sm font-medium transition-all ${
                            calcMode === mode.id 
                              ? 'bg-white text-green-600 shadow-sm ring-1 ring-black/5' 
                              : 'text-gray-500 hover:text-gray-900 hover:bg-gray-100/50'
                          }`}
                        >
                          <mode.icon className="w-4 h-4 mr-2" />
                          {mode.label}
                        </button>
                      ))}
                    </div>

                    {/* Manual Mode */}
                    {calcMode === 'manual' && (
                      <div className="animate-in fade-in slide-in-from-top-2 duration-200">
                        <label className="block text-sm font-medium text-gray-700 mb-1">预算金额</label>
                        <div className="relative rounded-md shadow-sm">
                          <div className="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none">
                            <span className="text-gray-500 sm:text-sm">¥</span>
                          </div>
                          <input
                            type="number"
                            required
                            min="0"
                            step="0.01"
                            className="block w-full pl-7 border border-gray-200 rounded-xl shadow-sm py-3 px-4 focus:outline-none focus:ring-2 focus:ring-green-500 focus:border-transparent transition-all bg-gray-50 focus:bg-white"
                            placeholder="0.00"
                            value={formData.budget_amount}
                            onChange={(e) => setFormData({ ...formData, budget_amount: parseFloat(e.target.value) })}
                          />
                        </div>
                      </div>
                    )}

                    {/* Formula Mode */}
                    {calcMode === 'formula' && (
                      <div className="animate-in fade-in slide-in-from-top-2 duration-200 grid grid-cols-2 gap-4 bg-blue-50/50 p-4 rounded-xl border border-blue-100">
                        <div>
                          <label className="block text-xs font-medium text-blue-700 mb-1">天数</label>
                          <input 
                            type="number" min="1"
                            className="block w-full border border-blue-200 rounded-lg py-2 px-3 focus:ring-blue-500 focus:border-blue-500 bg-white"
                            value={formulaParams.days}
                            onChange={e => setFormulaParams({...formulaParams, days: parseInt(e.target.value) || 0})}
                          />
                        </div>
                        <div>
                          <label className="block text-xs font-medium text-blue-700 mb-1">日均成本</label>
                          <div className="relative">
                            <span className="absolute left-3 top-2 text-blue-400">¥</span>
                            <input 
                              type="number" min="0" step="0.01"
                              className="block w-full pl-6 border border-blue-200 rounded-lg py-2 px-3 focus:ring-blue-500 focus:border-blue-500 bg-white"
                              value={formulaParams.daily_cost}
                              onChange={e => setFormulaParams({...formulaParams, daily_cost: parseFloat(e.target.value) || 0})}
                            />
                          </div>
                        </div>
                        <div className="col-span-2 flex justify-between items-center pt-2 border-t border-blue-100/50">
                          <span className="text-xs text-blue-600">自动计算总额</span>
                          <span className="text-lg font-bold text-blue-700">¥{(formulaParams.days * formulaParams.daily_cost).toFixed(2)}</span>
                        </div>
                      </div>
                    )}

                    {/* Calendar Mode */}
                    {calcMode === 'calendar' && (
                      <div className="animate-in fade-in slide-in-from-top-2 duration-200 space-y-4">
                        <div className="flex items-center justify-between px-1">
                           <span className="text-sm font-bold text-gray-900">{format(new Date(), 'yyyy年MM月', { locale: zhCN })}</span>
                           <button type="button" onClick={selectMonthDays} className="text-xs font-medium text-green-600 hover:text-green-700 hover:underline">
                             全选本月
                           </button>
                        </div>
                        
                        <div className="bg-white border border-gray-100 rounded-xl p-3 shadow-sm">
                          <div className="grid grid-cols-7 gap-1 text-center text-xs text-gray-400 mb-2">
                            {['日','一','二','三','四','五','六'].map(d => <div key={d}>{d}</div>)}
                          </div>
                          
                          <div className="grid grid-cols-7 gap-1">
                            {eachDayOfInterval({ start: startOfMonth(new Date()), end: endOfMonth(new Date()) }).map(date => {
                              const dateStr = format(date, 'yyyy-MM-dd')
                              const isSelected = selectedDates.includes(dateStr)
                              const alloc = allocations.find(a => a.date === dateStr)
                              const dayNum = format(date, 'd')
                              
                              return (
                                <button
                                  key={dateStr}
                                  type="button"
                                  onClick={() => toggleDate(dateStr)}
                                  className={`
                                    relative h-10 rounded-lg flex flex-col items-center justify-center transition-all border
                                    ${isSelected 
                                      ? 'bg-green-50 border-green-500 text-green-700 z-10 ring-1 ring-green-500' 
                                      : alloc 
                                        ? 'bg-gray-50 border-gray-200 text-gray-900' 
                                        : 'bg-white border-transparent hover:bg-gray-50 text-gray-400'}
                                  `}
                                >
                                  <span className={`text-xs ${isSelected ? 'font-bold' : 'font-medium'}`}>{dayNum}</span>
                                  {alloc && <span className="text-[10px] text-gray-500 scale-90">¥{alloc.amount}</span>}
                                  {isSelected && (
                                    <div className="absolute -top-1 -right-1">
                                      <CheckCircle2 className="w-3 h-3 text-green-600 bg-white rounded-full" />
                                    </div>
                                  )}
                                </button>
                              )
                            })}
                          </div>
                        </div>

                        {selectedDates.length > 0 ? (
                          <div className="bg-green-50 p-4 rounded-xl border border-green-100 animate-in slide-in-from-bottom-2 duration-200">
                            <label className="block text-xs font-medium text-green-800 mb-2">
                              已选 {selectedDates.length} 天，设置单日金额:
                            </label>
                            <div className="flex gap-2">
                              <div className="relative flex-1">
                                <span className="absolute left-3 top-2.5 text-green-600">¥</span>
                                <input 
                                  type="number" 
                                  className="block w-full pl-6 border border-green-200 rounded-lg py-2 px-3 text-sm focus:ring-green-500 focus:border-green-500 bg-white"
                                  placeholder="0.00"
                                  value={batchAmount}
                                  onChange={e => setBatchAmount(e.target.value)}
                                  onKeyDown={e => e.key === 'Enter' && (e.preventDefault(), applyBatchAmount())}
                                />
                              </div>
                              <button
                                type="button"
                                onClick={applyBatchAmount}
                                className="px-4 py-2 bg-green-600 text-white text-xs font-bold rounded-lg hover:bg-green-700 shadow-sm shadow-green-200 transition-colors"
                              >
                                确认
                              </button>
                            </div>
                          </div>
                        ) : (
                          <div className="text-center py-2 text-xs text-gray-400">
                            点击日期选择，然后批量设置金额
                          </div>
                        )}
                        
                        <div className="flex justify-between items-center pt-2 border-t border-gray-100">
                          <span className="text-xs text-gray-500">日历总计</span>
                          <span className="text-lg font-bold text-gray-900">¥{allocations.reduce((sum, item) => sum + item.amount, 0).toFixed(2)}</span>
                        </div>
                      </div>
                    )}

                    <div>
                        <label className="block text-sm font-medium text-gray-700 mb-3">选择分类</label>
                        <div className="grid grid-cols-3 gap-3">
                            {categories.filter(c => c.type === 'expense').map(cat => (
                                <button
                                    type="button"
                                    key={cat.id}
                                    onClick={() => setFormData({ ...formData, category: cat.id, icon: cat.icon })}
                                    className={`flex flex-col items-center justify-center p-3 rounded-xl border transition-all ${
                                        formData.category === cat.id 
                                        ? 'border-green-500 bg-green-50 text-green-700 shadow-sm' 
                                        : 'border-gray-200 hover:border-green-200 hover:bg-gray-50'
                                    }`}
                                >
                                    <span className="text-2xl mb-1">{cat.icon}</span>
                                    <span className="text-xs font-medium">{cat.name}</span>
                                </button>
                            ))}
                        </div>
                    </div>
                    
                    <div>
                        <label className="block text-sm font-medium text-gray-700 mb-3">自定义外观 (可选)</label>
                         <div className="flex flex-col space-y-4">
                             <div className="flex items-center space-x-4">
                                 <div 
                                   className="w-12 h-12 rounded-2xl flex items-center justify-center text-2xl border border-gray-200 shadow-sm transition-all"
                                   style={{ backgroundColor: formData.color || '#10B981' }}
                                 >
                                     <span className="text-white drop-shadow-md">{formData.icon}</span>
                                 </div>
                                 <div className="flex-1">
                                    <label className="block text-xs text-gray-500 mb-1">图标</label>
                                    <input 
                                      type="text" 
                                      maxLength={2}
                                      className="block w-full border border-gray-200 rounded-xl shadow-sm py-2 px-4 focus:outline-none focus:ring-2 focus:ring-green-500 focus:border-transparent"
                                      placeholder="输入 Emoji"
                                      value={formData.icon}
                                      onChange={(e) => setFormData({...formData, icon: e.target.value})}
                                    />
                                 </div>
                             </div>
                             
                             <div>
                                <label className="block text-xs text-gray-500 mb-2">颜色</label>
                                <div className="flex flex-wrap gap-2">
                                  {[
                                    '#10B981', '#3B82F6', '#F59E0B', '#EF4444', 
                                    '#8B5CF6', '#EC4899', '#6366F1', '#14B8A6',
                                    '#F97316', '#84CC16', '#64748B', '#0EA5E9'
                                  ].map(color => (
                                    <button
                                      key={color}
                                      type="button"
                                      onClick={() => setFormData({ ...formData, color })}
                                      className={`w-8 h-8 rounded-full transition-transform hover:scale-110 border-2 ${
                                        formData.color === color ? 'border-gray-400 scale-110' : 'border-transparent'
                                      }`}
                                      style={{ backgroundColor: color }}
                                    />
                                  ))}
                                </div>
                             </div>
                         </div>
                    </div>

                  </form>
                </div>

                <div className="p-6 sm:p-8 border-t border-gray-100 bg-gray-50/50 flex flex-row-reverse gap-3">
                  <button
                    type="submit"
                    form="budget-item-form"
                    className="w-full sm:w-auto inline-flex justify-center rounded-xl border border-transparent shadow-lg shadow-green-200 px-6 py-3 bg-green-600 text-base font-medium text-white hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-green-500 transition-all"
                  >
                    保存
                  </button>
                  <button
                    type="button"
                    onClick={resetForm}
                    className="w-full sm:w-auto mt-3 sm:mt-0 inline-flex justify-center rounded-xl border border-gray-200 shadow-sm px-6 py-3 bg-white text-base font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-green-500 transition-all"
                  >
                    取消
                  </button>
                </div>
              </motion.div>
            </div>
          )}
        </AnimatePresence>,
        document.body
      )}

      {/* Item Detail Modal */}
      {createPortal(
        <AnimatePresence>
          {detailItem && (
            <BudgetItemDetailModal 
              item={detailItem} 
              onClose={() => setDetailItem(null)} 
            />
          )}
        </AnimatePresence>,
        document.body
      )}
    </PageTransition>
  )
}
