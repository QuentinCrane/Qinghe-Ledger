import { useState, useEffect } from 'react'
import { createPortal } from 'react-dom'
import { Link, useNavigate } from 'react-router-dom'
import { supabase, isSupabaseConfigured } from '../lib/supabase'
import { useBudgetStore, Budget } from '../stores/budgets'
import { useExpenseStore } from '../stores/expenses'
import { useWalletStore } from '../stores/wallets'
import { useThemeStore, themeColors } from '../stores/theme'
import { useBudgetTemplateStore, BudgetTemplate } from '../stores/budgetTemplates'
import { Plus, Edit, Trash2, TrendingUp, DollarSign, Calendar, ArrowLeft, PieChart as PieChartIcon, Activity, X, Calculator, CheckCircle2, Save, FileDown, FileUp, Target, Wallet as WalletIcon, Circle, Upload, Download, Trophy, Zap, ArrowUpCircle, CreditCard } from 'lucide-react'
import { isSameMonth, parseISO, format } from 'date-fns'
import PageTransition from '../components/PageTransition'
import CircularProgress from '../components/CircularProgress'
import { motion, AnimatePresence } from 'framer-motion'

import { PieChart, Pie, Cell, ResponsiveContainer, Tooltip } from 'recharts'
import { calculateBudgetSpent } from '../utils/budgetUtils'

const COLORS = ['#10B981', '#3B82F6', '#F59E0B', '#EF4444', '#8B5CF6', '#EC4899', '#6366F1']

