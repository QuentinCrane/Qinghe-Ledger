import { useState, useMemo } from 'react'
import { motion, AnimatePresence } from 'framer-motion'
import { format, parseISO, isToday, isYesterday, startOfMonth, endOfMonth } from 'date-fns'
import { zhCN } from 'date-fns/locale'
import { 
  Filter, 
  Calendar as CalendarIcon, 
  Tag, 
  Search,
  ArrowDownCircle,
  ArrowUpCircle,
  Trash2
} from 'lucide-react'
import { createPortal } from 'react-dom'
import { useLocation } from 'react-router-dom'
import { supabase, isSupabaseConfigured } from '../lib/supabase'
import { useExpenseStore, Expense } from '../stores/expenses'
import { useWalletStore } from '../stores/wallets'
import { useBudgetStore } from '../stores/budgets'
 
import PageTransition from '../components/PageTransition'
import TimePicker from '../components/TimePicker'
import DatePicker from '../components/DatePicker'
import { BarChart, Bar, XAxis, Tooltip as RechartsTooltip, ResponsiveContainer } from 'recharts'

export default function Transactions() {
  const { expenses, deleteExpense, updateExpense } = useExpenseStore()
  const { wallets, updateWallet } = useWalletStore()
  const { budgetItems, updateBudgetItemSpent, updateBudgetItem, budgets } = useBudgetStore()
 

  const [filterOpen, setFilterOpen] = useState(false)
  const location = useLocation()
  const locationState = (location.state as { filterBudgetIncome?: boolean; filterBudgetExpense?: boolean } | null) || null
  const initialBudgetIncomeFilter = Boolean(locationState?.filterBudgetIncome)
  const initialBudgetExpenseFilter = Boolean(locationState?.filterBudgetExpense)
  const [onlyBudgetIncomeLinked, setOnlyBudgetIncomeLinked] = useState<boolean>(initialBudgetIncomeFilter)
  const [onlyBudgetExpenseLinked, setOnlyBudgetExpenseLinked] = useState<boolean>(initialBudgetExpenseFilter)
  const [selectedWallet, setSelectedWallet] = useState<string>('all')
  const [searchQuery, setSearchQuery] = useState('')
  const [dateRange, setDateRange] = useState<'all' | 'thisMonth'>('thisMonth')
  
  // Edit State
  const [editingExpense, setEditingExpense] = useState<Expense | null>(null)
  const [editForm, setEditForm] = useState({
    amount: '',
    description: '',
    wallet_id: '',
    budget_id: '',
    budget_item_id: '',
    expense_date: '',
    expense_time: '',
    category: '' 
  })
  const [showEditModal, setShowEditModal] = useState(false)

  // Helper to get wallet name
  const getWalletName = (id: string) => {
    return wallets.find(w => w.id === id)?.name || '未知钱包'
  }

  // Helper to get category name
  const getCategoryName = (id: string | null) => {
    if (!id) return '一般'
    return budgetItems.find(b => b.id === id)?.name || '其他'
  }

  const getEffectiveReimbursementAmount = (expense: Expense, amountOverride?: number) => {
    if (expense.type !== 'expense') return 0
    if (expense.pending_reimbursement_status !== 'reimbursed') return 0
    const amount = amountOverride ?? expense.amount
    return Math.max(0, Math.min(expense.pending_reimbursement_amount || 0, amount))
  }

  const getEffectivePendingReimbursementAmount = (expense: Expense, amountOverride?: number) => {
    if (expense.type !== 'expense') return 0
    if (!expense.is_pending_reimbursement) return 0
    if (expense.pending_reimbursement_status === 'reimbursed') return 0
    const amount = amountOverride ?? expense.amount
    return Math.max(0, Math.min(expense.pending_reimbursement_amount || 0, amount))
  }

  const handleDelete = async (expense: Expense) => {
    if (!window.confirm('确定要删除这条记录吗？')) return

    try {
      const walletDeltas = new Map<string, number>()
      const baseDelta = expense.type === 'expense' ? expense.amount : -expense.amount
      walletDeltas.set(expense.wallet_id, (walletDeltas.get(expense.wallet_id) || 0) + baseDelta)

      const reimbursedAmount = getEffectiveReimbursementAmount(expense)
      if (reimbursedAmount > 0) {
        const reimburseWalletId = expense.reimburse_wallet_id || expense.wallet_id
        walletDeltas.set(reimburseWalletId, (walletDeltas.get(reimburseWalletId) || 0) - reimbursedAmount)
      }

      for (const [walletId, delta] of walletDeltas.entries()) {
        const wallet = wallets.find(w => w.id === walletId)
        if (!wallet) continue
        const newBalance = wallet.balance + delta
        if (isSupabaseConfigured) {
          await supabase.from('wallets').update({ balance: newBalance }).eq('id', wallet.id)
        } else {
          updateWallet(wallet.id, { balance: newBalance })
        }
      }

      // 2. Restore Budget Item Spent (if applicable)
      if (expense.type === 'expense' && expense.budget_item_id) {
        const item = budgetItems.find(i => i.id === expense.budget_item_id)
        if (item) {
          const newSpent = Math.max(0, item.spent_amount - expense.amount)
          if (isSupabaseConfigured) {
            await supabase.from('budget_items').update({ spent_amount: newSpent }).eq('id', item.id)
          } else {
            updateBudgetItemSpent(item.id, newSpent)
          }
          const pendingDelta = getEffectivePendingReimbursementAmount(expense)
          if (pendingDelta > 0) {
            const prev = item.pending_reimbursement_amount || 0
            updateBudgetItem(item.id, { pending_reimbursement_amount: Math.max(0, prev - pendingDelta) })
          }
        }
      }

      // 3. Delete Expense
      if (isSupabaseConfigured) {
        await supabase.from('expenses').delete().eq('id', expense.id)
      }
      deleteExpense(expense.id)
      
    } catch (error) {
      console.error('删除失败:', error)
      alert('删除失败')
    }
  }

  const handleEditClick = (expense: Expense) => {
    setEditingExpense(expense)
    setEditForm({
      amount: expense.amount.toString(),
      description: expense.description,
      wallet_id: expense.wallet_id,
      budget_id: expense.budget_id || '',
      budget_item_id: expense.budget_item_id || '',
      expense_date: expense.expense_date,
      expense_time: format(parseISO(expense.expense_date), 'HH:mm'),
      category: '' 
    })
    setShowEditModal(true)
  }

  const handleUpdate = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!editingExpense) return

    try {
      const oldAmount = editingExpense.amount
      const newAmount = parseFloat(editForm.amount)
      const oldWalletId = editingExpense.wallet_id
      const newWalletId = editForm.wallet_id
      const oldBudgetItemId = editingExpense.budget_item_id
      const newBudgetItemId = editForm.budget_item_id || null
      
      // 1. Handle Wallet Change or Amount Change
      if (oldWalletId !== newWalletId) {
        // Revert old wallet
        const oldWallet = wallets.find(w => w.id === oldWalletId)
        if (oldWallet) {
           const bal = editingExpense.type === 'expense' ? oldWallet.balance + oldAmount : oldWallet.balance - oldAmount
           if (isSupabaseConfigured) await supabase.from('wallets').update({ balance: bal }).eq('id', oldWalletId)
           else updateWallet(oldWalletId, { balance: bal })
        }
        // Apply to new wallet
        const newWallet = wallets.find(w => w.id === newWalletId)
        if (newWallet) {
           const bal = editingExpense.type === 'expense' ? newWallet.balance - newAmount : newWallet.balance + newAmount
           if (isSupabaseConfigured) await supabase.from('wallets').update({ balance: bal }).eq('id', newWalletId)
           else updateWallet(newWalletId, { balance: bal })
        }
      } else if (oldAmount !== newAmount) {
        // Same wallet, just diff
        const wallet = wallets.find(w => w.id === oldWalletId)
        if (wallet) {
           const diff = newAmount - oldAmount
           const bal = editingExpense.type === 'expense' ? wallet.balance - diff : wallet.balance + diff
           if (isSupabaseConfigured) await supabase.from('wallets').update({ balance: bal }).eq('id', oldWalletId)
           else updateWallet(oldWalletId, { balance: bal })
        }
      }

      // 2. Handle Budget Item Change (Only for Expense)
      if (editingExpense.type === 'expense') {
         const pendingOld = getEffectivePendingReimbursementAmount(editingExpense, oldAmount)
         const pendingNew = getEffectivePendingReimbursementAmount(editingExpense, newAmount)

         if (oldBudgetItemId !== newBudgetItemId) {
            // Revert old
            if (oldBudgetItemId) {
               const oldItem = budgetItems.find(i => i.id === oldBudgetItemId)
               if (oldItem) {
                  const spent = Math.max(0, oldItem.spent_amount - oldAmount)
                  if (isSupabaseConfigured) await supabase.from('budget_items').update({ spent_amount: spent }).eq('id', oldBudgetItemId)
                  else updateBudgetItemSpent(oldBudgetItemId, spent)

                  if (pendingOld > 0) {
                    const prev = oldItem.pending_reimbursement_amount || 0
                    updateBudgetItem(oldBudgetItemId, { pending_reimbursement_amount: Math.max(0, prev - pendingOld) })
                  }
               }
            }
            // Apply new
            if (newBudgetItemId) {
               const newItem = budgetItems.find(i => i.id === newBudgetItemId)
               if (newItem) {
                  const spent = newItem.spent_amount + newAmount
                  if (isSupabaseConfigured) await supabase.from('budget_items').update({ spent_amount: spent }).eq('id', newBudgetItemId)
                  else updateBudgetItemSpent(newBudgetItemId, spent)

                  if (pendingNew > 0) {
                    const prev = newItem.pending_reimbursement_amount || 0
                    updateBudgetItem(newBudgetItemId, { pending_reimbursement_amount: prev + pendingNew })
                  }
               }
            }
         } else if (oldAmount !== newAmount && oldBudgetItemId) {
            // Same item, diff amount
            const item = budgetItems.find(i => i.id === oldBudgetItemId)
            if (item) {
               const spent = item.spent_amount - oldAmount + newAmount
               if (isSupabaseConfigured) await supabase.from('budget_items').update({ spent_amount: spent }).eq('id', oldBudgetItemId)
               else updateBudgetItemSpent(oldBudgetItemId, spent)

               const pendingDiff = pendingNew - pendingOld
               if (pendingDiff !== 0) {
                 const prev = item.pending_reimbursement_amount || 0
                 updateBudgetItem(oldBudgetItemId, { pending_reimbursement_amount: Math.max(0, prev + pendingDiff) })
               }
            }
         }
      }

      // 3. Update Expense
      const datePart = editForm.expense_date.split('T')[0]
      const timePart = editForm.expense_time || format(parseISO(editingExpense.expense_date), 'HH:mm')
      const composedDateTime = `${datePart}T${timePart}`

      const updatedExpense = {
        ...editingExpense,
        amount: newAmount,
        description: editForm.description,
        wallet_id: newWalletId,
        budget_id: editForm.budget_id || null,
        budget_item_id: newBudgetItemId,
        expense_date: composedDateTime
      }

      if (isSupabaseConfigured) {
        await supabase.from('expenses').update({
           amount: newAmount,
           description: editForm.description,
           wallet_id: newWalletId,
           budget_id: editForm.budget_id || null,
           budget_item_id: newBudgetItemId,
           expense_date: composedDateTime
        }).eq('id', editingExpense.id)
      }
      
      updateExpense(updatedExpense)
      setShowEditModal(false)
      setEditingExpense(null)

    } catch (error) {
      console.error('更新失败:', error)
      alert('更新失败')
    }
  }

  // Filter and sort transactions
  const filteredExpenses = useMemo(() => {
    let result = [...expenses]

    // Filter by Wallet
    if (selectedWallet !== 'all') {
      result = result.filter(e => e.wallet_id === selectedWallet)
    }

    // Filter by Date
    if (dateRange === 'thisMonth') {
      const now = new Date()
      const start = startOfMonth(now)
      const end = endOfMonth(now)
      result = result.filter(e => {
        const date = parseISO(e.expense_date)
        return date >= start && date <= end
      })
    }

    // Filter by Search
    if (searchQuery) {
      const query = searchQuery.toLowerCase()
      result = result.filter(e => 
        e.description.toLowerCase().includes(query) ||
        getCategoryName(e.budget_item_id).toLowerCase().includes(query)
      )
    }

    // Filter: Only income linked to budgets
    if (onlyBudgetIncomeLinked) {
      result = result.filter(e => e.type === 'income' && (e.budget_id || e.budget_item_id))
    }

    // Filter: Only expense linked to budgets
    if (onlyBudgetExpenseLinked) {
      result = result.filter(e => (e.type === 'expense' || !e.type) && (e.budget_id || e.budget_item_id))
    }

    // Sort by Date (Newest first)
    return result.sort((a, b) => 
      new Date(b.expense_date).getTime() - new Date(a.expense_date).getTime()
    )
  }, [expenses, selectedWallet, dateRange, searchQuery, budgetItems])

  // Group by Date
  const groupedExpenses = useMemo(() => {
    const groups: Record<string, typeof expenses> = {}
    filteredExpenses.forEach(expense => {
      const dateStr = expense.expense_date.split('T')[0] // YYYY-MM-DD
      if (!groups[dateStr]) {
        groups[dateStr] = []
      }
      groups[dateStr].push(expense)
    })
    return groups
  }, [filteredExpenses])

  const formatDateHeader = (dateStr: string) => {
    const date = parseISO(dateStr)
    if (isToday(date)) return '今天'
    if (isYesterday(date)) return '昨天'
    return format(date, 'M月d日 EEEE', { locale: zhCN })
  }

  const totalExpense = filteredExpenses
    .filter(e => e.type === 'expense' || !e.type)
    .reduce((sum, e) => sum + e.amount, 0)
    
  const totalIncome = filteredExpenses
    .filter(e => e.type === 'income')
    .reduce((sum, e) => sum + e.amount, 0)

  // Prepare data for BarChart (Daily expenses and income)
  const chartData = useMemo(() => {
    if (dateRange !== 'thisMonth') return []
    
    const data = new Map<number, { expense: number, income: number }>()
    filteredExpenses.forEach(e => {
      const day = parseISO(e.expense_date).getDate()
      const current = data.get(day) || { expense: 0, income: 0 }
      
      if (e.type === 'income') {
        current.income += e.amount
      } else {
        current.expense += e.amount
      }
      
      data.set(day, current)
    })

    const daysInMonth = new Date(new Date().getFullYear(), new Date().getMonth() + 1, 0).getDate()
    const result = []
    for (let i = 1; i <= daysInMonth; i++) {
      const dayData = data.get(i) || { expense: 0, income: 0 }
      result.push({
        day: i,
        expense: dayData.expense,
        income: dayData.income
      })
    }
    return result
  }, [filteredExpenses, dateRange])

  return (
    <PageTransition className="pb-20 sm:pb-24 space-y-5 sm:space-y-6">
      <div className="flex justify-between items-center px-2">
        <h1 className="text-2xl sm:text-3xl font-bold text-gray-900 dark:text-white tracking-tight">账单流水</h1>
        <button
          onClick={() => setFilterOpen(!filterOpen)}
          className={`p-3 rounded-xl transition-all shadow-sm ${
            filterOpen ? 'bg-primary-100 dark:bg-primary-900/30 text-primary-600 dark:text-primary-400' : 'bg-white dark:bg-gray-800 text-gray-600 dark:text-gray-400 hover:bg-gray-50 dark:hover:bg-gray-700'
          }`}
        >
          <Filter className="w-5 h-5" />
        </button>
      </div>

      {/* Filters - Collapsible */}
      <AnimatePresence>
        {filterOpen && (
          <motion.div
            initial={{ height: 0, opacity: 0, marginBottom: 0 }}
            animate={{ height: 'auto', opacity: 1, marginBottom: 24 }}
            exit={{ height: 0, opacity: 0, marginBottom: 0 }}
            className="overflow-hidden"
          >
            <div className="bg-white/80 dark:bg-gray-800/80 backdrop-blur-md p-5 sm:p-6 rounded-[1.5rem] sm:rounded-[2rem] border border-white/50 dark:border-gray-700 shadow-lg space-y-3 sm:space-y-4">
              {/* Search */}
              <div className="relative">
                <Search className="absolute left-4 top-1/2 transform -translate-y-1/2 text-gray-400 w-4 h-4" />
                <input
                  type="text"
                  placeholder="搜索备注或分类..."
                  value={searchQuery}
                  onChange={(e) => setSearchQuery(e.target.value)}
                  className="w-full pl-10 pr-4 py-2.5 sm:py-3 bg-gray-50/80 dark:bg-gray-700/50 border-none rounded-xl text-sm text-gray-900 dark:text-white focus:ring-2 focus:ring-primary-500 transition-all placeholder-gray-500 dark:placeholder-gray-400"
                />
              </div>

            <div className="flex flex-wrap gap-2">
                {/* Date Filter */}
                <button
                  onClick={() => setDateRange(dateRange === 'thisMonth' ? 'all' : 'thisMonth')}
                  className={`flex items-center px-4 py-2 rounded-xl text-sm font-medium transition-all ${
                    dateRange === 'thisMonth' 
                      ? 'bg-primary-100 dark:bg-primary-900/30 text-primary-700 dark:text-primary-300 shadow-inner' 
                      : 'bg-gray-100 dark:bg-gray-700 text-gray-600 dark:text-gray-300 hover:bg-gray-200 dark:hover:bg-gray-600'
                  }`}
                >
                  <CalendarIcon className="w-4 h-4 mr-2" />
                  {dateRange === 'thisMonth' ? '本月' : '全部时间'}
                </button>

              {/* Wallet Filter */}
              <select
                value={selectedWallet}
                onChange={(e) => setSelectedWallet(e.target.value)}
                className="bg-gray-100 dark:bg-gray-700 text-gray-600 dark:text-gray-300 text-sm font-medium px-4 py-2 rounded-xl border-none focus:ring-0 cursor-pointer hover:bg-gray-200 dark:hover:bg-gray-600 transition-colors"
              >
                <option value="all">所有钱包</option>
                {wallets.map(w => (
                  <option key={w.id} value={w.id}>{w.name}</option>
                ))}
              </select>

              {/* Linked Budget Income Filter */}
              <button
                onClick={() => setOnlyBudgetIncomeLinked(prev => !prev)}
                className={`flex items-center px-4 py-2 rounded-xl text-sm font-medium transition-all ${
                  onlyBudgetIncomeLinked 
                    ? 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-300 shadow-inner' 
                    : 'bg-gray-100 dark:bg-gray-700 text-gray-600 dark:text-gray-300 hover:bg-gray-200 dark:hover:bg-gray-600'
                }`}
              >
                <ArrowUpCircle className="w-4 h-4 mr-2" />
                计入预算的收入
              </button>

              {/* Linked Budget Expense Filter */}
              <button
                onClick={() => setOnlyBudgetExpenseLinked(prev => !prev)}
                className={`flex items-center px-4 py-2 rounded-xl text-sm font-medium transition-all ${
                  onlyBudgetExpenseLinked 
                    ? 'bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-300 shadow-inner' 
                    : 'bg-gray-100 dark:bg-gray-700 text-gray-600 dark:text-gray-300 hover:bg-gray-200 dark:hover:bg-gray-600'
                }`}
              >
                <ArrowDownCircle className="w-4 h-4 mr-2" />
                计入预算的支出
              </button>
            </div>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      {/* Summary Card & Chart */}
      <motion.div 
        initial={{ opacity: 0, y: 20 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.4 }}
        className="bg-white dark:bg-gray-800 rounded-[1.5rem] sm:rounded-[2.5rem] p-5 sm:p-8 shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/50 dark:border-gray-700 relative overflow-hidden backdrop-blur-xl will-change-transform"
      >
        <div className="flex flex-col md:flex-row justify-between items-end md:items-center mb-4 sm:mb-6 relative z-10">
          <div className="space-y-1">
            <div className="flex items-center space-x-4">
              <div>
                <p className="text-gray-500 dark:text-gray-400 text-xs sm:text-sm font-medium mb-1">
                  {dateRange === 'thisMonth' ? '本月总支出' : '总支出'}
                </p>
                <div className="text-3xl sm:text-4xl font-bold text-gray-900 dark:text-white tracking-tight">
                  ¥{totalExpense.toFixed(2)}
                </div>
              </div>
              {totalIncome > 0 && (
                <div className="pl-4 border-l border-gray-200 dark:border-gray-700">
                   <p className="text-gray-500 dark:text-gray-400 text-xs sm:text-sm font-medium mb-1">
                    {dateRange === 'thisMonth' ? '本月总收入' : '总收入'}
                  </p>
                  <div className="text-xl sm:text-2xl font-bold text-primary-600 dark:text-primary-400 tracking-tight">
                    ¥{totalIncome.toFixed(2)}
                  </div>
                </div>
              )}
            </div>
          </div>
          <div className="text-right mt-4 md:mt-0">
             <div className="bg-primary-50 dark:bg-primary-900/20 text-primary-700 dark:text-primary-300 px-3 py-1 rounded-full text-xs font-bold">
               {filteredExpenses.length} 笔交易
             </div>
          </div>
        </div>

        {/* Bar Chart for Daily Expenses */}
        {dateRange === 'thisMonth' && chartData.length > 0 && (
          <div className="h-32 sm:h-40 w-full relative z-10 mt-4">
             <ResponsiveContainer width="100%" height="100%">
               <BarChart data={chartData} barGap={2}>
                 <XAxis 
                    dataKey="day" 
                    axisLine={false} 
                    tickLine={false} 
                    tick={{fill: '#9CA3AF', fontSize: 10}} 
                    interval={4} // Show every 5th day approx
                 />
                 <RechartsTooltip 
                    cursor={{fill: '#f3f4f6'}}
                    contentStyle={{ borderRadius: '12px', border: 'none', boxShadow: '0 4px 6px -1px rgba(0, 0, 0, 0.1)' }}
                    formatter={(value: number, name: string) => [`¥${value.toFixed(2)}`, name]}
                    labelFormatter={(label) => `${label}日`}
                 />
                 <Bar dataKey="expense" name="支出" fill="#EF4444" radius={[4, 4, 4, 4]} />
                 <Bar dataKey="income" name="收入" fill="var(--primary-500)" radius={[4, 4, 4, 4]} />
               </BarChart>
             </ResponsiveContainer>
          </div>
        )}

        {/* Decorative blob */}
        <div className="absolute -top-20 -right-20 w-64 h-64 bg-primary-400/10 rounded-full blur-3xl pointer-events-none"></div>
      </motion.div>

      {/* Transaction List */}
      <div className="space-y-6 sm:space-y-8">
        {Object.keys(groupedExpenses).length === 0 ? (
          <div className="flex flex-col items-center justify-center py-12 text-gray-400">
            <div className="bg-gray-50 p-6 rounded-full mb-4 shadow-sm">
              <Tag className="w-10 h-10 text-gray-300" />
            </div>
            <p className="text-lg font-medium">没有找到相关账单</p>
            {(searchQuery || selectedWallet !== 'all') && (
              <button 
                onClick={() => {
                  setSearchQuery('')
                  setSelectedWallet('all')
                  setDateRange('thisMonth')
                }}
                className="mt-4 text-green-600 hover:text-green-700 font-medium"
              >
                清除筛选条件
              </button>
            )}
          </div>
        ) : (
          Object.entries(groupedExpenses).map(([date, items], groupIndex) => (
            <motion.div 
              key={date}
              initial={{ opacity: 0, y: 20 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: groupIndex * 0.1 }}
              className="will-change-transform"
            >
              <div className="flex items-center mb-4 px-2">
                <div className="h-px flex-1 bg-gray-100"></div>
                <span className="mx-4 text-xs font-bold text-gray-400 uppercase tracking-wider">
                  {formatDateHeader(date)}
                </span>
                <div className="h-px flex-1 bg-gray-100"></div>
              </div>
              
              <div className="bg-white/80 dark:bg-gray-800/80 backdrop-blur-md rounded-[1.5rem] sm:rounded-[2rem] shadow-lg shadow-gray-100 dark:shadow-none border border-white/60 dark:border-gray-700 overflow-hidden">
                {items.map((expense, index) => {
                    const isIncome = expense.type === 'income'
                    const categoryIcon = budgetItems.find(b => b.id === expense.budget_item_id)?.icon || '💸'
                    return (
                      <motion.div 
                        key={expense.id}
                        layoutId={`expense-item-${expense.id}`}
                          whileHover={{ scale: 1.01, backgroundColor: 'rgba(249, 250, 251, 0.9)' }}
                          whileTap={{ scale: 0.98 }}
                          onClick={() => handleEditClick(expense)}
                          className={`p-4 sm:p-5 flex justify-between items-center transition-colors will-change-transform cursor-pointer ${
                            index !== items.length - 1 ? 'border-b border-gray-50' : ''
                          }`}
                        >
                          <div className="flex items-center space-x-4">
                            <motion.div 
                              layoutId={`expense-icon-${expense.id}`}
                              className={`w-10 h-10 rounded-2xl flex items-center justify-center text-lg shadow-sm will-change-transform ${
                                isIncome ? 'bg-green-50 text-green-600' : 'bg-red-50 text-red-600'
                              }`}
                            >
                              {categoryIcon}
                            </motion.div>
                            <div>
                          <motion.p layoutId={`expense-desc-${expense.id}`} className="font-bold text-gray-900 dark:text-white text-sm sm:text-base will-change-transform">{expense.description || getCategoryName(expense.budget_item_id)}</motion.p>
                          <div className="flex items-center mt-1 space-x-2">
                            <span className="text-xs text-gray-500 dark:text-gray-200 bg-gray-100 dark:bg-gray-700 px-1.5 py-0.5 rounded-md">{getWalletName(expense.wallet_id)}</span>
                            <span className="text-xs text-gray-400">{format(parseISO(expense.expense_date), 'HH:mm')}</span>
                          </div>
                        </div>
                      </div>
                      <div className="text-right">
                        <motion.p 
                          layoutId={`expense-amount-${expense.id}`}
                          className={`font-bold text-base sm:text-lg will-change-transform ${
                            isIncome ? 'text-green-600 dark:text-green-400' : 'text-gray-900 dark:text-white'
                          }`}
                        >
                          {isIncome ? '+' : '-'}¥{expense.amount.toFixed(2)}
                        </motion.p>
                      </div>
                    </motion.div>
                  )
                })}
              </div>
            </motion.div>
          ))
        )}
      </div>

      {/* Edit Modal */}
      {createPortal(
        <AnimatePresence>
          {showEditModal && editingExpense && (
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4 sm:p-6">
              <motion.div
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                onClick={() => setShowEditModal(false)}
                className="fixed inset-0 bg-black/30 backdrop-blur-sm"
              />
              <motion.div 
                initial={{ opacity: 0, scale: 0.9 }}
                animate={{ opacity: 1, scale: 1 }}
                exit={{ opacity: 0, scale: 0.9 }}
                className="bg-white dark:bg-gray-800 rounded-[1.5rem] shadow-2xl dark:shadow-none max-w-md w-full p-6 relative overflow-hidden z-10 mx-4 border border-gray-100 dark:border-gray-700"
              >
                <h3 className="text-xl font-bold text-gray-900 dark:text-white mb-6">编辑记录</h3>
                <form onSubmit={handleUpdate} className="space-y-4">
                  {/* Amount */}
                  <div>
                    <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">金额</label>
                    <input
                      type="number"
                      step="0.01"
                      required
                      value={editForm.amount}
                      onChange={(e) => setEditForm({ ...editForm, amount: e.target.value })}
                      className="block w-full px-3 py-2 bg-gray-50 dark:bg-gray-700 border border-gray-300 dark:border-gray-600 rounded-xl focus:ring-2 focus:ring-primary-500 focus:border-primary-500 dark:focus:ring-primary-400 dark:focus:border-primary-400 focus:outline-none text-gray-900 dark:text-white"
                    />
                  </div>

                  {/* Description */}
                  <div>
                    <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">备注</label>
                    <input
                      type="text"
                      required
                      value={editForm.description}
                      onChange={(e) => setEditForm({ ...editForm, description: e.target.value })}
                      className="block w-full px-3 py-2 bg-gray-50 dark:bg-gray-700 border border-gray-300 dark:border-gray-600 rounded-xl focus:ring-2 focus:ring-primary-500 focus:border-primary-500 dark:focus:ring-primary-400 dark:focus:border-primary-400 focus:outline-none text-gray-900 dark:text-white"
                    />
                  </div>

                {/* Date */}
                <div>
                  <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">日期</label>
                  <div className="grid grid-cols-2 gap-2">
                    <div className="relative">
                      <DatePicker
                        label=""
                        value={editForm.expense_date}
                        onChange={(d) => setEditForm({ ...editForm, expense_date: d })}
                        className="relative"
                      />
                    </div>
                    <TimePicker
                      label=""
                      value={editForm.expense_time}
                      onChange={(t) => setEditForm({ ...editForm, expense_time: t })}
                    />
                  </div>
                </div>

                  {/* Wallet */}
                  <div>
                    <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">钱包</label>
                    <select
                      value={editForm.wallet_id}
                      onChange={(e) => setEditForm({ ...editForm, wallet_id: e.target.value })}
                      className="block w-full px-3 py-2 bg-gray-50 dark:bg-gray-700 border border-gray-300 dark:border-gray-600 rounded-xl focus:ring-2 focus:ring-primary-500 focus:border-primary-500 dark:focus:ring-primary-400 dark:focus:border-primary-400 focus:outline-none text-gray-900 dark:text-white"
                    >
                      {wallets.map(w => (
                        <option key={w.id} value={w.id}>{w.name}</option>
                      ))}
                    </select>
                  </div>

                  {/* Budget Association (Only for Expense) */}
                  {editingExpense.type === 'expense' && (
                    <div className="space-y-3">
                      <div>
                        <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">关联预算计划</label>
                        <select
                          value={editForm.budget_id}
                          onChange={(e) => setEditForm({ 
                            ...editForm, 
                            budget_id: e.target.value,
                            budget_item_id: '' 
                          })}
                          className="block w-full px-3 py-2 bg-gray-50 dark:bg-gray-700 border border-gray-300 dark:border-gray-600 rounded-xl focus:ring-2 focus:ring-primary-500 focus:border-primary-500 dark:focus:ring-primary-400 dark:focus:border-primary-400 focus:outline-none text-gray-900 dark:text-white"
                        >
                          <option value="">不指定预算计划</option>
                          {budgets.filter(b => {
                            if (b.period === 'custom' && b.start_date && b.end_date) {
                              const d = new Date(editForm.expense_date)
                              const start = new Date(b.start_date)
                              const end = new Date(b.end_date)
                              return d >= start && d <= end
                            }
                            return true
                          }).map(b => {
                            const total = budgetItems
                              .filter(i => i.budget_id === b.id)
                              .reduce((sum, i) => sum + i.budget_amount, 0)
                            return (
                              <option key={b.id} value={b.id}>{b.name} (¥{total})</option>
                            )
                          })}
                        </select>
                      </div>

                      {(editForm.budget_id || budgetItems.length > 0) && (
                        <div>
                          <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">关联预算小项</label>
                          <select
                            value={editForm.budget_item_id}
                            onChange={(e) => {
                               const itemId = e.target.value
                               const item = budgetItems.find(i => i.id === itemId)
                               setEditForm({ 
                                 ...editForm, 
                                 budget_item_id: itemId,
                                 budget_id: item ? item.budget_id : editForm.budget_id
                               })
                            }}
                            className="block w-full px-3 py-2 bg-gray-50 dark:bg-gray-700 border border-gray-300 dark:border-gray-600 rounded-xl focus:ring-2 focus:ring-primary-500 focus:border-primary-500 dark:focus:ring-primary-400 dark:focus:border-primary-400 focus:outline-none text-gray-900 dark:text-white"
                          >
                            <option value="">不关联预算小项</option>
                            {budgetItems.filter(item => {
                               if (editForm.budget_id) return item.budget_id === editForm.budget_id
                               const budget = budgets.find(b => b.id === item.budget_id)
                               if (!budget) return false
                               if (budget.period === 'custom' && budget.start_date && budget.end_date) {
                                 const d = new Date(editForm.expense_date)
                                 const start = new Date(budget.start_date)
                                 const end = new Date(budget.end_date)
                                 return d >= start && d <= end
                               }
                               return true
                            }).map(item => {
                               const budgetName = budgets.find(b => b.id === item.budget_id)?.name || '未知'
                               return (
                                 <option key={item.id} value={item.id}>
                                   {editForm.budget_id ? item.name : `${budgetName} - ${item.name}`}
                                 </option>
                               )
                            })}
                          </select>
                        </div>
                      )}
                    </div>
                  )}

                  <div className="flex items-center justify-between pt-4">
                    <button
                      type="button"
                      onClick={() => {
                        handleDelete(editingExpense)
                        setShowEditModal(false)
                      }}
                      className="py-2 px-4 text-red-600 dark:text-red-400 hover:bg-red-50 dark:hover:bg-red-900/20 rounded-xl font-medium flex items-center transition-colors"
                    >
                      <Trash2 className="w-4 h-4 mr-1" />
                      删除
                    </button>
                    <div className="flex gap-3">
                      <button
                        type="button"
                        onClick={() => setShowEditModal(false)}
                        className="py-2 px-4 border border-gray-300 dark:border-gray-600 text-gray-700 dark:text-gray-300 rounded-xl hover:bg-gray-50 dark:hover:bg-gray-700 font-medium transition-colors"
                      >
                        取消
                      </button>
                      <button
                        type="submit"
                        className="py-2 px-4 bg-primary-600 text-white rounded-xl hover:bg-primary-700 font-medium shadow-sm shadow-primary-200 dark:shadow-none transition-colors"
                      >
                        保存
                      </button>
                    </div>
                  </div>
                </form>
              </motion.div>
            </div>
          )}
        </AnimatePresence>,
        document.body
      )}
    </PageTransition>
  )
}
