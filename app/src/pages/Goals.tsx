import { useState, useRef, useEffect } from 'react'
import { createPortal } from 'react-dom'
import { motion, AnimatePresence } from 'framer-motion'
import { useGoalStore, Goal } from '../stores/goals'
import { useWalletStore } from '../stores/wallets'
import { useExpenseStore } from '../stores/expenses'
import { Plus, Target, Trophy, Trash2, Edit, TrendingUp, X, Check, Wallet } from 'lucide-react'
import PageTransition from '../components/PageTransition'
import confetti from 'canvas-confetti'
import CountUp from '../components/CountUp'
import ProgressBar from '../components/ProgressBar'

const GOAL_ICONS = ['✈️', '📱', '🚗', '🏠', '🎓', '💍', '🎮', '🎸', '🚲', '💻', '👗', '🍔', '🏋️', '📚', '🎨']
const GOAL_COLORS = ['#10B981', '#3B82F6', '#8B5CF6', '#F59E0B', '#EF4444', '#EC4899', '#06B6D4', '#84CC16']

export default function Goals() {
  const { goals, addGoal, updateGoal, deleteGoal } = useGoalStore()
  const { wallets, updateWallet } = useWalletStore()
  const { expenses, setExpenses, addExpense } = useExpenseStore()
  
  const [selectedGoalId, setSelectedGoalId] = useState<string | null>(null)
  const [isEditing, setIsEditing] = useState(false)
  
  // Deposit State
  const [depositAmount, setDepositAmount] = useState('')
  const [selectedWalletId, setSelectedWalletId] = useState<string>('')
  const [targetWalletId, setTargetWalletId] = useState<string>('')

  // Set default wallet
  useEffect(() => {
    if (wallets.length > 0 && !selectedWalletId) {
      setSelectedWalletId(wallets[0].id)
    }
    // Default target wallet to first savings wallet if available
    const savingsWallet = wallets.find(w => w.type === 'savings')
    if (savingsWallet && !targetWalletId) {
      setTargetWalletId(savingsWallet.id)
    }
  }, [wallets])

  // New Goal / Edit Goal Form State
  const [formData, setFormData] = useState({
    name: '',
    target_amount: '',
    icon: GOAL_ICONS[0],
    color: GOAL_COLORS[0]
  })

  const selectedGoal = goals.find(g => g.id === selectedGoalId)

  const handleOpenCreate = () => {
    setSelectedGoalId('new')
    setFormData({
      name: '',
      target_amount: '',
      icon: GOAL_ICONS[0],
      color: GOAL_COLORS[0]
    })
    setIsEditing(true)
  }

  const handleOpenEdit = (goal: Goal) => {
    setFormData({
      name: goal.name,
      target_amount: goal.target_amount.toString(),
      icon: goal.icon,
      color: goal.color
    })
    setIsEditing(true)
  }

  const handleSaveGoal = () => {
    const goalData = {
      name: formData.name,
      target_amount: parseFloat(formData.target_amount) || 0,
      icon: formData.icon,
      color: formData.color
    }

    if (selectedGoalId === 'new') {
      const newId = `goal-${Date.now()}`
      addGoal({
        id: newId,
        user_id: 'local',
        current_amount: 0,
        created_at: new Date().toISOString(),
        ...goalData
      })
      setSelectedGoalId(null)
    } else if (selectedGoal) {
      updateGoal(selectedGoal.id, goalData)
      setIsEditing(false)
    }
  }

  const handleDeleteGoal = (goal: Goal) => {
    if (!window.confirm(`确定要删除愿望 "${goal.name}" 吗？`)) return

    // Refund logic
    if (goal.current_amount > 0) {
        // Try to find a wallet to refund to
        const refundWalletId = selectedWalletId || (wallets.length > 0 ? wallets[0].id : null)
        const refundWallet = wallets.find(w => w.id === refundWalletId)

        if (refundWallet) {
            if (window.confirm(`该愿望已存入 ¥${goal.current_amount}。\n是否将资金退回到钱包 "${refundWallet.name}" 并清除相关存入记录？\n(点击"确定"退款并还原状态，点击"取消"仅删除愿望)`)) {
                // 1. Refund to Wallet
                updateWallet(refundWallet.id, { balance: refundWallet.balance + goal.current_amount })
                
                // 2. Remove associated expense records
                // Match description: "存入愿望: GoalName"
                const goalName = goal.name
                const newExpenses = expenses.filter(e => !e.description.startsWith(`存入愿望: ${goalName}`))
                setExpenses(newExpenses)
                
                alert(`已退回 ¥${goal.current_amount} 到 "${refundWallet.name}"，并清除了相关存入记录。`)
            }
        }
    }

    deleteGoal(goal.id)
    setSelectedGoalId(null)
  }

  const handleDeposit = () => {
    if (!selectedGoal) return

    const amount = parseFloat(depositAmount) || 0
    if (amount <= 0) return

    if (!selectedWalletId) {
      alert('请选择支付钱包')
      return
    }

    const wallet = wallets.find(w => w.id === selectedWalletId)
    if (!wallet) return

    if (wallet.balance < amount) {
      alert(`钱包 "${wallet.name}" 余额不足 (剩余 ¥${wallet.balance})`)
      return
    }
    
    // 1. Update Goal
    const newAmount = selectedGoal.current_amount + amount
    updateGoal(selectedGoal.id, { current_amount: newAmount })

    // 2. Deduct from Wallet
    updateWallet(wallet.id, { balance: wallet.balance - amount })

    // 3. Add to Target Wallet (if selected and different)
    if (targetWalletId && targetWalletId !== wallet.id) {
      const targetWallet = wallets.find(w => w.id === targetWalletId)
      if (targetWallet) {
        updateWallet(targetWallet.id, { balance: targetWallet.balance + amount })
      }
    }

    // 4. Record Expense (Transfer to Goal)
    addExpense({
      id: `expense-${Date.now()}`,
      wallet_id: wallet.id,
      budget_item_id: null,
      budget_id: null,
      amount: amount,
      description: `存入愿望: ${selectedGoal.name}${targetWalletId ? ' (划转)' : ''}`,
      expense_date: new Date().toISOString(),
      created_at: new Date().toISOString(),
      type: 'expense'
    })
    
    if (newAmount >= selectedGoal.target_amount && selectedGoal.current_amount < selectedGoal.target_amount) {
      confetti({
        particleCount: 150,
        spread: 70,
        origin: { y: 0.6 },
        colors: [selectedGoal.color, '#FFD700', '#FFFFFF']
      })
    }

    setDepositAmount('')
    // Don't close modal immediately, let user see progress
  }

  return (
    <PageTransition className="space-y-5 sm:space-y-6 pb-20 sm:pb-24">
      <div className="flex justify-between items-center px-2">
        <div>
          <h1 className="text-2xl sm:text-3xl font-bold text-gray-900">存钱愿望</h1>
          <p className="text-xs sm:text-sm text-gray-500 mt-1">点击卡片查看详情或存钱</p>
        </div>
        <button
          onClick={handleOpenCreate}
          className="inline-flex items-center px-3 py-1.5 sm:px-4 sm:py-2 border border-transparent shadow-sm text-xs sm:text-sm font-medium rounded-xl sm:rounded-md text-white bg-green-600 hover:bg-green-700 transition-colors"
        >
          <Plus className="h-4 w-4 mr-1.5 sm:mr-2" />
          新建愿望
        </button>
      </div>

      {/* Goals Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4 sm:gap-6">
        {goals.map((goal) => (
          <motion.div
            layoutId={`card-${goal.id}`}
            key={goal.id}
            onClick={() => setSelectedGoalId(goal.id)}
            className="bg-white dark:bg-gray-800 rounded-[1.5rem] sm:rounded-[2rem] shadow-xl shadow-gray-100/50 dark:shadow-none border border-white/50 dark:border-gray-700 overflow-hidden cursor-pointer relative group backdrop-blur-xl"
            whileHover={{ y: -8, boxShadow: "0 20px 25px -5px rgba(0, 0, 0, 0.1), 0 10px 10px -5px rgba(0, 0, 0, 0.04)" }}
            transition={{ type: "spring", stiffness: 300, damping: 30 }}
          >
             {/* Liquid Background */}
             <motion.div 
                className="absolute bottom-0 left-0 right-0 bg-opacity-10 transition-all duration-1000 ease-out"
                style={{ 
                  backgroundColor: goal.color, 
                  height: `${Math.min((goal.current_amount / goal.target_amount) * 100, 100)}%`,
                  opacity: 0.1
                }}
              />
            <div className="p-5 sm:p-6 relative z-10">
              <div className="flex justify-between items-start mb-3 sm:mb-4">
                <motion.div 
                  layoutId={`icon-${goal.id}`}
                  className="w-12 h-12 sm:w-14 sm:h-14 rounded-xl sm:rounded-2xl flex items-center justify-center text-2xl sm:text-3xl shadow-sm"
                  style={{ backgroundColor: `${goal.color}20` }}
                >
                  {goal.icon}
                </motion.div>
                <div className="text-right">
                   <motion.div layoutId={`percentage-${goal.id}`} className="text-xl sm:text-2xl font-bold" style={{ color: goal.color }}>
                      {Math.min((goal.current_amount / goal.target_amount) * 100, 100).toFixed(0)}%
                   </motion.div>
                </div>
              </div>

              <motion.h3 layoutId={`title-${goal.id}`} className="text-lg sm:text-xl font-bold text-gray-900 dark:text-white mb-1">{goal.name}</motion.h3>
              
              <div className="flex justify-between items-end mt-3 sm:mt-4">
                <div>
                  <p className="text-[10px] sm:text-xs text-gray-500 dark:text-gray-400 mb-0.5 sm:mb-1">已存入</p>
                  <p className="text-base sm:text-lg font-semibold text-gray-900 dark:text-white">¥{goal.current_amount.toFixed(0)}</p>
                </div>
                <div className="text-right">
                  <p className="text-[10px] sm:text-xs text-gray-500 dark:text-gray-400 mb-0.5 sm:mb-1">目标金额</p>
                  <p className="text-base sm:text-lg font-semibold text-gray-500 dark:text-gray-400">¥{goal.target_amount.toFixed(0)}</p>
                </div>
              </div>
              
              <div className="mt-3 sm:mt-4">
                 <ProgressBar value={goal.current_amount} max={goal.target_amount} color={goal.color} height={6} animated={false} />
              </div>
            </div>
          </motion.div>
        ))}
      </div>
      
      {goals.length === 0 && (
        <div className="text-center py-12 bg-gray-50 rounded-xl border border-dashed border-gray-300">
          <Trophy className="mx-auto h-12 w-12 text-gray-400" />
          <h3 className="mt-2 text-sm font-medium text-gray-900">还没有愿望</h3>
          <p className="mt-1 text-sm text-gray-500">创建一个存钱目标，开始积累财富吧</p>
        </div>
      )}

      {/* Expanded Card Modal / Overlay */}
      {createPortal(
        <AnimatePresence>
          {(selectedGoalId && selectedGoalId !== 'new') && selectedGoal && (
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4 sm:p-6">
              <motion.div
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                onClick={() => setSelectedGoalId(null)}
                className="fixed inset-0 bg-black/40 backdrop-blur-sm"
              />
              
              <motion.div
                layoutId={`card-${selectedGoal.id}`}
                className="w-full max-w-lg bg-white/90 dark:bg-gray-800/90 backdrop-blur-xl rounded-[1.5rem] sm:rounded-[2.5rem] shadow-2xl shadow-gray-200 dark:shadow-none border border-white/50 dark:border-gray-700 overflow-hidden relative z-10 max-h-[85vh] sm:max-h-[90vh] flex flex-col"
              >
                <button 
                  onClick={(e) => { e.stopPropagation(); setSelectedGoalId(null); setIsEditing(false); }}
                  className="absolute top-4 right-4 p-2 bg-white/50 rounded-full hover:bg-white/80 transition-colors z-20"
                >
                  <X className="w-5 h-5 sm:w-6 sm:h-6 text-gray-500" />
                </button>

                {/* Header Section */}
                <div className={`relative p-6 sm:p-8 text-center overflow-hidden flex-shrink-0 transition-colors duration-300`} style={{ backgroundColor: `${selectedGoal.color}15` }}>
                   <motion.div 
                      className="absolute inset-0 opacity-10"
                      style={{ 
                          backgroundColor: selectedGoal.color,
                          height: `${Math.min((selectedGoal.current_amount / selectedGoal.target_amount) * 100, 100)}%`,
                          bottom: 0,
                          top: 'auto'
                      }}
                   />

                   <motion.div 
                    layoutId={`icon-${selectedGoal.id}`}
                    className="w-20 h-20 sm:w-24 sm:h-24 mx-auto rounded-2xl sm:rounded-3xl flex items-center justify-center text-4xl sm:text-5xl shadow-lg mb-3 sm:mb-4 bg-white"
                  >
                    {selectedGoal.icon}
                  </motion.div>

                  <motion.h2 layoutId={`title-${selectedGoal.id}`} className="text-2xl sm:text-3xl font-bold text-gray-900 mb-1 sm:mb-2">
                    {selectedGoal.name}
                  </motion.h2>

                  <motion.div layoutId={`percentage-${selectedGoal.id}`} className="text-3xl sm:text-4xl font-black mb-1 sm:mb-2" style={{ color: selectedGoal.color }}>
                     <CountUp value={Math.min((selectedGoal.current_amount / selectedGoal.target_amount) * 100, 100)} suffix="%" decimals={0} />
                  </motion.div>

                  <div className="flex justify-center items-center space-x-2 text-gray-600 text-sm sm:text-lg">
                      <span className="font-medium">当前: ¥{selectedGoal.current_amount.toFixed(0)}</span>
                      <span>/</span>
                      <span className="font-medium">目标: ¥{selectedGoal.target_amount.toFixed(0)}</span>
                  </div>
                </div>

                {/* Content Section */}
                <div className="p-6 sm:p-8 overflow-y-auto flex-1">
                  {!isEditing ? (
                    <div className="space-y-6 sm:space-y-8">
                      {/* Deposit Input */}
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-2">存入金额</label>
                        <div className="relative rounded-md shadow-sm">
                          <div className="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none">
                            <span className="text-gray-500 sm:text-sm">¥</span>
                          </div>
                          <input
                            type="number"
                            value={depositAmount}
                            onChange={(e) => setDepositAmount(e.target.value)}
                            className="focus:ring-green-500 focus:border-green-500 block w-full pl-7 pr-12 py-3 sm:py-4 text-lg sm:text-xl border-gray-300 rounded-xl"
                            placeholder="0.00"
                          />
                          <div className="absolute inset-y-0 right-0 pr-3 flex items-center pointer-events-none">
                            <span className="text-gray-500 sm:text-sm">CNY</span>
                          </div>
                        </div>

                        <div className="mt-4">
                          <label className="block text-sm font-medium text-gray-700 mb-2">支付钱包</label>
                          <div className="flex flex-col space-y-2 max-h-40 overflow-y-auto custom-scrollbar">
                            {wallets.map(wallet => (
                              <button
                                key={wallet.id}
                                onClick={() => setSelectedWalletId(wallet.id)}
                                className={`relative flex items-center p-3 rounded-xl border transition-all ${
                                  selectedWalletId === wallet.id
                                    ? 'border-green-500 bg-green-50 ring-1 ring-green-500'
                                    : 'border-gray-200 hover:border-gray-300 hover:bg-gray-50'
                                }`}
                              >
                                <div className={`w-8 h-8 rounded-lg flex items-center justify-center mr-3 ${
                                  selectedWalletId === wallet.id ? 'bg-green-100 text-green-600' : 'bg-gray-100 text-gray-500'
                                }`}>
                                  <Wallet className="w-4 h-4" />
                                </div>
                                <div className="text-left flex-1">
                                  <div className={`text-sm font-medium ${
                                    selectedWalletId === wallet.id ? 'text-green-900' : 'text-gray-900'
                                  }`}>
                                    {wallet.name}
                                  </div>
                                  <div className={`text-xs ${
                                    selectedWalletId === wallet.id ? 'text-green-600' : 'text-gray-500'
                                  }`}>
                                    余额: ¥{wallet.balance.toFixed(2)}
                                  </div>
                                </div>
                                {selectedWalletId === wallet.id && (
                                  <div className="absolute right-3 top-1/2 -translate-y-1/2">
                                    <Check className="w-4 h-4 text-green-600" />
                                  </div>
                                )}
                              </button>
                            ))}
                          </div>
                        </div>

                        {/* Target Wallet Selection */}
                        <div className="mt-4">
                          <label className="block text-sm font-medium text-gray-700 mb-2">存入账户 (可选)</label>
                          <div className="flex flex-col space-y-2 max-h-40 overflow-y-auto custom-scrollbar">
                            <button
                              onClick={() => setTargetWalletId('')}
                              className={`relative flex items-center p-3 rounded-xl border transition-all ${
                                !targetWalletId
                                  ? 'border-gray-500 bg-gray-50 ring-1 ring-gray-500'
                                  : 'border-gray-200 hover:border-gray-300 hover:bg-gray-50'
                              }`}
                            >
                              <div className="w-8 h-8 rounded-lg flex items-center justify-center mr-3 bg-gray-100 text-gray-500">
                                <Target className="w-4 h-4" />
                              </div>
                              <div className="text-left flex-1">
                                <div className="text-sm font-medium text-gray-900">不划转资金</div>
                                <div className="text-xs text-gray-500">仅记录进度，不移动资金</div>
                              </div>
                              {!targetWalletId && (
                                <div className="absolute right-3 top-1/2 -translate-y-1/2">
                                  <Check className="w-4 h-4 text-gray-600" />
                                </div>
                              )}
                            </button>
                            {wallets.filter(w => w.type === 'savings').map(wallet => (
                              <button
                                key={wallet.id}
                                onClick={() => setTargetWalletId(wallet.id)}
                                className={`relative flex items-center p-3 rounded-xl border transition-all ${
                                  targetWalletId === wallet.id
                                    ? 'border-blue-500 bg-blue-50 ring-1 ring-blue-500'
                                    : 'border-gray-200 hover:border-gray-300 hover:bg-gray-50'
                                }`}
                              >
                                <div className={`w-8 h-8 rounded-lg flex items-center justify-center mr-3 ${
                                  targetWalletId === wallet.id ? 'bg-blue-100 text-blue-600' : 'bg-gray-100 text-gray-500'
                                }`}>
                                  <Wallet className="w-4 h-4" />
                                </div>
                                <div className="text-left flex-1">
                                  <div className={`text-sm font-medium ${
                                    targetWalletId === wallet.id ? 'text-blue-900' : 'text-gray-900'
                                  }`}>
                                    {wallet.name}
                                  </div>
                                  <div className={`text-xs ${
                                    targetWalletId === wallet.id ? 'text-blue-600' : 'text-gray-500'
                                  }`}>
                                    余额: ¥{wallet.balance.toFixed(2)}
                                  </div>
                                </div>
                                {targetWalletId === wallet.id && (
                                  <div className="absolute right-3 top-1/2 -translate-y-1/2">
                                    <Check className="w-4 h-4 text-blue-600" />
                                  </div>
                                )}
                              </button>
                            ))}
                          </div>
                        </div>
                        
                        <button
                          onClick={handleDeposit}
                          disabled={!depositAmount || parseFloat(depositAmount) <= 0}
                          className="mt-4 w-full flex justify-center py-2.5 sm:py-3 px-4 border border-transparent rounded-xl shadow-sm text-sm font-bold text-white bg-green-600 hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-green-500 disabled:opacity-50 disabled:cursor-not-allowed transition-all active:scale-95"
                        >
                          <TrendingUp className="w-5 h-5 mr-2" />
                          确认存入
                        </button>
                      </div>

                      {/* Quick Actions */}
                      <div className="grid grid-cols-2 gap-3 sm:gap-4">
                          <button 
                              onClick={() => handleOpenEdit(selectedGoal)}
                              className="flex items-center justify-center py-2.5 sm:py-3 px-4 border border-gray-200 rounded-xl text-sm font-medium text-gray-700 hover:bg-gray-50 transition-colors"
                          >
                              <Edit className="w-4 h-4 mr-2" />
                              编辑目标
                          </button>
                          <button 
                              onClick={() => handleDeleteGoal(selectedGoal)}
                              className="flex items-center justify-center py-2.5 sm:py-3 px-4 border border-red-200 rounded-xl text-sm font-medium text-red-600 hover:bg-red-50 transition-colors"
                          >
                              <Trash2 className="w-4 h-4 mr-2" />
                              删除目标
                          </button>
                      </div>
                    </div>
                  ) : (
                    // Edit Form
                    <div className="space-y-4">
                       <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">目标名称</label>
                        <input
                          type="text"
                          value={formData.name}
                          onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                          className="mt-1 block w-full border-gray-300 rounded-xl shadow-sm focus:ring-green-500 focus:border-green-500 py-2.5 sm:py-3 sm:text-sm"
                        />
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">目标金额</label>
                        <input
                          type="number"
                          value={formData.target_amount}
                          onChange={(e) => setFormData({ ...formData, target_amount: e.target.value })}
                          className="mt-1 block w-full border-gray-300 rounded-xl shadow-sm focus:ring-green-500 focus:border-green-500 py-2.5 sm:py-3 sm:text-sm"
                        />
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-2">选择图标</label>
                        <div className="flex flex-wrap gap-2">
                          {GOAL_ICONS.map(icon => (
                            <button
                              key={icon}
                              type="button"
                              onClick={() => setFormData({ ...formData, icon })}
                              className={`w-10 h-10 rounded-lg flex items-center justify-center text-xl border ${
                                formData.icon === icon ? 'border-green-500 bg-green-50' : 'border-gray-200 hover:bg-gray-50'
                              }`}
                            >
                              {icon}
                            </button>
                          ))}
                        </div>
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-2">主题颜色</label>
                        <div className="flex flex-wrap gap-3">
                          {GOAL_COLORS.map(color => (
                            <button
                              key={color}
                              type="button"
                              onClick={() => setFormData({ ...formData, color })}
                              className={`w-8 h-8 rounded-full transition-transform ${
                                formData.color === color ? 'ring-2 ring-offset-2 ring-green-500 scale-110' : 'hover:scale-110'
                              }`}
                              style={{ backgroundColor: color }}
                            />
                          ))}
                        </div>
                      </div>
                      <div className="flex gap-3 mt-6">
                          <button
                              onClick={() => setIsEditing(false)}
                              className="flex-1 py-2.5 sm:py-3 px-4 border border-gray-300 rounded-xl shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50"
                          >
                              取消
                          </button>
                          <button
                              onClick={handleSaveGoal}
                              className="flex-1 py-2.5 sm:py-3 px-4 border border-transparent rounded-xl shadow-sm text-sm font-medium text-white bg-green-600 hover:bg-green-700"
                          >
                              保存
                          </button>
                      </div>
                    </div>
                  )}
                </div>
              </motion.div>
            </div>
          )}
        </AnimatePresence>,
        document.body
      )}
      
      {/* Create Modal (Standard Modal for Creation) */}
      {createPortal(
        <AnimatePresence>
          {selectedGoalId === 'new' && (
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4 sm:p-6">
               <motion.div
                  initial={{ opacity: 0 }}
                  animate={{ opacity: 1 }}
                  exit={{ opacity: 0 }}
                  onClick={() => setSelectedGoalId(null)}
                  className="fixed inset-0 bg-black/40 backdrop-blur-sm"
                />
               
               <motion.div 
                  initial={{ scale: 0.9, opacity: 0 }}
                  animate={{ scale: 1, opacity: 1 }}
                  exit={{ scale: 0.9, opacity: 0 }}
                  className="bg-white rounded-[1.5rem] sm:rounded-[2rem] shadow-2xl p-6 sm:p-8 w-full max-w-md sm:max-w-lg relative z-10"
               >
                   <div className="flex justify-between items-center mb-4 sm:mb-6">
                       <h3 className="text-xl sm:text-2xl font-bold text-gray-900">创建新愿望</h3>
                       <button onClick={() => setSelectedGoalId(null)} className="p-2 hover:bg-gray-100 rounded-full transition-colors">
                          <X className="w-5 h-5 sm:w-6 sm:h-6 text-gray-500" />
                       </button>
                   </div>
                   
                   <div className="space-y-4 sm:space-y-5">
                       <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">目标名称</label>
                        <input
                          type="text"
                          value={formData.name}
                          onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                          className="mt-1 block w-full border-gray-300 rounded-xl shadow-sm focus:ring-green-500 focus:border-green-500 py-2.5 sm:py-3 sm:text-sm"
                          placeholder="例如：新款 iPhone"
                        />
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">目标金额</label>
                        <input
                          type="number"
                          value={formData.target_amount}
                          onChange={(e) => setFormData({ ...formData, target_amount: e.target.value })}
                          className="mt-1 block w-full border-gray-300 rounded-xl shadow-sm focus:ring-green-500 focus:border-green-500 py-2.5 sm:py-3 sm:text-sm"
                          placeholder="10000"
                        />
                      </div>
                       <div>
                        <label className="block text-sm font-medium text-gray-700 mb-2">选择图标</label>
                        <div className="flex flex-wrap gap-2 sm:gap-3">
                          {GOAL_ICONS.map(icon => (
                            <button
                              key={icon}
                              onClick={() => setFormData({ ...formData, icon })}
                              className={`w-10 h-10 sm:w-12 sm:h-12 rounded-xl flex items-center justify-center text-xl sm:text-2xl border transition-colors ${
                                formData.icon === icon ? 'border-green-500 bg-green-50' : 'border-gray-200 hover:bg-gray-50'
                              }`}
                            >
                              {icon}
                            </button>
                          ))}
                        </div>
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-2">主题颜色</label>
                        <div className="flex flex-wrap gap-3 sm:gap-4">
                          {GOAL_COLORS.map(color => (
                            <button
                              key={color}
                              onClick={() => setFormData({ ...formData, color })}
                              className={`w-8 h-8 sm:w-10 sm:h-10 rounded-full transition-transform ${
                                formData.color === color ? 'ring-2 ring-offset-2 ring-green-500 scale-110' : 'hover:scale-110'
                              }`}
                              style={{ backgroundColor: color }}
                            />
                          ))}
                        </div>
                      </div>
                      <button
                          onClick={handleSaveGoal}
                          className="w-full mt-4 sm:mt-6 py-3 sm:py-3.5 px-4 border border-transparent rounded-xl shadow-sm text-sm sm:text-base font-bold text-white bg-green-600 hover:bg-green-700 transition-all active:scale-95"
                      >
                          立即创建
                      </button>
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