export default function Budgets() {
  const navigate = useNavigate()
  const { themeColor, isDarkMode } = useThemeStore()
  const { budgets, setBudgets, addBudget, updateBudget, budgetItems, setBudgetItems, updateBudgetItem, addBudgetItem } = useBudgetStore()
  const { expenses, patchExpense, addExpense } = useExpenseStore()
  const { wallets, setWallets, updateWallet } = useWalletStore()
  const { templates, addTemplate, deleteTemplate, updateTemplate } = useBudgetTemplateStore()
  
  const [showModal, setShowModal] = useState(false)
  const [showTemplateModal, setShowTemplateModal] = useState(false)
  const [editingBudget, setEditingBudget] = useState<Budget | null>(null)
  const [loading, setLoading] = useState(true)
  const [selectedWalletIds, setSelectedWalletIds] = useState<string[]>([])
  const [showActivityRanking, setShowActivityRanking] = useState(false)
  const [selectedMonth, setSelectedMonth] = useState(format(new Date(), 'yyyy-MM'))

  const handleExportBudget = (budget: Budget) => {
    const items = budgetItems.filter(i => i.budget_id === budget.id)
    const budgetExpenses = expenses.filter(e => {
        if (e.budget_id === budget.id) return true
        if (e.budget_item_id && items.some(i => i.id === e.budget_item_id)) return true
        return false
    })
    
    const exportData = {
      budget,
      items,
      expenses: budgetExpenses,
      exportedAt: new Date().toISOString(),
      version: '1.0'
    }
    
    const dataStr = JSON.stringify(exportData, null, 2)
    const blob = new Blob([dataStr], { type: 'application/json' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `budget_${budget.name}_${format(new Date(), 'yyyyMMdd')}.json`
    document.body.appendChild(a)
    a.click()
    document.body.removeChild(a)
    URL.revokeObjectURL(url)
  }

  const handleImportArchive = (event: React.ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0]
    if (!file) return

    const reader = new FileReader()
    reader.onload = (e) => {
      try {
        const json = JSON.parse(e.target?.result as string)
        if (!json.budget || !json.items) {
          alert('无效的归档文件：必须包含 budget 和 items 数据')
          return
        }

        if (confirm(`确定要导入归档 "${json.budget.name}" 吗？这可能会覆盖现有的相同 ID 的数据。`)) {
          // Import Budget
          const existingBudget = budgets.find(b => b.id === json.budget.id)
          if (existingBudget) {
            updateBudget(json.budget.id, json.budget)
          } else {
            addBudget(json.budget)
          }

          // Import Items
          json.items.forEach((item: any) => {
            const existingItem = budgetItems.find(i => i.id === item.id)
            if (existingItem) {
              updateBudgetItem(item.id, item)
            } else {
              addBudgetItem(item)
            }
          })

          // Import Expenses
          if (json.expenses && Array.isArray(json.expenses)) {
            json.expenses.forEach((exp: any) => {
              const existingExp = expenses.find(e => e.id === exp.id)
              if (existingExp) {
                patchExpense(exp.id, exp)
              } else {
                addExpense(exp)
              }
            })
          }
          
          alert('导入成功！')
        }
      } catch (error) {
        console.error('Import failed', error)
        alert('导入失败：文件格式错误')
      }
      event.target.value = ''
    }
    reader.readAsText(file)
  }
  
  // Template Editing State
  const [editingTemplate, setEditingTemplate] = useState<BudgetTemplate | null>(null)
  const [showEditTemplateModal, setShowEditTemplateModal] = useState(false)
  const [templateForm, setTemplateForm] = useState({
    name: '',
    totalAmount: 0,
    items: [] as any[]
  })

  const [formData, setFormData] = useState({
    name: '',
    period: 'monthly',
    start_date: '',
    end_date: ''
  })

  // Calculate total spent reactively based on ALL active budgets
  // This ensures consistency with the individual budget cards
  const totalSpent = budgets
    .filter(b => b.status !== 'archived')
    .reduce((sum, budget) => sum + calculateBudgetSpent(budget, budgetItems, expenses), 0)

  // Pending reimbursement states
  const [reimburseWalletId, setReimburseWalletId] = useState<string>('')
  const [showPendingList, setShowPendingList] = useState(false)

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

      // Load Budgets
      const { data: budgetsData, error: budgetsError } = await supabase
        .from('budgets')
        .select('*')
        .eq('user_id', user.id)
        .order('created_at', { ascending: false })

      if (budgetsError) throw budgetsError
      if (budgetsData) {
        setBudgets(budgetsData)
      }

      // Load Wallets
      const { data: walletsData } = await supabase
        .from('wallets')
        .select('*')
        .eq('user_id', user.id)
      
      if (walletsData) {
        setWallets(walletsData)
      }

      // Load Budget Items
      const { data: itemsData } = await supabase
        .from('budget_items')
        .select('*')
      
      if (itemsData) {
        const merged = itemsData.map((remote: any) => {
          const local = budgetItems.find(i => i.id === remote.id)
          return { ...remote, pending_reimbursement_amount: local?.pending_reimbursement_amount || 0 }
        })
        setBudgetItems(merged)
      }
      
      // Note: We rely on the global expenses store for calculations to ensure consistency.
      // If expenses are not loaded in the store yet, we might need to fetch them here or assume App.tsx loads them.
      // For this demo, we assume expenses are managed by useExpenseStore and synced.

    } catch (error) {
      console.error('加载数据失败:', error)
    } finally {
      setLoading(false)
    }
  }

  const handleEditTemplateClick = (template: BudgetTemplate) => {
    setEditingTemplate(template)
    setTemplateForm({
      name: template.name,
      totalAmount: template.totalAmount,
      items: JSON.parse(JSON.stringify(template.items)) // Deep copy
    })
    setShowEditTemplateModal(true)
  }

  const handleDeleteTemplate = (id: string) => {
    if (confirm('确定要删除这个模板吗？')) {
      deleteTemplate(id)
    }
  }

  const handleSaveTemplateEdit = (e: React.FormEvent) => {
    e.preventDefault()
    if (!editingTemplate) return

    const newTotal = templateForm.items.reduce((sum, item) => sum + item.budget_amount, 0)
    
    updateTemplate(editingTemplate.id, {
      name: templateForm.name,
      items: templateForm.items,
      totalAmount: newTotal
    })
    
    setShowEditTemplateModal(false)
    setEditingTemplate(null)
  }

  const handleTemplateItemChange = (index: number, field: string, value: any) => {
    const newItems = [...templateForm.items]
    newItems[index] = { ...newItems[index], [field]: value }
    setTemplateForm({ ...templateForm, items: newItems })
  }

  const handleDeleteTemplateItem = (index: number) => {
    const newItems = templateForm.items.filter((_, i) => i !== index)
    setTemplateForm({ ...templateForm, items: newItems })
  }

  const handleAddTemplateItem = () => {
    setTemplateForm({
      ...templateForm,
      items: [
        ...templateForm.items,
        { name: '', budget_amount: 0, category: 'other', icon: '💡' }
      ]
    })
  }

  const handleExportTemplate = (template: BudgetTemplate) => {
    const dataStr = JSON.stringify(template, null, 2)
    const blob = new Blob([dataStr], { type: 'application/json' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `${template.name}_template.json`
    document.body.appendChild(a)
    a.click()
    document.body.removeChild(a)
    URL.revokeObjectURL(url)
  }

  const handleImportTemplate = (event: React.ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0]
    if (!file) return

    const reader = new FileReader()
    reader.onload = (e) => {
      try {
        const json = JSON.parse(e.target?.result as string)
        // Basic validation
        if (json.name && Array.isArray(json.items)) {
           // Ensure ID is new to avoid collision if importing same template
           const newTemplate = {
             ...json,
             id: crypto.randomUUID(),
             name: `${json.name} (导入)`
           }
           addTemplate(newTemplate)
           alert('模板导入成功！')
        } else {
           alert('无效的模板文件格式')
        }
      } catch (error) {
        console.error('Import failed', error)
        alert('导入失败：文件格式错误')
      }
      // Reset input
      event.target.value = ''
    }
    reader.readAsText(file)
  }

  const handleSaveAsTemplate = (budget: Budget) => {
    const items = budgetItems.filter(item => item.budget_id === budget.id)
    const template = {
      id: crypto.randomUUID(),
      name: `${budget.name} 模板`,
      items: items.map(({ name, budget_amount, category, icon }) => ({
        name,
        budget_amount,
        category,
        icon
      })),
      totalAmount: items.reduce((sum, item) => sum + item.budget_amount, 0)
    }
    addTemplate(template)
    alert('已保存为模板！您可以在设置中管理模板。')
  }

  const handleUseTemplate = async (template: any) => {
    // Create new budget from template
    const newBudgetStub = {
       name: template.name.replace(' 模板', ''),
       period: 'monthly',
       start_date: new Date().toISOString(), // placeholder
       end_date: new Date().toISOString() // placeholder
    }
    
    // We reuse the form submission logic but pre-fill or auto-submit?
    // Let's just auto-create for simplicity or fill the form.
    // Actually, better to fill the form and let user confirm name/dates.
    // But we also need to carry over the items...
    // The current form only creates the budget SHELL.
    // If I use the form, I can't easily pass the items to be created AFTER the budget is created unless I store them in a temp state.
    
    // Strategy: Create immediately with defaults.
    try {
       const { data: { user } } = await supabase.auth.getUser()
       if (!user) return

       // 1. Create Budget
       let newBudget: Budget
       
       const budgetData = {
         name: newBudgetStub.name,
         period: 'monthly', // Default to monthly
         total_amount: 0, // Will be updated
         user_id: user.id
       }

       if (!isSupabaseConfigured) {
          newBudget = {
            ...budgetData,
            id: `local-${Date.now()}`,
            created_at: new Date().toISOString(),
            user_id: 'admin-local',
            start_date: undefined,
            end_date: undefined
          } as Budget
          addBudget(newBudget)
       } else {
          const { data, error } = await supabase.from('budgets').insert(budgetData).select().single()
          if (error) throw error
          newBudget = data
          addBudget(newBudget)
       }

       // 2. Create Items
       const newItems = template.items.map((item: any) => ({
         ...item,
         budget_id: newBudget.id,
         spent_amount: 0,
         user_id: user.id
       }))

       if (!isSupabaseConfigured) {
          const itemsWithIds = newItems.map((item: any) => ({ ...item, id: `local-item-${crypto.randomUUID()}` }))
          setBudgetItems([...budgetItems, ...itemsWithIds])
       } else {
          const { data: createdItems, error: itemsError } = await supabase.from('budget_items').insert(newItems).select()
          if (itemsError) throw itemsError
          if (createdItems) {
             setBudgetItems([...budgetItems, ...createdItems])
          }
       }
       
       setShowTemplateModal(false)
       alert('已从模板创建预算！')
    } catch (e) {
       console.error(e)
       alert('创建失败')
    }
  }

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!isSupabaseConfigured) {
      if (editingBudget) {
        updateBudget(editingBudget.id, {
          name: formData.name,
          period: formData.period,
          start_date: formData.period === 'custom' ? formData.start_date : undefined,
          end_date: formData.period === 'custom' ? formData.end_date : undefined,
        })
      } else {
        const localBudget: Budget = {
          id: `local-${Date.now()}`,
          user_id: 'admin-local',
          name: formData.name,
          total_amount: 0, // Auto-calculated from items
          period: formData.period,
          start_date: formData.period === 'custom' ? formData.start_date : undefined,
          end_date: formData.period === 'custom' ? formData.end_date : undefined,
          created_at: new Date().toISOString()
        }
        addBudget(localBudget)
      }
      resetForm()
      return
    }
    try {
      const { data: { user } } = await supabase.auth.getUser()
      if (!user) return

      if (editingBudget) {
        const { data, error } = await supabase
          .from('budgets')
          .update({
            name: formData.name,
            period: formData.period,
            start_date: formData.period === 'custom' ? formData.start_date : null,
            end_date: formData.period === 'custom' ? formData.end_date : null,
          })
          .eq('id', editingBudget.id)
          .select()
          .single()

        if (error) throw error
        if (data) {
          updateBudget(editingBudget.id, data)
        }
      } else {
        const { data, error } = await supabase
          .from('budgets')
          .insert({
            ...formData,
            total_amount: 0, // Auto-calculated from items
            user_id: user.id
          })
          .select()
          .single()

        if (error) throw error
        if (data) {
          addBudget(data)
        }
      }
      resetForm()
    } catch (error) {
      console.error('保存预算失败:', error)
    }
  }

  const handleEdit = (budget: Budget) => {
    setEditingBudget(budget)
    setFormData({
      name: budget.name,
      period: budget.period,
      start_date: budget.start_date || '',
      end_date: budget.end_date || ''
    })
    setShowModal(true)
  }

  const handleDelete = async (id: string) => {
    if (!confirm('确定要删除这个预算计划吗？')) return
    if (!isSupabaseConfigured) {
      setBudgets(budgets.filter(b => b.id !== id))
      return
    }
    try {
      const { error } = await supabase
        .from('budgets')
        .delete()
        .eq('id', id)

      if (error) throw error
      loadData() // Reload to update everything
    } catch (error) {
      console.error('删除预算失败:', error)
    }
  }

  const resetForm = () => {
    setFormData({ name: '', period: 'monthly', start_date: '', end_date: '' })
    setEditingBudget(null)
    setShowModal(false)
  }

  useEffect(() => {
    if (wallets.length > 0 && selectedWalletIds.length === 0) {
       setSelectedWalletIds(wallets.map(w => w.id))
    }
  }, [wallets.length])

  const toggleWallet = (id: string) => {
    if (selectedWalletIds.includes(id)) {
      setSelectedWalletIds(selectedWalletIds.filter(wid => wid !== id))
    } else {
      setSelectedWalletIds([...selectedWalletIds, id])
    }
  }

  // Calculate total budget amount from all items across all budgets
  const activeBudgetIds = budgets.filter(b => b.status !== 'archived').map(b => b.id)
  const totalBudgetAmount = budgetItems
    .filter(item => activeBudgetIds.includes(item.budget_id))
    .reduce((sum, item) => sum + item.budget_amount, 0)
  const budgetHealth = totalBudgetAmount > 0 ? Math.min((totalSpent / totalBudgetAmount) * 100, 100) : 0
  
  const totalDisposable = wallets
    .filter(w => selectedWalletIds.includes(w.id))
    .reduce((sum, w) => sum + w.balance, 0)
  const remainingQuota = totalBudgetAmount - totalSpent
  const remainingBudgetAmount = Math.max(0, totalBudgetAmount - totalSpent)
  const remainingDisposable = totalDisposable - remainingBudgetAmount
  const budgetOccupancy = totalDisposable > 0 ? (remainingBudgetAmount / totalDisposable) * 100 : 0

  // Initialize default reimburse wallet
  useEffect(() => {
    if (!reimburseWalletId && wallets.length > 0) {
      setReimburseWalletId(wallets[0].id)
    }
  }, [wallets.length])

  const pendingExpenses = expenses.filter(e => e.type === 'expense' && e.is_pending_reimbursement && (e.pending_reimbursement_status !== 'reimbursed')).sort((a, b) => new Date(b.created_at).getTime() - new Date(a.created_at).getTime())

  const handleConfirmAddReimbursement = () => {}

  const handleReimburseToWallet = async (expenseId: string) => {
    const exp = expenses.find(e => e.id === expenseId)
    if (!exp) return
    const amount = Math.max(0, Math.min(exp.pending_reimbursement_amount || 0, exp.amount))
    if (amount <= 0) return
    const wallet = wallets.find(w => w.id === reimburseWalletId)
    if (!wallet) return

    const reimbursedAt = new Date().toISOString()
    let nextWalletBalance: number | null = null

    try {
      if (isSupabaseConfigured) {
        const { data: walletData, error: walletReadError } = await supabase
          .from('wallets')
          .select('balance')
          .eq('id', wallet.id)
          .single()
        if (walletReadError) throw walletReadError

        const newBalance = (walletData?.balance || 0) + amount
        nextWalletBalance = newBalance
        const { error: walletUpdateError } = await supabase
          .from('wallets')
          .update({ balance: newBalance })
          .eq('id', wallet.id)
        if (walletUpdateError) throw walletUpdateError

        const { error: expenseUpdateError } = await supabase
          .from('expenses')
          .update({ pending_reimbursement_status: 'reimbursed', reimbursed_at: reimbursedAt, reimburse_wallet_id: wallet.id })
          .eq('id', expenseId)
        if (expenseUpdateError) throw expenseUpdateError
      }

      updateWallet(wallet.id, { balance: nextWalletBalance ?? (wallet.balance + amount) })
      patchExpense(expenseId, { pending_reimbursement_status: 'reimbursed', reimbursed_at: reimbursedAt, reimburse_wallet_id: wallet.id })

      if (exp.budget_item_id && exp.is_pending_reimbursement && exp.pending_reimbursement_status !== 'reimbursed') {
        const item = budgetItems.find(i => i.id === exp.budget_item_id)
        if (item) {
          const prev = item.pending_reimbursement_amount || 0
          updateBudgetItem(item.id, { pending_reimbursement_amount: Math.max(0, prev - amount) })
        }
      }
    } catch (error) {
      console.error('报销入账失败:', error)
      alert('报销入账失败')
    }
  }

  return (
    <PageTransition className="space-y-8 pb-24">
      {/* Header Section with Shared Layout Transition */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <motion.div 
          layoutId="budget-health-card"
          onClick={() => navigate('/transactions', { state: { filterBudgetExpense: true } })}
          className="lg:col-span-1 bg-white dark:bg-gray-800 rounded-[2rem] p-8 shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/50 dark:border-gray-700 flex flex-col items-center justify-center relative backdrop-blur-xl overflow-hidden cursor-pointer hover:shadow-2xl transition-shadow"
        >
          <div className="absolute top-6 left-6 bg-gray-50 dark:bg-gray-700 px-3 py-1 rounded-full z-10">
            <h3 className="text-gray-500 dark:text-gray-400 font-medium text-sm">预算总览</h3>
          </div>
          
          <div className="mt-8 relative z-10">
            <CircularProgress 
              value={Math.min(totalSpent, totalBudgetAmount || 1)} 
              max={totalBudgetAmount || 1} 
              size={220} 
              strokeWidth={20}
              color={budgetHealth > 90 ? '#EF4444' : budgetHealth > 75 ? '#F59E0B' : '#10B981'}
              trackColor={isDarkMode ? '#374151' : '#F3F4F6'}
              showValue={false}
            >
               <div className="flex flex-col items-center mt-2">
                 <span className="text-xs text-gray-400 dark:text-gray-500 uppercase tracking-wider mb-1">已用额度</span>
                 <span className={`text-3xl font-bold ${totalSpent > totalBudgetAmount ? 'text-red-500' : 'text-gray-900 dark:text-white'}`}>
                   {totalBudgetAmount > 0 ? ((totalSpent / totalBudgetAmount) * 100).toFixed(0) : (totalSpent > 0 ? '∞' : '0')}%
                 </span>
                 <span className="text-sm text-gray-400 dark:text-gray-500 mt-1 font-medium">
                   <span className={`${budgetHealth > 90 ? 'text-red-500' : budgetHealth > 75 ? 'text-yellow-500' : 'text-green-500'}`}>¥{totalSpent.toFixed(2)}</span>
                   <span className="mx-1 text-gray-300 dark:text-gray-600">/</span>
                   <span>¥{totalBudgetAmount.toFixed(0)}</span>
                 </span>
                 {totalSpent > totalBudgetAmount && (
                   <span className="text-[10px] text-red-500 font-bold mt-1 px-2 py-0.5 bg-red-50 dark:bg-red-900/20 rounded-full">
                     超支 {totalBudgetAmount > 0 ? ((totalSpent / totalBudgetAmount * 100) - 100).toFixed(0) : '∞'}%
                   </span>
                 )}
               </div>
            </CircularProgress>
            
          </div>
          
          {/* Decorative background blobs */}
          <div className="absolute top-0 right-0 -mt-20 -mr-20 w-60 h-60 bg-green-100 dark:bg-green-900/20 rounded-full blur-[60px] opacity-50"></div>
          <div className="absolute bottom-0 left-0 -mb-20 -ml-20 w-60 h-60 bg-blue-100 dark:bg-blue-900/20 rounded-full blur-[60px] opacity-50"></div>
        </motion.div>

        <div className="lg:col-span-2 flex flex-col justify-center space-y-6">
           <motion.div 
             initial={{ opacity: 0, x: 20 }}
             animate={{ opacity: 1, x: 0 }}
             transition={{ delay: 0.2 }}
             className="flex justify-between items-center"
           >
             <div>
               <h1 className="text-3xl font-bold text-gray-900 dark:text-white">预算计划</h1>
               <p className="text-gray-500 dark:text-gray-400 mt-2">管理您的支出限额，达成理财目标</p>
             </div>
             {/* Header Actions */}
             <div className="flex flex-col sm:flex-row space-y-2 sm:space-y-0 sm:space-x-4 flex-wrap gap-y-2">
               <label className="inline-flex items-center justify-center px-4 py-2 border border-gray-300 dark:border-gray-600 shadow-sm text-sm font-medium rounded-xl text-gray-700 dark:text-gray-200 bg-white dark:bg-gray-800 hover:bg-gray-50 dark:hover:bg-gray-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-primary-500 transition-colors cursor-pointer">
                 <Upload className="mr-2 h-5 w-5 text-gray-500 dark:text-gray-400" />
                 导入归档
                 <input type="file" accept=".json" onChange={handleImportArchive} className="hidden" />
               </label>
               <button
                 onClick={() => setShowTemplateModal(true)}
                 className="inline-flex items-center justify-center px-4 py-2 border border-gray-300 dark:border-gray-600 shadow-sm text-sm font-medium rounded-xl text-gray-700 dark:text-gray-200 bg-white dark:bg-gray-800 hover:bg-gray-50 dark:hover:bg-gray-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-primary-500 transition-colors"
               >
                 <FileDown className="mr-2 h-5 w-5 text-gray-500 dark:text-gray-400" />
                 从模板创建
               </button>
               <button
                 onClick={() => {
                   setEditingBudget(null)
                   setFormData({ name: '', period: 'monthly', start_date: '', end_date: '' })
                   setShowModal(true)
                 }}
                 className="inline-flex items-center justify-center px-4 py-2 border border-transparent shadow-sm text-sm font-medium rounded-xl text-white bg-primary-600 hover:bg-primary-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-primary-500 transition-colors"
               >
                 <Plus className="mr-2 h-5 w-5" />
                 创建新预算
               </button>
           </div>
          </motion.div>

          <div className="grid grid-cols-2 gap-4">
              <motion.div 
                initial={{ opacity: 0, y: 20 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: 0.3 }}
                whileHover={{ scale: 1.02 }}
                whileTap={{ scale: 0.98 }}
                onClick={() => setShowActivityRanking(true)}
                className="bg-white/60 dark:bg-gray-800/60 backdrop-blur-md p-6 rounded-2xl border border-white/60 dark:border-gray-700 shadow-lg shadow-gray-100/50 dark:shadow-none cursor-pointer hover:shadow-xl hover:bg-white/80 dark:hover:bg-gray-800/80 transition-all"
              >
                 <div className="flex items-center space-x-4">
                   <div className="p-3 bg-primary-50 dark:bg-primary-900/20 rounded-xl text-primary-600 dark:text-primary-400">
                     <Trophy className="w-6 h-6" />
                   </div>
                   <div>
                     <p className="text-sm text-gray-500 dark:text-gray-400">活跃预算排行</p>
                     <p className="text-2xl font-bold text-gray-900 dark:text-white">{budgets.length}</p>
                   </div>
                 </div>
              </motion.div>
              
              <motion.div 
                initial={{ opacity: 0, y: 20 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: 0.4 }}
                className="bg-white/60 dark:bg-gray-800/60 backdrop-blur-md p-6 rounded-2xl border border-white/60 dark:border-gray-700 shadow-lg shadow-gray-100/50 dark:shadow-none"
              >
                 <div className="flex items-center space-x-4">
                   <div className="p-3 bg-purple-50 dark:bg-purple-900/20 rounded-xl text-purple-600 dark:text-purple-400">
                     <DollarSign className="w-6 h-6" />
                   </div>
                   <div>
                     <p className="text-sm text-gray-500 dark:text-gray-400">剩余额度</p>
                     <p className={`text-2xl font-bold ${remainingQuota < 0 ? 'text-red-500' : 'text-gray-900 dark:text-white'}`}>¥{remainingQuota.toFixed(0)}</p>
                   </div>
                 </div>
             </motion.div>

              
          </div>

           {/* 可支配资金分析 */}
           <motion.div
             initial={{ opacity: 0, y: 20 }}
             animate={{ opacity: 1, y: 0 }}
             transition={{ delay: 0.5 }}
             className="bg-white dark:bg-gray-800 rounded-2xl p-6 border border-white/50 dark:border-gray-700 shadow-lg shadow-gray-100/50 dark:shadow-none"
           >
             <div className="flex justify-between items-center mb-4">
               <div className="flex items-center">
                 <div className="p-2 bg-indigo-50 dark:bg-indigo-900/20 rounded-lg text-indigo-600 dark:text-indigo-400 mr-3">
                   <WalletIcon className="w-5 h-5" />
                 </div>
                 <div>
                   <h3 className="font-bold text-gray-900 dark:text-white text-sm">资金支配情况</h3>
                   <p className="text-xs text-gray-500 dark:text-gray-400">预算 vs 钱包余额</p>
                 </div>
               </div>
               <div className="text-right">
                 <p className="text-xs text-gray-500 dark:text-gray-400">剩余可支配</p>
                 <p className={`font-bold text-lg ${remainingDisposable < 0 ? 'text-red-600 dark:text-red-400' : 'text-indigo-600 dark:text-indigo-400'}`}>¥{remainingDisposable.toFixed(2)}</p>
               </div>
             </div>

             {/* Progress Bar */}
             <div className="relative h-3 bg-gray-100 dark:bg-gray-700 rounded-full overflow-hidden mb-3">
               <div 
                 className={`absolute top-0 left-0 h-full transition-all duration-500 ${budgetOccupancy > 100 ? 'bg-red-500' : 'bg-indigo-500'}`}
                 style={{ width: `${Math.min(budgetOccupancy, 100)}%` }}
               />
             </div>
             <div className="flex justify-between text-xs text-gray-500 dark:text-gray-400 mb-4">
               <span>剩余额度: ¥{remainingBudgetAmount.toFixed(0)} ({budgetOccupancy.toFixed(1)}%)</span>
               <span>选中钱包总额: ¥{totalDisposable.toFixed(0)}</span>
             </div>

             {/* Wallet Selection */}
             <div className="flex flex-wrap gap-2">
               {wallets.map(wallet => (
                 <button
                   key={wallet.id}
                   onClick={() => toggleWallet(wallet.id)}
                   className={`flex items-center px-2.5 py-1 rounded-full text-xs font-medium transition-colors border ${
                      selectedWalletIds.includes(wallet.id) 
                        ? 'bg-indigo-50 dark:bg-indigo-900/20 text-indigo-700 dark:text-indigo-300 border-indigo-200 dark:border-indigo-800' 
                        : 'bg-white dark:bg-gray-800 text-gray-500 dark:text-gray-400 border-gray-200 dark:border-gray-700 hover:border-gray-300 dark:hover:border-gray-600'
                   }`}
                 >
                   {selectedWalletIds.includes(wallet.id) ? <CheckCircle2 className="w-3 h-3 mr-1" /> : <Circle className="w-3 h-3 mr-1" />}
                   {wallet.name}
                 </button>
               ))}
             </div>
           </motion.div>
        </div>
      </div>

      <div className="bg-white/60 dark:bg-gray-800/60 rounded-xl border border-gray-200 dark:border-gray-700 p-4">
        <div className="flex items-center justify-between mb-2">
          <h3 className="text-sm font-medium text-gray-700 dark:text-gray-300">待报销（{pendingExpenses.length}）</h3>
          <button
            onClick={() => setShowPendingList(v => !v)}
            className="text-xs text-gray-500 dark:text-gray-400 underline"
          >
            {showPendingList ? '收起' : '展开'}
          </button>
        </div>
        {pendingExpenses.length === 0 ? (
          <p className="text-xs text-gray-500 dark:text-gray-400">暂无待报销记录</p>
        ) : (
          showPendingList && (
            <div className="space-y-3">
              <div className="flex items-center gap-3 mb-2">
                <span className="text-xs text-gray-500 dark:text-gray-400">报销入账钱包：</span>
                <select
                  className="text-xs bg-gray-50 dark:bg-gray-700 text-gray-700 dark:text-gray-300 rounded-xl px-2 py-1 border border-gray-200 dark:border-gray-600"
                  value={reimburseWalletId}
                  onChange={(e) => setReimburseWalletId(e.target.value)}
                >
                  {wallets.map(w => (
                    <option key={w.id} value={w.id}>{w.name}（¥{w.balance.toFixed(2)}）</option>
                  ))}
                </select>
              </div>
              {pendingExpenses.map(exp => (
                <div key={exp.id} className="flex items-center justify-between">
                  <div className="text-xs text-gray-700 dark:text-gray-300">
                    <span className="font-medium">{exp.description || '未命名支出'}</span>
                    <span className="ml-2">待报销：¥{(exp.pending_reimbursement_amount || 0).toFixed(2)}</span>
                  </div>
                  <button
                    onClick={() => handleReimburseToWallet(exp.id)}
                    className="px-2.5 py-1 rounded-xl text-xs bg-emerald-600 text-white"
                  >
                    报销入账
                  </button>
                </div>
              ))}
            </div>
          )
        )}
      </div>

      

      <div className="flex items-center justify-between bg-white dark:bg-gray-800 p-4 rounded-xl shadow-sm mb-6 border border-gray-100 dark:border-gray-700">
        <div className="flex items-center space-x-2">
           <Calendar className="w-5 h-5 text-indigo-500" />
           <span className="text-sm font-medium text-gray-700 dark:text-gray-300">按月份查看</span>
        </div>
        <div className="flex items-center space-x-2">
          <input 
            type="month" 
            value={selectedMonth}
            onChange={(e) => setSelectedMonth(e.target.value)}
            className="bg-gray-50 dark:bg-gray-700 border border-gray-200 dark:border-gray-600 rounded-lg px-3 py-1.5 text-sm focus:ring-2 focus:ring-primary-500 outline-none text-gray-700 dark:text-gray-200"
          />
          {/* Clear filter button if needed, but current month default is good */}
        </div>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
        {budgets.filter(b => {
          if (b.status === 'archived') return false
          
          // Filter logic
          if (!selectedMonth) return true
          
          const dateToUse = b.start_date || b.created_at
          return dateToUse.startsWith(selectedMonth)
        }).map((budget, index) => {
          // Filter items for this budget
          const currentBudgetItems = budgetItems.filter(item => item.budget_id === budget.id)
          // Calculate total from items
          const calculatedTotalAmount = currentBudgetItems.reduce((sum, item) => sum + item.budget_amount, 0)

          const spent = calculateBudgetSpent(budget, budgetItems, expenses)
          const percent = calculatedTotalAmount > 0 ? (spent / calculatedTotalAmount) * 100 : 0
          
          // Prepare data for Pie Chart
          const pieData = currentBudgetItems.map(item => ({
            name: item.name,
            value: item.budget_amount
          })).filter(d => d.value > 0)

          return (
            <motion.div 
              key={budget.id} 
              initial={{ opacity: 0, y: 20 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: 0.1 * index + 0.5, type: "spring", stiffness: 300, damping: 30 }}
              whileHover={{ y: -5, transition: { duration: 0.2 } }}
              onClick={() => navigate(`/budgets/${budget.id}`)}
              className="bg-white dark:bg-gray-800 rounded-[1.5rem] shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/50 dark:border-gray-700 overflow-hidden hover:shadow-2xl hover:shadow-gray-200/50 dark:hover:shadow-none transition-all group cursor-pointer"
            >
              <div className="p-6">
                <div className="flex items-center justify-between mb-6">
                  <div className="flex items-center space-x-4">
                    <div 
                      className="flex-shrink-0 w-12 h-12 bg-green-50 dark:bg-green-900/20 rounded-2xl flex items-center justify-center text-green-600 dark:text-green-400 group-hover:scale-110 transition-transform duration-300"
                    >
                      <TrendingUp className="h-6 w-6" />
                    </div>
                    <div>
                      <h3 className="text-lg font-bold text-gray-900 dark:text-white">{budget.name}</h3>
                      <div className="flex items-center mt-1">
                        <span className="text-xs font-medium px-2 py-0.5 rounded-full bg-gray-100 dark:bg-gray-700 text-gray-500 dark:text-gray-400">
                          {budget.period === 'monthly' 
                            ? '月度' 
                            : budget.period === 'yearly' 
                              ? '年度' 
                              : '自定义'}
                        </span>
                        {budget.period === 'custom' && budget.start_date && budget.end_date && (
                          <span className="text-xs text-gray-400 dark:text-gray-500 ml-2">
                            {new Date(budget.start_date).toLocaleDateString()} - {new Date(budget.end_date).toLocaleDateString()}
                          </span>
                        )}
                      </div>
                    </div>
                  </div>
                  <div className="flex items-center space-x-2">
                    <button
                      onClick={(e) => { e.stopPropagation(); handleSaveAsTemplate(budget); }}
                      className="p-2 text-gray-300 dark:text-gray-600 hover:text-green-500 dark:hover:text-green-400 hover:bg-green-50 dark:hover:bg-green-900/20 rounded-xl transition-colors"
                      title="保存为模板"
                    >
                      <Save className="h-5 w-5" />
                    </button>
                    <button 
                      onClick={(e) => {
                        e.stopPropagation()
                        handleExportBudget(budget)
                      }}
                      className="p-2 text-gray-300 dark:text-gray-600 hover:text-indigo-500 dark:hover:text-indigo-400 hover:bg-indigo-50 dark:hover:bg-indigo-900/20 rounded-xl transition-colors"
                      title="导出为 JSON"
                    >
                      <Download className="h-5 w-5" />
                    </button>
                    <button
                      onClick={(e) => { e.stopPropagation(); handleEdit(budget); }}
                      className="p-2 text-gray-300 dark:text-gray-600 hover:text-blue-500 dark:hover:text-blue-400 hover:bg-blue-50 dark:hover:bg-blue-900/20 rounded-xl transition-colors"
                    >
                      <Edit className="h-5 w-5" />
                    </button>
                    <button
                      onClick={(e) => { e.stopPropagation(); handleDelete(budget.id); }}
                      className="p-2 text-gray-300 dark:text-gray-600 hover:text-red-500 dark:hover:text-red-400 hover:bg-red-50 dark:hover:bg-red-900/20 rounded-xl transition-colors"
                    >
                      <Trash2 className="h-5 w-5" />
                    </button>
                  </div>
                </div>
                
                <div className="space-y-6">
                  {/* Progress Bar */}
                  <div className="space-y-1">
                    <div className="flex justify-between text-xs text-gray-500 dark:text-gray-400">
                      <span>进度</span>
                      <span className={percent > 100 ? 'text-red-500 dark:text-red-400 font-bold' : ''}>{percent.toFixed(0)}%</span>
                    </div>
                    <div className="w-full bg-gray-100 dark:bg-gray-700 rounded-full h-2 overflow-hidden">
                      <div 
                        className={`h-full rounded-full transition-all duration-500 ${
                          percent > 100 ? 'bg-red-500' : percent > 80 ? 'bg-yellow-500' : 'bg-green-500'
                        }`} 
                        style={{ width: `${Math.min(percent, 100)}%` }}
                      ></div>
                    </div>
                  </div>

                  {/* Budget Items & Chart */}
                  {currentBudgetItems.length > 0 && (
                    <div className="grid grid-cols-2 gap-4 items-center">
                      <div className="h-32 relative pointer-events-none">
                         <ResponsiveContainer width="100%" height="100%">
                            <PieChart>
                              <Pie
                                data={pieData}
                                cx="50%"
                                cy="50%"
                                innerRadius={25}
                                outerRadius={40}
                                paddingAngle={5}
                                dataKey="value"
                                stroke="none"
                              >
                                {pieData.map((entry, index) => (
                                  <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} />
                                ))}
                              </Pie>
                              <Tooltip 
                                formatter={(value: number) => `¥${value}`}
                                contentStyle={{ 
                                  borderRadius: '8px', 
                                  border: 'none', 
                                  boxShadow: '0 4px 6px -1px rgb(0 0 0 / 0.1)',
                                  backgroundColor: isDarkMode ? '#1F2937' : '#fff',
                                  color: isDarkMode ? '#fff' : '#000'
                                }}
                              />
                            </PieChart>
                         </ResponsiveContainer>
                         {/* Center Text */}
                         <div className="absolute inset-0 flex items-center justify-center pointer-events-none">
                           <span className="text-[10px] text-gray-400 dark:text-gray-500">分布</span>
                         </div>
                      </div>
                      <div className="space-y-2 max-h-32 overflow-y-auto custom-scrollbar pr-1">
                         {currentBudgetItems.map((item, idx) => (
                           <div key={item.id} className="flex justify-between items-center text-xs">
                             <div className="flex items-center">
                               <div 
                                 className="w-2 h-2 rounded-full mr-2" 
                                 style={{ backgroundColor: COLORS[idx % COLORS.length] }}
                               ></div>
                               <span className="text-gray-600 dark:text-gray-300 truncate max-w-[80px]">{item.name}</span>
                             </div>
                             <span className="font-medium text-gray-900 dark:text-white">¥{item.budget_amount}</span>
                           </div>
                         ))}
                      </div>
                    </div>
                  )}

                  <div className="flex justify-between items-end pt-2 border-t border-gray-50 dark:border-gray-700">
                    <div>
                      <p className="text-xs text-gray-400 dark:text-gray-500 uppercase tracking-wider font-medium">总预算</p>
                      <p className="text-2xl font-bold text-gray-900 dark:text-white mt-1">¥{calculatedTotalAmount.toFixed(0)}</p>
                    </div>
                    <div
                      className="px-4 py-2 bg-gray-900 dark:bg-gray-700 text-white text-sm font-medium rounded-xl hover:bg-gray-800 dark:hover:bg-gray-600 transition-colors flex items-center"
                    >
                      详情 <Calendar className="w-3 h-3 ml-2" />
                    </div>
                  </div>
                </div>
              </div>
              
              {/* Decorative gradient bar at bottom */}
              <div className="h-1.5 w-full bg-gradient-to-r from-green-400 to-blue-500 opacity-0 group-hover:opacity-100 transition-opacity"></div>
            </motion.div>
          )
        })}
      </div>

      {/* 已归档预算 */}
      {budgets.some(b => b.status === 'archived') && (
        <div className="mt-6 bg-white dark:bg-gray-800 rounded-[1.5rem] shadow-xl border border-white/50 dark:border-gray-700 p-6">
          <h3 className="text-lg font-bold text-gray-900 dark:text-white mb-4">已归档预算</h3>
          <div className="space-y-3">
            {budgets.filter(b => b.status === 'archived').map(b => (
              <div key={b.id} className="flex items-center justify-between">
                <div className="text-sm text-gray-700 dark:text-gray-300">
                  <span className="font-medium">{b.name}</span>
                  {b.archived_at && <span className="ml-2 text-xs text-gray-500">归档于 {new Date(b.archived_at).toLocaleDateString()}</span>}
                </div>
                <button
                  onClick={() => {
                    if (!window.confirm('确认撤回该预算的结算归档吗？')) return
                    updateBudget(b.id, { status: 'active' })
                  }}
                  className="px-3 py-1.5 rounded-xl text-sm bg-indigo-600 text-white"
                >
                  撤回归档
                </button>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* 空状态 */}
      {budgets.length === 0 && (
        <motion.div 
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          className="text-center py-20 bg-white/50 dark:bg-gray-800/50 backdrop-blur-sm rounded-[2rem] border border-dashed border-gray-300 dark:border-gray-700"
        >
          <div className="w-20 h-20 bg-gray-50 dark:bg-gray-700 rounded-full flex items-center justify-center mx-auto mb-6">
            <TrendingUp className="h-10 w-10 text-gray-400 dark:text-gray-500" />
          </div>

          {/* 计入预算的收入卡片 */}
          <motion.div 
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.5 }}
            whileHover={{ scale: 1.02 }}
            whileTap={{ scale: 0.98 }}
            onClick={() => navigate('/transactions', { state: { filterBudgetIncome: true } })}
            className="bg-white/60 dark:bg-gray-800/60 backdrop-blur-md p-6 rounded-2xl border border-white/60 dark:border-gray-700 shadow-lg shadow-gray-100/50 dark:shadow-none cursor-pointer hover:shadow-xl hover:bg-white/80 dark:hover:bg-gray-800/80 transition-all"
          >
            <div className="flex items-center justify-between">
              <div className="flex items-center space-x-4">
                <div className="p-3 bg-green-50 dark:bg-green-900/20 rounded-xl text-green-600 dark:text-green-400">
                  <ArrowUpCircle className="w-6 h-6" />
                </div>
                <div>
                  <p className="text-sm text-gray-500 dark:text-gray-400">计入预算的收入（本月）</p>
                  <p className="text-2xl font-bold text-gray-900 dark:text-white">
                    ¥{expenses.filter(e => e.type === 'income' && (e.budget_id || e.budget_item_id) && isSameMonth(parseISO(e.expense_date), new Date())).reduce((sum, e) => sum + e.amount, 0).toFixed(2)}
                  </p>
                </div>
              </div>
              <div className="bg-green-50 dark:bg-green-900/20 text-green-700 dark:text-green-300 px-3 py-1 rounded-full text-xs font-bold">
                点击查看流水（已筛选）
              </div>
            </div>
          </motion.div>
          <h3 className="text-xl font-medium text-gray-900 dark:text-white">还没有预算计划</h3>
          <p className="mt-2 text-gray-500 dark:text-gray-400">开始创建您的第一个预算计划，更好地管理财务</p>
          <div className="mt-8">
            <button
              onClick={() => setShowModal(true)}
              className="inline-flex items-center px-6 py-3 border border-transparent shadow-lg shadow-green-100 dark:shadow-none text-base font-medium rounded-2xl text-white bg-green-600 hover:bg-green-700 transition-all"
            >
              <Plus className="h-5 w-5 mr-2" />
              创建预算
            </button>
          </div>
        </motion.div>
      )}

      {/* Template Selection Modal */}
      {createPortal(
        <AnimatePresence>
          {showTemplateModal && (
            <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/20 backdrop-blur-sm">
              <motion.div
                initial={{ opacity: 0, scale: 0.95 }}
                animate={{ opacity: 1, scale: 1 }}
                exit={{ opacity: 0, scale: 0.95 }}
                className="bg-white dark:bg-gray-800 rounded-2xl shadow-xl w-full max-w-md overflow-hidden"
              >
                <div className="p-6 border-b border-gray-100 dark:border-gray-700 flex justify-between items-center">
                  <h3 className="text-lg font-bold text-gray-900 dark:text-white">选择预算模板</h3>
                  <div className="flex items-center space-x-2">
                    <label className="cursor-pointer p-2 text-gray-400 dark:text-gray-500 hover:text-green-600 dark:hover:text-green-400 hover:bg-green-50 dark:hover:bg-green-900/20 rounded-lg transition-colors" title="导入模板">
                      <Upload className="w-5 h-5" />
                      <input type="file" accept=".json" onChange={handleImportTemplate} className="hidden" />
                    </label>
                    <button 
                      onClick={() => setShowTemplateModal(false)}
                      className="p-2 text-gray-400 dark:text-gray-500 hover:text-gray-500 dark:hover:text-gray-300 hover:bg-gray-50 dark:hover:bg-gray-700 rounded-lg transition-colors"
                    >
                      <X className="w-5 h-5" />
                    </button>
                  </div>
                </div>
                <div className="p-6">
                  {templates.length === 0 ? (
                    <div className="text-center py-8 text-gray-500 dark:text-gray-400">
                      <FileDown className="w-12 h-12 mx-auto mb-3 text-gray-300 dark:text-gray-600" />
                      <p>暂无保存的模板</p>
                      <p className="text-xs mt-1">请先将现有预算保存为模板</p>
                    </div>
                  ) : (
                    <div className="space-y-3 max-h-[60vh] overflow-y-auto">
                      {templates.map(template => (
                        <div
                          key={template.id}
                          className="w-full flex items-center justify-between p-4 rounded-xl border border-gray-200 dark:border-gray-700 bg-white dark:bg-gray-800 transition-all group hover:border-green-500 dark:hover:border-green-500 hover:bg-green-50 dark:hover:bg-green-900/20"
                        >
                          <div className="flex-1 cursor-pointer" onClick={() => handleUseTemplate(template)}>
                            <div className="font-bold text-gray-900 dark:text-white group-hover:text-green-700 dark:group-hover:text-green-400">{template.name}</div>
                            <div className="text-sm text-gray-500 dark:text-gray-400 mt-1">
                              包含 {template.items.length} 个项目 · 总额 ¥{template.totalAmount.toFixed(0)}
                            </div>
                          </div>
                          <div className="flex items-center space-x-2">
                            <button
                              onClick={() => handleUseTemplate(template)}
                              className="p-2 text-gray-400 dark:text-gray-500 hover:text-green-600 dark:hover:text-green-400 hover:bg-green-100 dark:hover:bg-green-900/40 rounded-lg transition-colors"
                              title="使用此模板"
                            >
                              <Plus className="w-4 h-4" />
                            </button>
                            <button
                              onClick={() => handleExportTemplate(template)}
                              className="p-2 text-gray-400 dark:text-gray-500 hover:text-indigo-600 dark:hover:text-indigo-400 hover:bg-indigo-100 dark:hover:bg-indigo-900/40 rounded-lg transition-colors"
                              title="导出模板"
                            >
                              <Download className="w-4 h-4" />
                            </button>
                            <button
                              onClick={() => handleEditTemplateClick(template)}
                              className="p-2 text-gray-400 dark:text-gray-500 hover:text-blue-600 dark:hover:text-blue-400 hover:bg-blue-100 dark:hover:bg-blue-900/40 rounded-lg transition-colors"
                              title="编辑模板"
                            >
                              <Edit className="w-4 h-4" />
                            </button>
                            <button
                              onClick={() => handleDeleteTemplate(template.id)}
                              className="p-2 text-gray-400 dark:text-gray-500 hover:text-red-600 dark:hover:text-red-400 hover:bg-red-100 dark:hover:bg-red-900/40 rounded-lg transition-colors"
                              title="删除模板"
                            >
                              <Trash2 className="w-4 h-4" />
                            </button>
                          </div>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              </motion.div>
            </div>
          )}
        </AnimatePresence>,
        document.body
      )}

      {/* Edit Template Modal */}
      {createPortal(
        <AnimatePresence>
          {showEditTemplateModal && editingTemplate && (
            <div className="fixed inset-0 z-[60] flex items-center justify-center p-4 bg-black/20 backdrop-blur-sm">
              <motion.div
                initial={{ opacity: 0, scale: 0.95 }}
                animate={{ opacity: 1, scale: 1 }}
                exit={{ opacity: 0, scale: 0.95 }}
                className="bg-white rounded-2xl shadow-xl w-full max-w-lg overflow-hidden flex flex-col max-h-[85vh]"
              >
                <div className="p-6 border-b border-gray-100 flex justify-between items-center bg-white z-10">
                  <h3 className="text-lg font-bold text-gray-900">编辑模板</h3>
                  <button 
                    onClick={() => setShowEditTemplateModal(false)}
                    className="text-gray-400 hover:text-gray-500"
                  >
                    <X className="w-5 h-5" />
                  </button>
                </div>
                
                <div className="p-6 overflow-y-auto custom-scrollbar flex-1">
                  <form id="edit-template-form" onSubmit={handleSaveTemplateEdit} className="space-y-6">
                    <div>
                      <label className="block text-sm font-medium text-gray-700 mb-1">模板名称</label>
                      <input
                        type="text"
                        required
                        value={templateForm.name}
                        onChange={(e) => setTemplateForm({ ...templateForm, name: e.target.value })}
                        className="block w-full border border-gray-200 rounded-xl shadow-sm py-2 px-4 focus:ring-2 focus:ring-green-500 focus:border-transparent"
                      />
                    </div>

                    <div>
                      <div className="flex justify-between items-center mb-2">
                        <label className="block text-sm font-medium text-gray-700">包含项目 ({templateForm.items.length})</label>
                        <span className="text-sm font-bold text-green-600">总计: ¥{templateForm.items.reduce((sum, item) => sum + Number(item.budget_amount), 0).toFixed(0)}</span>
                      </div>
                      <div className="space-y-3">
                        {templateForm.items.map((item, index) => (
                          <div key={index} className="flex items-center space-x-3 p-3 bg-gray-50 rounded-xl border border-gray-100">
                            <div className="w-8 h-8 rounded-full bg-white flex items-center justify-center text-lg shadow-sm">
                              {item.icon}
                            </div>
                            <div className="flex-1 space-y-2">
                              <input
                                type="text"
                                value={item.name}
                                onChange={(e) => handleTemplateItemChange(index, 'name', e.target.value)}
                                className="block w-full border-none bg-transparent p-0 text-sm font-bold focus:ring-0 placeholder-gray-400"
                                placeholder="项目名称"
                              />
                              <div className="flex items-center text-xs text-gray-500">
                                <span className="mr-2">预算:</span>
                                <input
                                  type="number"
                                  value={item.budget_amount}
                                  onChange={(e) => handleTemplateItemChange(index, 'budget_amount', Number(e.target.value))}
                                  className="w-20 border-gray-200 rounded-md text-xs py-0.5 px-1 focus:ring-green-500 focus:border-green-500"
                                />
                              </div>
                            </div>
                            <button
                              type="button"
                              onClick={() => handleDeleteTemplateItem(index)}
                              className="p-2 text-gray-400 hover:text-red-500 hover:bg-red-50 rounded-lg transition-colors"
                            >
                              <Trash2 className="w-4 h-4" />
                            </button>
                          </div>
                        ))}
                        {templateForm.items.length === 0 && (
                          <div className="text-center py-4 text-gray-400 text-sm">
                            此模板没有项目
                          </div>
                        )}
                        
                        <button
                          type="button"
                          onClick={handleAddTemplateItem}
                          className="w-full py-3 border-2 border-dashed border-gray-200 rounded-xl text-gray-400 hover:text-green-500 hover:border-green-200 hover:bg-green-50 transition-all flex items-center justify-center font-medium text-sm"
                        >
                          <Plus className="w-4 h-4 mr-2" />
                          添加新项目
                        </button>
                      </div>
                    </div>
                  </form>
                </div>

                <div className="p-6 border-t border-gray-100 bg-gray-50 z-10">
                  <div className="flex space-x-3">
                    <button
                      type="button"
                      onClick={() => setShowEditTemplateModal(false)}
                      className="flex-1 px-4 py-2 border border-gray-200 rounded-xl text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 hover:border-gray-300 transition-all"
                    >
                      取消
                    </button>
                    <button
                      type="submit"
                      form="edit-template-form"
                      className="flex-1 px-4 py-2 border border-transparent rounded-xl shadow-lg shadow-green-200 text-sm font-medium text-white bg-green-600 hover:bg-green-700 transition-all"
                    >
                      保存修改
                    </button>
                  </div>
                </div>
              </motion.div>
            </div>
          )}
        </AnimatePresence>,
        document.body
      )}

      {/* 模态框 */}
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
                initial={{ opacity: 0, scale: 0.9 }}
                animate={{ opacity: 1, scale: 1 }}
                exit={{ opacity: 0, scale: 0.9 }}
                className="bg-white rounded-[1.5rem] sm:rounded-3xl shadow-2xl max-w-md w-full p-6 sm:p-8 relative overflow-hidden z-10 mx-4 max-h-[90vh] overflow-y-auto custom-scrollbar"
              >
                <div className="absolute top-0 left-0 w-full h-2 bg-gradient-to-r from-green-400 to-blue-500"></div>
                
                <h3 className="text-xl sm:text-2xl font-bold text-gray-900 mb-4 sm:mb-6">{editingBudget ? '编辑预算计划' : '创建预算计划'}</h3>
                <form onSubmit={handleSubmit} className="space-y-4 sm:space-y-6">
                  <div>
                    <label htmlFor="name" className="block text-sm font-medium text-gray-700 mb-1">
                      预算名称
                    </label>
                    <input
                      type="text"
                      id="name"
                      required
                      value={formData.name}
                      onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                      className="block w-full border border-gray-200 rounded-xl shadow-sm py-2.5 sm:py-3 px-4 focus:outline-none focus:ring-2 focus:ring-green-500 focus:border-transparent transition-all bg-gray-50 focus:bg-white"
                      placeholder="例如：月度生活费"
                    />
                  </div>
                  <div>
                    <label htmlFor="period" className="block text-sm font-medium text-gray-700 mb-1">
                      预算周期
                    </label>
                    <select
                      id="period"
                      value={formData.period}
                      onChange={(e) => setFormData({ ...formData, period: e.target.value })}
                      className="block w-full border border-gray-200 rounded-xl shadow-sm py-2.5 sm:py-3 px-4 focus:outline-none focus:ring-2 focus:ring-green-500 focus:border-transparent transition-all bg-gray-50 focus:bg-white"
                    >
                      <option value="monthly">月度预算</option>
                      <option value="yearly">年度预算</option>
                      <option value="custom">自定义时间段</option>
                    </select>
                  </div>
                  
                  {formData.period === 'custom' && (
                    <div className="grid grid-cols-2 gap-4">
                      <div>
                        <label htmlFor="start_date" className="block text-sm font-medium text-gray-700 mb-1">
                          开始日期
                        </label>
                        <input
                          type="date"
                          id="start_date"
                          required={formData.period === 'custom'}
                          value={formData.start_date}
                          onChange={(e) => setFormData({ ...formData, start_date: e.target.value })}
                          className="block w-full border border-gray-200 rounded-xl shadow-sm py-2.5 sm:py-3 px-4 focus:outline-none focus:ring-2 focus:ring-green-500 focus:border-transparent transition-all bg-gray-50 focus:bg-white"
                        />
                      </div>
                      <div>
                        <label htmlFor="end_date" className="block text-sm font-medium text-gray-700 mb-1">
                          结束日期
                        </label>
                        <input
                          type="date"
                          id="end_date"
                          required={formData.period === 'custom'}
                          value={formData.end_date}
                          onChange={(e) => setFormData({ ...formData, end_date: e.target.value })}
                          className="block w-full border border-gray-200 rounded-xl shadow-sm py-2.5 sm:py-3 px-4 focus:outline-none focus:ring-2 focus:ring-green-500 focus:border-transparent transition-all bg-gray-50 focus:bg-white"
                        />
                      </div>
                    </div>
                  )}
                  <div className="flex space-x-4 pt-2 sm:pt-4">
                    <button
                      type="button"
                      onClick={resetForm}
                      className="flex-1 px-4 py-2.5 sm:py-3 border border-gray-200 rounded-xl text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 hover:border-gray-300 transition-all"
                    >
                      取消
                    </button>
                    <button
                      type="submit"
                      className="flex-1 px-4 py-2.5 sm:py-3 border border-transparent rounded-xl shadow-lg shadow-green-200 text-sm font-medium text-white bg-green-600 hover:bg-green-700 transition-all"
                    >
                      {editingBudget ? '保存修改' : '创建'}
                    </button>
                  </div>
                </form>
              </motion.div>
            </div>
          )}
        </AnimatePresence>,
        document.body
      )}
      {/* Activity Ranking Modal */}
      {createPortal(
        <AnimatePresence>
          {showActivityRanking && (
            <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/20 backdrop-blur-sm">
              <motion.div
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                onClick={() => setShowActivityRanking(false)}
                className="absolute inset-0"
              />
              <motion.div
                initial={{ opacity: 0, scale: 0.95, y: 20 }}
                animate={{ opacity: 1, scale: 1, y: 0 }}
                exit={{ opacity: 0, scale: 0.95, y: 20 }}
                className="bg-white rounded-3xl shadow-2xl w-full max-w-md overflow-hidden relative z-10"
              >
                <div className="p-6 border-b border-gray-100 flex justify-between items-center bg-gray-50/50">
                  <div className="flex items-center space-x-3">
                    <div className="p-2 bg-amber-100 text-amber-600 rounded-xl">
                      <Trophy className="w-6 h-6" />
                    </div>
                    <div>
                      <h3 className="text-lg font-bold text-gray-900">预算活跃度排行</h3>
                      <p className="text-xs text-gray-500">基于预算消耗比例排序</p>
                    </div>
                  </div>
                  <button
                    onClick={() => setShowActivityRanking(false)}
                    className="p-2 hover:bg-gray-100 rounded-full transition-colors"
                  >
                    <X className="w-5 h-5 text-gray-400" />
                  </button>
                </div>

                <div className="p-4 max-h-[60vh] overflow-y-auto space-y-3">
                  {budgets
                    .map(budget => {
                       const spent = calculateBudgetSpent(budget, budgetItems, expenses)
                       const total = budgetItems.filter(i => i.budget_id === budget.id).reduce((sum, i) => sum + i.budget_amount, 0)
                       const percent = total > 0 ? (spent / total) * 100 : 0
                       return { ...budget, spent, total, percent }
                    })
                    .sort((a, b) => b.percent - a.percent)
                    .map((budget, index) => (
                      <div 
                        key={budget.id}
                        onClick={() => { setShowActivityRanking(false); navigate(`/budgets/${budget.id}`); }}
                        className="flex items-center p-4 bg-white border border-gray-100 rounded-2xl hover:border-green-200 hover:shadow-md transition-all cursor-pointer group"
                      >
                        <div className={`flex-shrink-0 w-8 h-8 flex items-center justify-center rounded-full font-bold mr-4 ${
                          index === 0 ? 'bg-yellow-100 text-yellow-600' :
                          index === 1 ? 'bg-gray-100 text-gray-600' :
                          index === 2 ? 'bg-orange-100 text-orange-600' :
                          'bg-blue-50 text-blue-600'
                        }`}>
                          {index + 1}
                        </div>
                        
                        <div className="flex-1 min-w-0">
                          <div className="flex justify-between items-center mb-1">
                            <h4 className="font-bold text-gray-900 truncate">{budget.name}</h4>
                            <span className={`text-sm font-bold ${budget.percent > 100 ? 'text-red-500' : 'text-green-600'}`}>
                              {budget.percent.toFixed(1)}%
                            </span>
                          </div>
                          
                          <div className="relative h-2 bg-gray-100 rounded-full overflow-hidden">
                            <div 
                              className={`absolute top-0 left-0 h-full rounded-full ${
                                budget.percent > 100 ? 'bg-red-500' : 
                                index === 0 ? 'bg-yellow-500' : 
                                'bg-green-500'
                              }`}
                              style={{ width: `${Math.min(budget.percent, 100)}%` }}
                            />
                          </div>
                          <div className="flex justify-between text-xs text-gray-400 mt-1">
                            <span>已用: ¥{budget.spent.toFixed(0)}</span>
                            <span>总额: ¥{budget.total.toFixed(0)}</span>
                          </div>
                        </div>
                        
                        <ArrowLeft className="w-4 h-4 text-gray-300 ml-3 transform rotate-180 opacity-0 group-hover:opacity-100 transition-opacity" />
                      </div>
                    ))}

                    {budgets.length === 0 && (
                      <div className="text-center py-8 text-gray-400">
                        暂无活跃预算
                      </div>
                    )}
                </div>
              </motion.div>
            </div>
          )}
        </AnimatePresence>,
        document.body
      )}
    </PageTransition>
  )
}
