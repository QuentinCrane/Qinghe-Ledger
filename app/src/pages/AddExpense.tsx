import { useState, useEffect, useMemo, useRef } from 'react'
import { Link } from 'react-router-dom'
import { createPortal } from 'react-dom'
import { supabase, isSupabaseConfigured } from '../lib/supabase'
import { useWalletStore } from '../stores/wallets'
import { useBudgetStore } from '../stores/budgets'
import { useExpenseStore } from '../stores/expenses'
import { useCategoryStore } from '../stores/categories'
import { useUserStore } from '../stores/user'
import { calculateItemSpent } from '../utils/budgetUtils'
import { Plus, DollarSign, Wallet, Tag, Calendar, ArrowDownCircle, ArrowUpCircle, Settings, X, Check, ChevronDown } from 'lucide-react'
import DatePicker from '../components/DatePicker'
import { motion, AnimatePresence, LayoutGroup } from 'framer-motion'
import SuccessCheckmark from '../components/SuccessCheckmark'
import TimePicker from '../components/TimePicker'
import { soundManager } from '../utils/sound'

interface Option {
  value: string
  label: string
  subLabel?: string
  icon?: React.ReactNode
}

const CustomSelect = ({ 
  label, 
  value, 
  onChange, 
  options, 
  placeholder, 
  icon: Icon, 
  highlightColor = 'green'
}: {
  label: string
  value: string
  onChange: (val: string) => void
  options: Option[]
  placeholder: string
  icon: any
  highlightColor?: 'green' | 'red'
}) => {
  const [isOpen, setIsOpen] = useState(false)
  const selectedOption = options.find(opt => opt.value === value)
  const buttonRef = useRef<HTMLButtonElement>(null)
  const [dropdownStyle, setDropdownStyle] = useState({ top: 0, left: 0, width: 0 })

  const handleToggle = () => {
    if (!isOpen && buttonRef.current) {
      const rect = buttonRef.current.getBoundingClientRect()
      setDropdownStyle({
        top: rect.bottom + window.scrollY + 4,
        left: rect.left + window.scrollX,
        width: rect.width
      })
    }
    setIsOpen(!isOpen)
  }

  return (
    <div className="relative">
      <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">
        {label}
      </label>
      <div className="relative">
        <div className="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none">
          <Icon className="h-5 w-5 text-gray-400" />
        </div>
        <button
          ref={buttonRef}
          type="button"
          onClick={handleToggle}
          className={`relative w-full pl-10 pr-10 py-3 text-left border border-gray-300 dark:border-gray-600 rounded-md bg-white dark:bg-gray-700 focus:outline-none focus:ring-1 focus:ring-${highlightColor}-500 focus:border-${highlightColor}-500 ${!selectedOption ? 'text-gray-500 dark:text-gray-400' : 'text-gray-900 dark:text-white'}`}
        >
          {selectedOption ? (
             <div className="flex items-center justify-between w-full">
                <div className="flex items-center overflow-hidden">
                    {selectedOption.icon && <span className="mr-2 flex-shrink-0">{selectedOption.icon}</span>}
                    <span className="block truncate">{selectedOption.label}</span>
                </div>
                {selectedOption.subLabel && (
                  <span className="text-xs text-gray-500 dark:text-gray-400 ml-2 flex-shrink-0">{selectedOption.subLabel}</span>
                )}
             </div>
          ) : (
            placeholder
          )}
          <span className="absolute inset-y-0 right-0 flex items-center pr-2 pointer-events-none">
            <ChevronDown className="h-5 w-5 text-gray-400" />
          </span>
        </button>

        {isOpen && createPortal(
          <>
            <div 
              className="fixed inset-0 z-[9998]" 
              onClick={() => setIsOpen(false)} 
            />
            <ul 
              style={{
                position: 'absolute',
                top: dropdownStyle.top,
                left: dropdownStyle.left,
                width: dropdownStyle.width,
                zIndex: 9999
              }}
              className="bg-white dark:bg-gray-800 shadow-lg max-h-60 rounded-md py-1 text-base ring-1 ring-black ring-opacity-5 overflow-auto focus:outline-none sm:text-sm border border-gray-200 dark:border-gray-700"
            >
              <li
                 className="cursor-pointer select-none relative py-3 pl-3 pr-9 hover:bg-gray-50 dark:hover:bg-gray-700 text-gray-500 dark:text-gray-400"
                 onClick={() => {
                   onChange('')
                   setIsOpen(false)
                 }}
              >
                <span className="block truncate">{placeholder}</span>
              </li>
              {options.map((option) => (
                <li
                  key={option.value}
                  className="cursor-pointer select-none relative py-3 pl-3 pr-9 hover:bg-gray-50 dark:hover:bg-gray-700 text-gray-900 dark:text-white border-b border-gray-50 dark:border-gray-700 last:border-0"
                  onClick={() => {
                    onChange(option.value)
                    setIsOpen(false)
                  }}
                >
                  <div className="flex items-center justify-between">
                    <div className="flex items-center overflow-hidden">
                        {option.icon && <span className="mr-2 flex-shrink-0">{option.icon}</span>}
                        <span className={`block truncate ${value === option.value ? 'font-semibold' : 'font-normal'}`}>
                        {option.label}
                        </span>
                    </div>
                    {option.subLabel && (
                        <span className="text-xs text-gray-500 dark:text-gray-400 ml-2 flex-shrink-0">{option.subLabel}</span>
                    )}
                  </div>
                  {value === option.value && (
                    <span className={`absolute inset-y-0 right-0 flex items-center pr-4 text-${highlightColor}-600`}>
                      <Check className="h-4 w-4" />
                    </span>
                  )}
                </li>
              ))}
            </ul>
          </>,
          document.body
        )}
      </div>
    </div>
  )
}

