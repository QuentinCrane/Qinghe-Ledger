import { useState, useEffect } from 'react'
import { createPortal } from 'react-dom'
 
import { supabase, isSupabaseConfigured } from '../lib/supabase'
import { useWalletStore, Wallet } from '../stores/wallets'
import { useExpenseStore } from '../stores/expenses'
import { Info } from 'lucide-react'
import { Plus, Edit, Trash2, DollarSign, PiggyBank, CreditCard, Wallet as WalletIcon, X, Check, CheckCircle2 } from 'lucide-react'
import PageTransition from '../components/PageTransition'
import { motion, AnimatePresence } from 'framer-motion'
import { PieChart, Pie, Cell, ResponsiveContainer, Tooltip, Legend } from 'recharts'

const walletIcons = {
  daily: DollarSign,
  savings: PiggyBank,
  credit: CreditCard,
  other: WalletIcon
}

const walletTypeNames = {
  daily: '日常消费',
  savings: '储蓄账户',
  credit: '信用账户',
  other: '其他'
}

const walletTypeDescriptions = {
  daily: '用于日常开销的资金，如餐饮、交通、购物等。流动性高。',
  savings: '长期存储或短期目标的资金，不轻易动用。',
  credit: '信用卡或花呗等信用账户，先消费后还款。',
  other: '其他类型的资产，如投资账户、礼品卡等。'
}

const COLORS = ['#10B981', '#3B82F6', '#F59E0B', '#EC4899', '#8B5CF6', '#6366F1']

export default function Wallets() {
  const { wallets, setWallets, addWallet, updateWallet, deleteWallet } = useWalletStore()
  const { expenses } = useExpenseStore()
  const [showModal, setShowModal] = useState(false)
  const [editingWallet, setEditingWallet] = useState<Wallet | null>(null)
  const [formData, setFormData] = useState<{
    name: string
    type: Wallet['type']
    balance: number
    color: string
  }>({
    name: '',
    type: 'daily',
    balance: 0,
    color: '#10B981'
  })

  useEffect(() => {
    loadWallets()
  }, [])

  const loadWallets = async () => {
    if (!isSupabaseConfigured) {
      return
    }
    try {
      const { data: { user } } = await supabase.auth.getUser()
      if (!user) return

      const { data, error } = await supabase
        .from('wallets')
        .select('*')
        .eq('user_id', user.id)
        .order('created_at', { ascending: false })

      if (error) throw error
      if (data) {
        setWallets(data)
      }
    } catch (error) {
      console.error('加载钱包失败:', error)
    }
  }

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    
    if (!isSupabaseConfigured) {
      if (editingWallet) {
        updateWallet(editingWallet.id, { ...formData })
      } else {
        const localWallet: Wallet = {
          id: `local-${Date.now()}`,
          user_id: 'admin-local',
          name: formData.name,
          type: formData.type,
          balance: formData.balance,
          color: formData.color,
          created_at: new Date().toISOString()
        }
        addWallet(localWallet)
      }
      resetForm()
      return
    }

    try {
      const { data: { user } } = await supabase.auth.getUser()
      if (!user) return

      if (editingWallet) {
        const { data, error } = await supabase
          .from('wallets')
          .update(formData)
          .eq('id', editingWallet.id)
          .select()
          .single()

        if (error) throw error
        if (data) {
          updateWallet(editingWallet.id, data)
        }
      } else {
        const { data, error } = await supabase
          .from('wallets')
          .insert({
            ...formData,
            user_id: user.id
          })
          .select()
          .single()

        if (error) throw error
        if (data) {
          addWallet(data)
        }
      }

      resetForm()
    } catch (error) {
      console.error('保存钱包失败:', error)
    }
  }

  const handleEdit = (wallet: Wallet) => {
    setEditingWallet(wallet)
    setFormData({
      name: wallet.name,
      type: wallet.type,
      balance: wallet.balance,
      color: wallet.color || '#10B981'
    })
    setShowModal(true)
  }

  const handleDelete = async (id: string) => {
    if (!confirm('确定要删除这个钱包吗？')) return
    if (!isSupabaseConfigured) {
      deleteWallet(id)
      return
    }
    try {
      const { error } = await supabase
        .from('wallets')
        .delete()
        .eq('id', id)

      if (error) throw error
      deleteWallet(id)
    } catch (error) {
      console.error('删除钱包失败:', error)
    }
  }

  const resetForm = () => {
    setFormData({ name: '', type: 'daily', balance: 0, color: '#10B981' })
    setEditingWallet(null)
    setShowModal(false)
  }

  const total = wallets.reduce((sum, w) => sum + (w.balance > 0 ? w.balance : 0), 0)
  
  // Prepare data for chart
  const chartData = wallets
    .filter(w => w.balance > 0)
    .map(w => ({
      name: w.name,
      value: w.balance,
      type: w.type,
      color: w.color
    }))

  // Calculate stats
  const savingsTotal = wallets.filter(w => w.type === 'savings').reduce((acc, w) => acc + w.balance, 0)
  const savingsPercentage = total > 0 ? (savingsTotal / total) * 100 : 0

  // 本月资产净变化率（基于账单流水）
  const monthKey = new Date().toISOString().slice(0, 7)
  const monthlyNetChange = expenses
    .filter(e => e.expense_date.startsWith(monthKey))
    .reduce((sum, e) => sum + (e.type === 'income' ? e.amount : -e.amount), 0)
  const growthRate = total > 0 ? (monthlyNetChange / total) * 100 : 0

  return (
    <PageTransition className="space-y-6 sm:space-y-8 pb-20 sm:pb-24">
      <div className="flex justify-between items-center px-2">
        <div>
          <h1 className="text-2xl sm:text-3xl font-bold text-gray-900 dark:text-white tracking-tight">钱包管理</h1>
          <p className="text-gray-500 dark:text-gray-400 text-xs sm:text-sm mt-1">管理您的所有资产账户</p>
        </div>
        <motion.button
          whileHover={{ scale: 1.05 }}
          whileTap={{ scale: 0.95 }}
          onClick={() => {
            resetForm()
            setShowModal(true)
          }}
          className="inline-flex items-center px-4 py-2 sm:px-5 sm:py-2.5 border border-transparent shadow-lg shadow-primary-200/50 dark:shadow-none text-xs sm:text-sm font-medium rounded-xl sm:rounded-2xl text-white bg-primary-600 hover:bg-primary-700 transition-all"
        >
          <Plus className="h-4 w-4 sm:h-5 sm:w-5 mr-1.5 sm:mr-2" />
          添加钱包
        </motion.button>
      </div>

      {/* Chart & Summary Card - Shared Element */}
      <motion.div 
        layoutId="wallets-overview-card"
        className="bg-white dark:bg-gray-800 rounded-[1.5rem] sm:rounded-[2.5rem] p-5 sm:p-8 shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/50 dark:border-gray-700 relative overflow-hidden backdrop-blur-xl"
      >
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6 sm:gap-8 items-center">
           {/* Chart Section */}
           <div className="h-56 sm:h-64 w-full relative z-10">
              {chartData.length > 0 ? (
                <ResponsiveContainer width="100%" height="100%">
                  <PieChart>
                    <Pie
                      data={chartData}
                      cx="50%"
                      cy="50%"
                      innerRadius={60}
                      outerRadius={80}
                      paddingAngle={5}
                      dataKey="value"
                    >
                      {chartData.map((entry, index) => (
                        <Cell key={`cell-${index}`} fill={entry.color || COLORS[index % COLORS.length]} strokeWidth={0} />
                      ))}
                    </Pie>
                    <Tooltip 
                      contentStyle={{ borderRadius: '16px', border: 'none', boxShadow: '0 10px 15px -3px rgba(0, 0, 0, 0.1)' }}
                      formatter={(value: number) => `¥${value.toFixed(2)}`}
                    />
                    <Legend verticalAlign="middle" align="right" layout="vertical" iconType="circle" />
                  </PieChart>
                </ResponsiveContainer>
              ) : (
                <div className="flex items-center justify-center h-full text-gray-400 dark:text-gray-500">
                  暂无数据
                </div>
              )}
              
              {/* Center Text - Removed to avoid overlap */}
           </div>

           {/* Summary Text */}
           <div className="space-y-3 sm:space-y-4">
             <div className="flex items-end justify-between">
               <h2 className="text-xl sm:text-2xl font-bold text-gray-800 dark:text-white">资产分布概览</h2>
               <div className="text-right">
                 <p className="text-xs text-gray-500 dark:text-gray-400 mb-1">总资产</p>
                 <p className="text-2xl font-bold text-gray-900 dark:text-white">¥{total.toFixed(2)}</p>
               </div>
             </div>
             <p className="text-sm sm:text-base text-gray-500 dark:text-gray-400 leading-relaxed">
               您当前共管理 <span className="font-bold text-gray-900 dark:text-white">{wallets.length}</span> 个钱包账户。
               其中储蓄账户占比 <span className="font-bold text-blue-600 dark:text-blue-400">{savingsPercentage.toFixed(1)}%</span>。
               {savingsPercentage < 20 ? '建议增加储蓄比例以应对不时之需。' : '您的储蓄习惯良好，请继续保持！'}
             </p>
             <div className="flex flex-wrap gap-2 mt-4">
                {wallets.slice(0, 3).map((w) => (
                  <div key={w.id} className="bg-gray-50 dark:bg-gray-700 px-3 py-1 rounded-full text-xs text-gray-500 dark:text-gray-300 border border-gray-100 dark:border-gray-600">
                    {w.name}
                  </div>
                ))}
                {wallets.length > 3 && <div className="bg-gray-50 dark:bg-gray-700 px-3 py-1 rounded-full text-xs text-gray-500 dark:text-gray-300 border border-gray-100 dark:border-gray-600">+{wallets.length - 3} 更多</div>}
             </div>
           </div>
        </div>
        
        {/* Decorative blob */}
        <div className="absolute -bottom-20 -right-20 w-64 h-64 bg-primary-400/10 rounded-full blur-3xl pointer-events-none"></div>
      </motion.div>

      {/* 账户类型总览 */}
      <motion.div 
        initial={{ opacity: 0, y: 20 }}
        animate={{ opacity: 1, y: 0 }}
        className="bg-white dark:bg-gray-800 rounded-[1.5rem] sm:rounded-[2.5rem] p-5 sm:p-6 shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/50 dark:border-gray-700"
      >
        <div className="flex items-center justify-between mb-4">
          <div className="flex items-center">
            <div className="p-2 bg-indigo-50 dark:bg-indigo-900/20 rounded-lg text-indigo-600 dark:text-indigo-400 mr-3">
              <WalletIcon className="w-5 h-5" />
            </div>
            <div>
              <h3 className="font-bold text-gray-900 dark:text-white text-sm">账户类型总览</h3>
              <p className="text-xs text-gray-500 dark:text-gray-400">一键查看储蓄与非储蓄总额</p>
            </div>
          </div>
          <div className="text-right">
            <p className="text-xs text-gray-500 dark:text-gray-400">资产增长率（本月）</p>
            <p className="font-bold text-lg text-indigo-600 dark:text-indigo-400">{growthRate.toFixed(1)}%</p>
          </div>
        </div>
        <div className="mt-3 text-xs text-gray-500 dark:text-gray-400 flex items-start space-x-2">
          <Info className="w-4 h-4 flex-shrink-0 mt-0.5" />
          <span>按当月净变动（收入-支出）相对当前总资产的比例，仅用于趋势参考。</span>
        </div>
        <div className="flex flex-wrap gap-2">
          <div className="px-3 py-1 rounded-full text-xs font-bold bg-blue-50 dark:bg-blue-900/20 text-blue-700 dark:text-blue-300">
            储蓄账户：¥{savingsTotal.toFixed(2)}
          </div>
          <div className="px-3 py-1 rounded-full text-xs font-bold bg-purple-50 dark:bg-purple-900/20 text-purple-700 dark:text-purple-300">
            非储蓄账户：¥{(total - savingsTotal).toFixed(2)}
          </div>
        </div>
      </motion.div>

      {/* Wallet List */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        <AnimatePresence mode="popLayout">
          {wallets.map((wallet) => {
             const Icon = walletIcons[wallet.type] || WalletIcon
             return (
               <motion.div
                 layoutId={`wallet-${wallet.id}`}
                 key={wallet.id}
                 onClick={() => handleEdit(wallet)}
                 whileHover={{ y: -5, scale: 1.02 }}
                 className="group relative bg-white dark:bg-gray-800 rounded-[1.5rem] sm:rounded-[2rem] p-5 sm:p-6 shadow-xl shadow-gray-100/50 dark:shadow-black/20 border border-gray-100 dark:border-gray-700 overflow-hidden cursor-pointer transition-colors"
               >
                 <div className="flex justify-between items-start mb-3 sm:mb-4 relative z-10">
                   <motion.div 
                     layoutId={`wallet-icon-${wallet.id}`}
                     className={`w-12 h-12 sm:w-14 sm:h-14 rounded-xl sm:rounded-2xl flex items-center justify-center ${
                      wallet.type === 'savings' ? 'bg-blue-50 dark:bg-blue-900/20 text-blue-600 dark:text-blue-400' :
                      wallet.type === 'credit' ? 'bg-red-50 dark:bg-red-900/20 text-red-600 dark:text-red-400' :
                      wallet.type === 'daily' ? 'bg-primary-50 dark:bg-primary-900/20 text-primary-600 dark:text-primary-400' : 'bg-purple-50 dark:bg-purple-900/20 text-purple-600 dark:text-purple-400'
                   } shadow-sm`}
                   >
                     <Icon className="w-6 h-6 sm:w-7 sm:h-7" />
                   </motion.div>
                   <div className="flex space-x-1 opacity-0 group-hover:opacity-100 transition-opacity bg-white/80 dark:bg-gray-700/80 backdrop-blur-sm rounded-full p-1 shadow-sm border border-gray-100 dark:border-gray-600">
                     <button 
                       onClick={(e) => {
                         e.stopPropagation()
                         handleEdit(wallet)
                       }} 
                       className="p-2 hover:bg-gray-100 dark:hover:bg-gray-600 rounded-full text-gray-500 dark:text-gray-400 transition-colors"
                     >
                       <Edit className="w-4 h-4" />
                     </button>
                     <button 
                       onClick={(e) => {
                         e.stopPropagation()
                         handleDelete(wallet.id)
                       }} 
                       className="p-2 hover:bg-red-50 dark:hover:bg-red-900/30 rounded-full text-red-500 dark:text-red-400 transition-colors"
                     >
                       <Trash2 className="w-4 h-4" />
                     </button>
                   </div>
                 </div>
                 
                 <div className="relative z-10">
                   <motion.h3 layoutId={`wallet-name-${wallet.id}`} className="text-lg sm:text-xl font-bold text-gray-900 dark:text-white">{wallet.name}</motion.h3>
                   <p className="text-xs sm:text-sm text-gray-500 dark:text-gray-400 mb-1 sm:mb-2">{walletTypeNames[wallet.type]}</p>
                   <motion.div layoutId={`wallet-balance-${wallet.id}`} className="text-2xl sm:text-3xl font-bold text-gray-900 dark:text-white tracking-tight">¥{wallet.balance.toFixed(2)}</motion.div>
                 </div>

                 {/* Background decoration */}
                 <div 
                   className="absolute -bottom-10 -right-10 w-32 h-32 rounded-full blur-2xl opacity-20 pointer-events-none"
                   style={{ backgroundColor: wallet.color || (wallet.type === 'savings' ? '#3B82F6' : wallet.type === 'credit' ? '#EF4444' : wallet.type === 'daily' ? 'var(--primary-500)' : '#8B5CF6') }}
                 ></div>
              </motion.div>
            )
          })}
        </AnimatePresence>
        
        {/* Add New Card Placeholder */}
        <motion.button
           initial={{ opacity: 0, y: 20 }}
           animate={{ opacity: 1, y: 0 }}
           transition={{ delay: wallets.length * 0.05 }}
           whileHover={{ scale: 1.02, backgroundColor: 'rgba(249, 250, 251, 0.8)' }}
           whileTap={{ scale: 0.98 }}
           onClick={() => {
             resetForm()
             setShowModal(true)
           }}
           className="bg-gray-50/50 dark:bg-gray-800/50 rounded-[1.5rem] sm:rounded-[2rem] p-5 sm:p-6 border-2 border-dashed border-gray-200 dark:border-gray-700 flex flex-col items-center justify-center text-gray-400 dark:text-gray-500 hover:text-gray-600 dark:hover:text-gray-300 hover:border-gray-300 dark:hover:border-gray-600 transition-all min-h-[160px] sm:min-h-[200px]"
        >
           <div className="w-10 h-10 sm:w-12 sm:h-12 rounded-full bg-white dark:bg-gray-700 shadow-sm flex items-center justify-center mb-2 sm:mb-3">
             <Plus className="w-5 h-5 sm:w-6 sm:h-6 text-gray-400 dark:text-gray-300" />
           </div>
           <span className="font-medium">添加新钱包</span>
        </motion.button>
      </div>

      {/* Modal */}
      {createPortal(
        <AnimatePresence>
          {showModal && (
            <div className="fixed inset-0 z-[100] flex items-center justify-center px-4">
              <motion.div
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                className="fixed inset-0 bg-black/30 backdrop-blur-sm"
                onClick={resetForm}
              />
              <motion.div
                initial={{ opacity: 0, scale: 0.9, y: 20 }}
                animate={{ opacity: 1, scale: 1, y: 0 }}
                exit={{ opacity: 0, scale: 0.9, y: 20 }}
                className="relative w-full max-w-md bg-white/90 dark:bg-gray-800/90 backdrop-blur-xl rounded-[1.5rem] sm:rounded-[2rem] p-6 sm:p-8 shadow-2xl border border-white/50 dark:border-gray-700 z-10 overflow-hidden max-h-[80vh] flex flex-col"
              >
                <div className="flex justify-between items-center mb-5 sm:mb-6 flex-shrink-0">
                  <h2 className="text-xl sm:text-2xl font-bold text-gray-900 dark:text-white">{editingWallet ? '编辑钱包' : '添加钱包'}</h2>
                  <button onClick={resetForm} className="p-2 hover:bg-gray-100 dark:hover:bg-gray-700 rounded-full transition-colors">
                    <X className="w-5 h-5 text-gray-500 dark:text-gray-400" />
                  </button>
                </div>

                <div className="overflow-y-auto flex-1 pr-2 -mr-2">
                  <form onSubmit={handleSubmit} className="space-y-5 sm:space-y-6 pb-2">
                    <div>
                      <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">钱包名称</label>
                    <input
                      type="text"
                      required
                      value={formData.name}
                      onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                      className="w-full px-4 py-2.5 sm:py-3 rounded-xl border-gray-200 dark:border-gray-600 focus:border-primary-500 focus:ring-primary-500 bg-white/50 dark:bg-gray-700/50 text-gray-900 dark:text-white backdrop-blur-sm transition-all"
                      placeholder="例如：微信零钱"
                    />
                  </div>

                  <div>
                    <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-3">账户类型</label>
                    <div className="grid grid-cols-1 gap-3">
                      {Object.entries(walletTypeNames).map(([value, label]) => {
                        const type = value as Wallet['type']
                        const Icon = walletIcons[type]
                        const isSelected = formData.type === type
                        
                        return (
                          <div 
                            key={value}
                            onClick={() => setFormData({ ...formData, type })}
                            className={`relative flex items-center p-3 rounded-xl border-2 cursor-pointer transition-all ${
                              isSelected 
                                ? 'border-primary-500 bg-primary-50/50 dark:bg-primary-900/20' 
                                : 'border-gray-100 dark:border-gray-700 hover:border-primary-200 dark:hover:border-primary-700 hover:bg-gray-50 dark:hover:bg-gray-700/50'
                            }`}
                          >
                            <div className={`p-2 rounded-lg mr-3 flex-shrink-0 ${
                              isSelected ? 'bg-primary-100 dark:bg-primary-900/40 text-primary-600 dark:text-primary-400' : 'bg-gray-100 dark:bg-gray-700 text-gray-500 dark:text-gray-400'
                            }`}>
                              <Icon className="w-5 h-5" />
                            </div>
                            <div className="flex-1">
                              <div className={`text-sm font-medium ${isSelected ? 'text-primary-900 dark:text-primary-300' : 'text-gray-900 dark:text-white'}`}>
                                {label}
                              </div>
                              <div className="text-xs text-gray-500 dark:text-gray-400 mt-0.5">
                                {walletTypeDescriptions[type]}
                              </div>
                            </div>
                            {isSelected && (
                              <div className="absolute right-3 top-1/2 -translate-y-1/2 text-primary-600 dark:text-primary-400">
                                <CheckCircle2 className="w-5 h-5" />
                              </div>
                            )}
                          </div>
                        )
                      })}
                    </div>
                  </div>

                  {/* Color Selection */}
                  <div>
                    <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-3">显示颜色</label>
                    <div className="flex flex-wrap gap-3">
                      {[
                        '#10B981', '#3B82F6', '#F59E0B', '#EF4444', 
                        '#8B5CF6', '#EC4899', '#6366F1', '#14B8A6',
                        '#F97316', '#84CC16'
                      ].map(color => (
                        <button
                          key={color}
                          type="button"
                          onClick={() => setFormData({ ...formData, color })}
                          className={`w-8 h-8 rounded-full transition-transform hover:scale-110 ${
                            formData.color === color ? 'ring-2 ring-offset-2 ring-gray-400 dark:ring-gray-500 scale-110' : ''
                          }`}
                          style={{ backgroundColor: color }}
                        />
                      ))}
                      <div className="relative">
                        <input 
                          type="color"
                          value={formData.color}
                          onChange={(e) => setFormData({ ...formData, color: e.target.value })}
                          className="w-8 h-8 rounded-full overflow-hidden p-0 border-0 cursor-pointer opacity-0 absolute inset-0"
                        />
                        <div 
                          className={`w-8 h-8 rounded-full border border-gray-200 dark:border-gray-600 flex items-center justify-center ${
                            !['#10B981', '#3B82F6', '#F59E0B', '#EF4444', '#8B5CF6', '#EC4899', '#6366F1', '#14B8A6', '#F97316', '#84CC16'].includes(formData.color) ? 'ring-2 ring-offset-2 ring-gray-400' : ''
                          }`}
                          style={{ 
                            background: !['#10B981', '#3B82F6', '#F59E0B', '#EF4444', '#8B5CF6', '#EC4899', '#6366F1', '#14B8A6', '#F97316', '#84CC16'].includes(formData.color) ? formData.color : 'white'
                          }}
                        >
                          <Plus className="w-4 h-4 text-gray-400" />
                        </div>
                      </div>
                    </div>
                  </div>

                  {/* Balance Input */}
                  <div>
                    <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">当前余额</label>
                    <div className="relative">
                      <div className="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none">
                        <span className="text-gray-500 dark:text-gray-400">¥</span>
                      </div>
                      <input
                        type="number"
                        required
                        step="0.01"
                        value={formData.balance}
                        onChange={(e) => setFormData({ ...formData, balance: parseFloat(e.target.value) })}
                        className="w-full pl-8 pr-4 py-2.5 sm:py-3 rounded-xl border-gray-200 dark:border-gray-600 focus:border-primary-500 focus:ring-primary-500 bg-white/50 dark:bg-gray-700/50 text-gray-900 dark:text-white backdrop-blur-sm transition-all"
                      />
                    </div>
                  </div>

                  <div className="pt-4">
                    <button
                      type="submit"
                      className="w-full flex justify-center py-2.5 sm:py-3 px-4 border border-transparent rounded-xl shadow-lg text-sm font-medium text-white bg-primary-600 hover:bg-primary-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-primary-500 transition-all transform hover:scale-[1.02]"
                    >
                      <Check className="w-4 h-4 mr-2" />
                      {editingWallet ? '保存修改' : '立即创建'}
                    </button>
                  </div>
                </form>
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