export default function AddExpense() {
  const { wallets, updateWallet, addWallet } = useWalletStore()
  const { budgets, budgetItems, updateBudgetItemSpent, updateBudgetItem } = useBudgetStore()
  const { expenses, addExpense, patchExpense } = useExpenseStore()
  const { categories, addCategory } = useCategoryStore()
  const { profile } = useUserStore()
  
  const [recordType, setRecordType] = useState<'expense' | 'income'>('expense')
  const [formData, setFormData] = useState({
    amount: '',
    description: '',
    wallet_id: '',
    budget_id: '',
    budget_item_id: '',
    category: '', // Will set default based on type
    expense_date: new Date(new Date().getTime() - new Date().getTimezoneOffset() * 60000).toISOString().split('T')[0],
    expense_time: new Date().toTimeString().slice(0,5),
    mark_pending_reimbursement: false,
    pending_reimbursement_amount: ''
  })
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')
  
  // Custom Category Modal State
  const [showCategoryModal, setShowCategoryModal] = useState(false)
  const [newCategoryName, setNewCategoryName] = useState('')
  const [newCategoryIcon, setNewCategoryIcon] = useState('')

  // Set default category when type changes
  useEffect(() => {
    const typeCategories = categories.filter(c => c.type === recordType)
    if (typeCategories.length > 0) {
      setFormData(prev => ({ ...prev, category: typeCategories[0].id }))
    }
  }, [recordType, categories])

  useEffect(() => {
    if (success) {
      const timer = setTimeout(() => {
        setSuccess('')
      }, 2500)
      return () => clearTimeout(timer)
    }
  }, [success])

  useEffect(() => {
    const iv = setInterval(() => {
      const today = new Date(new Date().getTime() - new Date().getTimezoneOffset() * 60000).toISOString().split('T')[0]
      if (today !== formData.expense_date) {
        setFormData(prev => ({ ...prev, expense_date: today }))
      }
    }, 30000)
    return () => clearInterval(iv)
  }, [formData.expense_date])

  // Memoize heavy calculations to prevent choppy animations
  const availableBudgets = useMemo(() => {
    return budgets.filter(budget => {
      if (budget.period === 'custom' && budget.start_date && budget.end_date) {
        const expenseDate = new Date(formData.expense_date)
        const start = new Date(budget.start_date)
        const end = new Date(budget.end_date)
        return expenseDate >= start && expenseDate <= end
      }
      return true
    })
  }, [budgets, formData.expense_date])

  const availableBudgetItems = useMemo(() => {
    return budgetItems.filter(item => {
      // If budget is selected, only show items from that budget
      if (formData.budget_id) {
        return item.budget_id === formData.budget_id
      }

      const budget = budgets.find(b => b.id === item.budget_id)
      if (!budget) return false
      
      if (budget.period === 'custom' && budget.start_date && budget.end_date) {
        const expenseDate = new Date(formData.expense_date)
        const start = new Date(budget.start_date)
        const end = new Date(budget.end_date)
        return expenseDate >= start && expenseDate <= end
      }
      
      return true
    })
  }, [budgetItems, budgets, formData.budget_id, formData.expense_date])

  const { totalBudgetAmount, totalSpentAmount, remainingBudget } = useMemo(() => {
    const totalBudget = availableBudgetItems.reduce((sum, item) => sum + item.budget_amount, 0)
    const targetDate = new Date(formData.expense_date)
    const totalSpent = availableBudgetItems.reduce((sum, item) => {
      const budget = budgets.find(b => b.id === item.budget_id)
      if (!budget) return sum
      return sum + calculateItemSpent(item, budget, expenses, targetDate)
    }, 0)
    return {
      totalBudgetAmount: totalBudget,
      totalSpentAmount: totalSpent,
      remainingBudget: totalBudget - totalSpent
    }
  }, [availableBudgetItems, budgets, expenses, formData.expense_date])

  const currentCategories = useMemo(() => {
    return categories.filter(c => c.type === recordType)
  }, [categories, recordType])

  const getBudgetName = (budgetId: string) => {
    return budgets.find(b => b.id === budgetId)?.name || '未知预算'
  }

  const handleAddCategory = () => {
    if (!newCategoryName || !newCategoryIcon) {
      alert('请输入分类名称和图标')
      return
    }
    addCategory({
      id: 'custom_' + Math.random().toString(36).slice(2),
      name: newCategoryName,
      icon: newCategoryIcon,
      type: recordType
    })
    setNewCategoryName('')
    setNewCategoryIcon('')
    setShowCategoryModal(false)
  }

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    setLoading(true)
    setError('')
    setSuccess('')

    try {
      if (isSupabaseConfigured) {
        const { data: { user } } = await supabase.auth.getUser()
        if (!user) {
          setError('请先登录')
          return
        }
      }

      if (!formData.wallet_id) {
        setError('请选择支付钱包')
        return
      }

      if (!formData.amount || parseFloat(formData.amount) <= 0) {
        setError(`请输入有效的${recordType === 'expense' ? '支出' : '收入'}金额`)
        return
      }

      const amountVal = parseFloat(formData.amount)
      const categoryObj = categories.find(c => c.id === formData.category)

      let expenseData: any = null
      const datePart = formData.expense_date
      const timePart = formData.expense_time || '00:00'
      const composedDateTime = `${datePart}T${timePart}`

      const newExpenseObj = {
        wallet_id: formData.wallet_id,
        budget_id: recordType === 'expense' ? (formData.budget_id || null) : null,
        budget_item_id: recordType === 'expense' ? (formData.budget_item_id || null) : null,
        amount: amountVal,
        description: formData.description || categoryObj?.name || '未命名',
        expense_date: composedDateTime,
        type: recordType,
        category: categoryObj?.name
      }

      if (isSupabaseConfigured) {
        const { data, error: expenseError } = await supabase
          .from('expenses')
          .insert(newExpenseObj)
          .select()
          .single()
        if (expenseError) throw expenseError
        expenseData = data
      } else {
        expenseData = {
          id: 'exp_' + Math.random().toString(36).slice(2),
          ...newExpenseObj,
          created_at: new Date().toISOString()
        }
      }

      // Update Wallet Balance
      if (isSupabaseConfigured) {
        const { data: walletData } = await supabase
          .from('wallets')
          .select('balance')
          .eq('id', formData.wallet_id)
          .single()
        if (walletData) {
          const newBalance = recordType === 'expense' 
            ? walletData.balance - amountVal
            : walletData.balance + amountVal
            
          const { error: walletError } = await supabase
            .from('wallets')
            .update({ balance: newBalance })
            .eq('id', formData.wallet_id)
          if (walletError) throw walletError
        }
      } else {
        const wallet = wallets.find(w => w.id === formData.wallet_id)
        if (wallet) {
          const newBalance = recordType === 'expense' 
            ? wallet.balance - amountVal
            : wallet.balance + amountVal
          updateWallet(wallet.id, { balance: newBalance })
        }
      }

      // Update Budget Item Spent (Only for Expense)
      if (recordType === 'expense' && formData.budget_item_id) {
        if (isSupabaseConfigured) {
          const { data: itemData } = await supabase
            .from('budget_items')
            .select('spent_amount')
            .eq('id', formData.budget_item_id)
            .single()
          if (itemData) {
            const newSpentAmount = itemData.spent_amount + amountVal
            const { error: itemError } = await supabase
              .from('budget_items')
              .update({ spent_amount: newSpentAmount })
              .eq('id', formData.budget_item_id)
            if (itemError) throw itemError
          }
        } else {
          const item = budgetItems.find(i => i.id === formData.budget_item_id)
          if (item) {
            const newSpentAmount = item.spent_amount + amountVal
            updateBudgetItemSpent(item.id, newSpentAmount)
          }
        }
        if (formData.mark_pending_reimbursement) {
          const raw = formData.pending_reimbursement_amount || formData.amount
          const reAmt = Math.max(0, Math.min(parseFloat(raw || '0'), amountVal))
          const item = budgetItems.find(i => i.id === formData.budget_item_id)
          const prev = item?.pending_reimbursement_amount || 0
          updateBudgetItem(formData.budget_item_id, { pending_reimbursement_amount: prev + reAmt })
        }
      }

      // Pending reimbursement marking at expense level
      if (recordType === 'expense' && formData.mark_pending_reimbursement) {
        const raw = formData.pending_reimbursement_amount || formData.amount
        const reAmt = Math.max(0, Math.min(parseFloat(raw || '0'), amountVal))
        if (!isSupabaseConfigured) {
          expenseData = {
            ...expenseData,
            is_pending_reimbursement: true,
            pending_reimbursement_amount: reAmt,
            pending_reimbursement_status: 'pending'
          }
        } else {
          // Patch locally after Supabase insert
          patchExpense(expenseData.id, {
            is_pending_reimbursement: true,
            pending_reimbursement_amount: reAmt,
            pending_reimbursement_status: 'pending'
          })
        }
      }

      // Add to local store
      addExpense(expenseData)

      setSuccess(`${recordType === 'expense' ? '支出' : '收入'}记录添加成功！`)
      soundManager.playSuccess()
      
      // Reset form
      setFormData({
        amount: '',
        description: '',
        wallet_id: formData.wallet_id, // Keep wallet selection
        budget_id: '',
        budget_item_id: '',
        category: categories.filter(c => c.type === recordType)[0]?.id || '',
        expense_date: new Date().toISOString().split('T')[0],
        expense_time: new Date().toTimeString().slice(0,5),
        mark_pending_reimbursement: false,
        pending_reimbursement_amount: ''
      })

    } catch (error: any) {
      setError(error.message)
    } finally {
      setLoading(false)
    }
  }

  // (Memoized values are already defined above)

  return (
    <div className="max-w-2xl mx-auto space-y-6 relative">
      <LayoutGroup>
      <div className="text-center">
        <h1 className="text-3xl font-bold text-gray-900 dark:text-white">快速记账</h1>
        <p className="mt-2 text-gray-600 dark:text-gray-400">记录每一笔收支，更好地管理财务</p>
      </div>

      {/* Type Toggle */}
      <div className="flex p-1 bg-gray-100 dark:bg-gray-800 rounded-xl mx-auto max-w-xs border border-gray-200 dark:border-gray-700">
        <button
          onClick={() => setRecordType('expense')}
          className={`relative flex-1 py-2 text-sm font-medium rounded-lg transition-all ${
            recordType === 'expense' 
              ? 'text-red-600 dark:text-red-400' 
              : 'text-gray-500 dark:text-gray-400 hover:text-gray-900 dark:hover:text-white'
          }`}
        >
          {recordType === 'expense' && (
              <motion.div
                layoutId="toggle-bg"
                className="absolute inset-0 bg-gradient-to-r from-red-500 to-red-600 shadow-md rounded-lg"
                transition={{ type: "spring", stiffness: 500, damping: 30 }}
              />
            )}
            <span className={`relative flex items-center justify-center z-10 ${recordType === 'expense' ? 'text-white' : ''}`}>
              <ArrowUpCircle className={`w-4 h-4 mr-2 ${recordType === 'expense' ? 'text-white' : ''}`} />
              支出
            </span>
          </button>
          <button
            onClick={() => setRecordType('income')}
            className={`relative flex-1 py-2 text-sm font-medium rounded-lg transition-all ${
              recordType === 'income' 
                ? 'text-white' 
                : 'text-gray-500 dark:text-gray-400 hover:text-gray-900 dark:hover:text-white'
            }`}
          >
            {recordType === 'income' && (
              <motion.div
                layoutId="toggle-bg"
                className="absolute inset-0 bg-gradient-to-r from-green-500 to-green-600 shadow-md rounded-lg"
                transition={{ type: "spring", stiffness: 500, damping: 30 }}
              />
            )}
            <span className={`relative flex items-center justify-center z-10 ${recordType === 'income' ? 'text-white' : ''}`}>
              <ArrowDownCircle className={`w-4 h-4 mr-2 ${recordType === 'income' ? 'text-white' : ''}`} />
              收入
            </span>
          </button>
      </div>

      {/* Budget Overview - Only for Expense */}
      <motion.div layout className="relative">
        <AnimatePresence mode="popLayout">
          {recordType === 'expense' && availableBudgetItems.length > 0 && (
            <motion.div
              key="budget-overview"
              layout
              initial={{ opacity: 0, y: -12 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -12 }}
              transition={{ type: 'tween', ease: 'easeOut', duration: 0.18, layout: { duration: 0.18, ease: 'easeOut' } }}
              style={{ transformOrigin: 'top', willChange: 'transform, opacity' }}
              className="bg-white dark:bg-gray-800 rounded-lg shadow-sm border border-gray-200 dark:border-gray-700 p-6 mb-6 overflow-hidden"
            >
              <h3 className="text-lg font-medium text-gray-900 dark:text-white mb-4">本月预算概览</h3>
              <div className="grid grid-cols-3 gap-4 text-center">
                <div>
                  <p className="text-sm text-gray-500 dark:text-gray-400">总预算</p>
                  <motion.p 
                    layout
                    initial={{ opacity: 0.6 }}
                    animate={{ opacity: 1 }}
                    transition={{ duration: 0.2 }}
                    className="text-xl font-semibold text-gray-900 dark:text-white"
                  >
                    ¥{totalBudgetAmount.toFixed(2)}
                  </motion.p>
                </div>
                <div>
                  <p className="text-sm text-gray-500 dark:text-gray-400">已支出</p>
                  <motion.p 
                    layout
                    initial={{ opacity: 0.6 }}
                    animate={{ opacity: 1 }}
                    transition={{ duration: 0.2 }}
                    className="text-xl font-semibold text-red-600 dark:text-red-400"
                  >
                    ¥{totalSpentAmount.toFixed(2)}
                  </motion.p>
                </div>
                <div>
                  <p className="text-sm text-gray-500 dark:text-gray-400">剩余预算</p>
                  <p className={`text-xl font-semibold ${
                    remainingBudget >= 0 ? 'text-green-600 dark:text-green-400' : 'text-red-600 dark:text-red-400'
                  }`}>
                    <motion.span 
                      layout
                      initial={{ y: -4, opacity: 0 }}
                      animate={{ y: 0, opacity: 1 }}
                      transition={{ type: 'spring', stiffness: 500, damping: 24 }}
                    >
                      ¥{remainingBudget.toFixed(2)}
                    </motion.span>
                  </p>
                </div>
              </div>
            </motion.div>
          )}
        </AnimatePresence>
      </motion.div>

      {/* Form */}
      <motion.div 
        layout
        transition={{ type: "spring", stiffness: 500, damping: 30 }}
        className="bg-white dark:bg-gray-800 rounded-lg shadow-sm border border-gray-200 dark:border-gray-700 p-6 relative z-10"
      >
        <form onSubmit={handleSubmit} className="space-y-6">
          {error && (
            <div className="bg-red-50 dark:bg-red-900/20 border border-red-200 dark:border-red-800 text-red-700 dark:text-red-300 px-4 py-3 rounded-md text-sm">
              {error}
            </div>
          )}

          {/* Amount */}
          <AnimatePresence mode="popLayout">
            <motion.div
              key={recordType}
              layout
              initial={{ opacity: 0, y: 8 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -8 }}
              transition={{ type: 'tween', ease: 'easeOut', duration: 0.18, layout: { duration: 0.18, ease: 'easeOut' } }}
              style={{ willChange: 'transform, opacity' }}
            >
              <label htmlFor="amount" className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">
                {recordType === 'expense' ? '支出金额' : '收入金额'}
              </label>
              <div className="relative">
                <div className="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none">
                  <DollarSign className="h-5 w-5 text-gray-400" />
                </div>
                <input
                  type="number"
                  id="amount"
                  step="0.01"
                  min="0"
                  required
                  value={formData.amount}
                  onChange={(e) => setFormData({ ...formData, amount: e.target.value })}
                  className={`block w-full pl-10 pr-3 py-3 border border-gray-300 dark:border-gray-600 rounded-md leading-5 bg-white dark:bg-gray-700 placeholder-gray-500 dark:placeholder-gray-400 focus:outline-none focus:placeholder-gray-400 dark:focus:placeholder-gray-500 focus:ring-1 text-lg text-gray-900 dark:text-white ${
                    recordType === 'expense' 
                      ? 'focus:ring-red-500 focus:border-red-500' 
                      : 'focus:ring-green-500 focus:border-green-500'
                  }`}
                  placeholder="0.00"
                />
              </div>
            </motion.div>
          </AnimatePresence>

          {/* Categories */}
          <div>
            <div className="flex justify-between items-center mb-2">
              <label className="block text-sm font-medium text-gray-700 dark:text-gray-300">
                分类
              </label>
              <button
                type="button"
                onClick={() => setShowCategoryModal(true)}
                className="text-xs text-primary-600 dark:text-primary-400 hover:text-primary-700 dark:hover:text-primary-300 flex items-center"
              >
                <Plus className="w-3 h-3 mr-1" />
                自定义分类
              </button>
            </div>
            <motion.div 
              key={recordType}
              className="grid grid-cols-3 sm:grid-cols-4 gap-3"
              initial="hidden"
              animate="visible"
              variants={{
                hidden: { opacity: 0 },
                visible: {
                  opacity: 1,
                  transition: {
                    staggerChildren: 0.02
                  }
                }
              }}
            >
              {currentCategories.map((category) => (
                <motion.div 
                  key={category.id} 
                  className="relative group"
                  variants={{
                    hidden: { opacity: 0, y: 10, scale: 0.95 },
                    visible: { 
                      opacity: 1, 
                      y: 0, 
                      scale: 1,
                      transition: { type: "spring", stiffness: 600, damping: 20 }
                    }
                  }}
                >
                  <button
                    type="button"
                    onClick={() => setFormData({ ...formData, category: category.id })}
                    className={`w-full p-3 border rounded-lg text-center transition-colors ${
                      formData.category === category.id
                        ? recordType === 'expense'
                          ? 'border-red-500 bg-red-50 dark:bg-red-900/20 text-red-700 dark:text-red-300'
                          : 'border-green-500 bg-green-50 dark:bg-green-900/20 text-green-700 dark:text-green-300'
                        : 'border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-700 text-gray-700 dark:text-gray-300 hover:border-gray-400 dark:hover:border-gray-500'
                    }`}
                  >
                    <div className="text-2xl mb-1">{category.icon}</div>
                    <div className="text-sm font-medium truncate">{category.name}</div>
                  </button>
                </motion.div>
              ))}
            </motion.div>
          </div>

          {/* Description */}
          <div>
            <label htmlFor="description" className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">
              备注说明
            </label>
            <div className="relative">
              <div className="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none">
                <Tag className="h-5 w-5 text-gray-400" />
              </div>
              <input
                type="text"
                id="description"
                value={formData.description}
                onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                className={`block w-full pl-10 pr-3 py-3 border border-gray-300 dark:border-gray-600 rounded-md leading-5 bg-white dark:bg-gray-700 placeholder-gray-500 dark:placeholder-gray-400 focus:outline-none focus:placeholder-gray-400 dark:focus:placeholder-gray-500 focus:ring-1 text-gray-900 dark:text-white ${
                  recordType === 'expense' 
                    ? 'focus:ring-red-500 focus:border-red-500' 
                    : 'focus:ring-green-500 focus:border-green-500'
                }`}
                placeholder="添加备注（可选）"
              />
            </div>
            {/* Quick Tags */}
            <div className="flex flex-wrap gap-2 mt-2">
              {profile?.tags?.map(tag => (
                <button 
                  key={tag} 
                  type="button"
                  onClick={() => setFormData({...formData, description: tag})}
                  className="px-2 py-1 bg-gray-100 dark:bg-gray-700 rounded-full text-xs text-gray-600 dark:text-gray-300 hover:bg-gray-200 dark:hover:bg-gray-600 transition-colors"
                >
                  {tag}
                </button>
              ))}
              <Link to="/settings" className="px-2 py-1 border border-dashed border-gray-300 dark:border-gray-600 rounded-full text-xs text-gray-400 hover:text-gray-600 dark:hover:text-gray-300 transition-colors">
                + 管理标签
              </Link>
            </div>
          </div>

          {/* Wallet */}
          <motion.div layout key={`wallet-${recordType}`} initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }}>
            <CustomSelect
              label={recordType === 'expense' ? '支付钱包' : '入账钱包'}
              value={formData.wallet_id}
              onChange={(val) => setFormData({ ...formData, wallet_id: val })}
              options={wallets.map(w => ({
                value: w.id,
                label: w.name,
                subLabel: `余额：¥${w.balance.toFixed(2)}`,
                icon: <Wallet className="w-4 h-4 text-gray-500" />
              }))}
              placeholder={recordType === 'expense' ? '选择支付钱包' : '选择入账钱包'}
              icon={Wallet}
              highlightColor={recordType === 'expense' ? 'red' : 'green'}
            />
          </motion.div>

          {/* Budget Association (Only for Expense) */}
          {recordType === 'expense' && (
            <motion.div layout className="space-y-4">
              <CustomSelect
                label="关联预算计划（可选）"
                value={formData.budget_id}
                onChange={(val) => setFormData({ 
                  ...formData, 
                  budget_id: val,
                  budget_item_id: '' // Reset item when budget changes
                })}
                options={availableBudgets.map(b => {
                  const total = budgetItems
                    .filter(i => i.budget_id === b.id)
                    .reduce((sum, i) => sum + i.budget_amount, 0)
                  return {
                    value: b.id,
                    label: b.name,
                    subLabel: `¥${total}`,
                    icon: <Calendar className="w-4 h-4 text-gray-500" />
                  }
                })}
                placeholder="不指定预算计划"
                icon={Calendar}
                highlightColor="red"
              />

              {/* Show item selector if budget is selected OR if items are available */}
              {(formData.budget_id || availableBudgetItems.length > 0) && (
                <CustomSelect
                  label="关联预算小项（可选）"
                  value={formData.budget_item_id}
                  onChange={(val) => {
                     const itemId = val
                     const item = budgetItems.find(i => i.id === itemId)
                     setFormData({ 
                       ...formData, 
                       budget_item_id: itemId,
                       budget_id: item ? item.budget_id : formData.budget_id 
                     })
                  }}
                  options={availableBudgetItems.map(item => {
                    const budget = budgets.find(b => b.id === item.budget_id)
                    const spent = budget ? calculateItemSpent(item, budget, expenses, new Date(formData.expense_date)) : item.spent_amount
                    const remaining = item.budget_amount - spent
                    return {
                      value: item.id,
                      label: formData.budget_id ? item.name : `${getBudgetName(item.budget_id)} - ${item.name}`,
                      subLabel: `剩余：¥${remaining.toFixed(2)}`,
                      icon: <Tag className="w-4 h-4 text-gray-500" />
                    }
                  })}
                  placeholder="不关联预算小项"
                  icon={Tag}
                  highlightColor="red"
                />
              )}

              {recordType === 'expense' && (
                <div className="grid grid-cols-2 gap-3">
                  <button
                    type="button"
                    onClick={() => {
                      const toggled = !formData.mark_pending_reimbursement
                      setFormData(prev => ({
                        ...prev,
                        mark_pending_reimbursement: toggled,
                        pending_reimbursement_amount: toggled && !prev.pending_reimbursement_amount ? prev.amount : prev.pending_reimbursement_amount
                      }))
                    }}
                    className={`px-3 py-2 rounded-lg text-sm border ${formData.mark_pending_reimbursement ? 'border-emerald-600 text-emerald-700 bg-emerald-50 dark:bg-emerald-900/20' : 'border-gray-300 dark:border-gray-600 text-gray-600 dark:text-gray-300'}`}
                  >
                    标记为待报销
                  </button>
                  {formData.mark_pending_reimbursement && (
                    <input
                      type="number"
                      min="0"
                      step="0.01"
                      value={formData.pending_reimbursement_amount}
                      onChange={(e) => setFormData({ ...formData, pending_reimbursement_amount: e.target.value })}
                      className="w-full px-3 py-2 rounded-lg text-sm border border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-700 text-gray-900 dark:text-white"
                      placeholder="报销金额"
                    />
                  )}
                </div>
              )}
            </motion.div>
          )}

          {/* Date & Time */}
          <div className="grid grid-cols-2 gap-3 mt-4 relative z-0">
            <div className="relative z-20">
              <DatePicker
                label="日期"
                value={formData.expense_date}
                onChange={(d) => setFormData({ ...formData, expense_date: d })}
                className="relative"
              />
            </div>
            <div className="relative z-20">
              <TimePicker
                label="时间"
                value={formData.expense_time}
                onChange={(t) => setFormData({ ...formData, expense_time: t })}
                minuteStep={5}
              />
            </div>
          </div>

          {/* Submit Button */}
          <button
            type="submit"
            disabled={loading}
            className={`w-full flex justify-center py-3 px-4 border border-transparent rounded-md shadow-sm text-sm font-medium text-white focus:outline-none focus:ring-2 focus:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed ${
              recordType === 'expense'
                ? 'bg-red-600 hover:bg-red-700 focus:ring-red-500'
                : 'bg-green-600 hover:bg-green-700 focus:ring-green-500'
            }`}
          >
            {loading ? (
              <>
                <div className="animate-spin rounded-full h-4 w-4 border-b-2 border-white mr-2"></div>
                添加中...
              </>
            ) : (
              <>
                <Plus className="h-4 w-4 mr-2" />
                {recordType === 'expense' ? '添加支出记录' : '添加收入记录'}
              </>
            )}
          </button>
        </form>
      </motion.div>

      {/* Custom Category Modal */}
      <AnimatePresence>
        {showCategoryModal && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm p-4">
            <motion.div
              initial={{ scale: 0.9, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              exit={{ scale: 0.9, opacity: 0 }}
              className="bg-white dark:bg-gray-800 rounded-2xl p-6 w-full max-w-sm shadow-xl"
            >
              <div className="flex justify-between items-center mb-4">
                <h3 className="text-lg font-bold text-gray-900 dark:text-white">添加自定义分类</h3>
                <button onClick={() => setShowCategoryModal(false)} className="text-gray-400 hover:text-gray-500 dark:hover:text-gray-300">
                  <X className="w-5 h-5" />
                </button>
              </div>
              
              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">分类名称</label>
                  <input
                    type="text"
                    value={newCategoryName}
                    onChange={(e) => setNewCategoryName(e.target.value)}
                    placeholder="例如：宠物、健身"
                    className="w-full px-3 py-2 border border-gray-300 dark:border-gray-600 rounded-lg focus:outline-none focus:ring-2 focus:ring-primary-500 bg-white dark:bg-gray-700 text-gray-900 dark:text-white placeholder-gray-400 dark:placeholder-gray-500"
                  />
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">图标 (Emoji)</label>
                  <input
                    type="text"
                    value={newCategoryIcon}
                    onChange={(e) => setNewCategoryIcon(e.target.value)}
                    placeholder="例如：🐶"
                    className="w-full px-3 py-2 border border-gray-300 dark:border-gray-600 rounded-lg focus:outline-none focus:ring-2 focus:ring-primary-500 bg-white dark:bg-gray-700 text-gray-900 dark:text-white placeholder-gray-400 dark:placeholder-gray-500"
                  />
                </div>
                <button
                  onClick={handleAddCategory}
                  className="w-full py-2 bg-primary-600 text-white rounded-lg font-medium hover:bg-primary-700"
                >
                  确认添加
                </button>
              </div>
            </motion.div>
          </div>
        )}
      </AnimatePresence>

      {/* Success Animation */}
      <AnimatePresence>
        {success && (
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm"
          >
            <motion.div
              initial={{ scale: 0.8, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              exit={{ scale: 0.8, opacity: 0 }}
              className="bg-white dark:bg-gray-800 rounded-2xl p-8 shadow-2xl flex flex-col items-center min-w-[200px]"
            >
              <SuccessCheckmark size={80} />
              <p className="mt-4 text-lg font-medium text-gray-900 dark:text-white">{success}</p>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>

      </LayoutGroup>
    </div>
  )
}
