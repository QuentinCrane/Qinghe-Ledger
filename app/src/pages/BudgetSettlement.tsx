import { useEffect, useState } from 'react'
import { useParams, useNavigate } from 'react-router-dom'
import { motion } from 'framer-motion'
import confetti from 'canvas-confetti'
import { useBudgetStore } from '../stores/budgets'
import { useExpenseStore } from '../stores/expenses'
import { calculateBudgetSpent } from '../utils/budgetUtils'
import { CheckCircle, ArrowRight, PiggyBank, TrendingUp, Wallet } from 'lucide-react'
import CountUp from 'react-countup'

export default function BudgetSettlement() {
  const { id } = useParams()
  const navigate = useNavigate()
  const { budgets, budgetItems, updateBudget } = useBudgetStore()
  const { expenses } = useExpenseStore()
  const [budget, setBudget] = useState<any>(null)
  const [stats, setStats] = useState({ total: 0, spent: 0, remaining: 0, percent: 0 })
  const [showConfirm, setShowConfirm] = useState(false)

  useEffect(() => {
    const b = budgets.find(b => b.id === id)
    if (!b) {
      navigate('/budgets')
      return
    }
    setBudget(b)

    // Calculate stats
    const items = budgetItems.filter(i => i.budget_id === b.id)
    const total = items.reduce((sum, i) => sum + i.budget_amount, 0)
    const spent = calculateBudgetSpent(b, budgetItems, expenses)
    const remaining = Math.max(0, total - spent)
    const percent = total > 0 ? (spent / total) * 100 : 0
    
    setStats({ total, spent, remaining, percent })

    // Fire confetti if under budget
    if (remaining >= 0) {
      const duration = 3000
      const end = Date.now() + duration

      const frame = () => {
        confetti({
          particleCount: 2,
          angle: 60,
          spread: 55,
          origin: { x: 0 },
          colors: ['#10B981', '#3B82F6', '#F59E0B']
        })
        confetti({
          particleCount: 2,
          angle: 120,
          spread: 55,
          origin: { x: 1 },
          colors: ['#10B981', '#3B82F6', '#F59E0B']
        })

        if (Date.now() < end) {
          requestAnimationFrame(frame)
        }
      }
      frame()
    }
  }, [id, budgets, budgetItems, expenses, navigate])

  const handleConfirmArchive = () => {
    if (!budget) return
    updateBudget(budget.id, { status: 'archived', archived_at: new Date().toISOString() })
    navigate('/budgets')
  }

  if (!budget) return null

  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-50 via-white to-purple-50 dark:from-gray-900 dark:via-gray-800 dark:to-indigo-900 flex items-center justify-center p-4">
      <motion.div 
        initial={{ opacity: 0, scale: 0.9 }}
        animate={{ opacity: 1, scale: 1 }}
        className="max-w-md w-full bg-white dark:bg-gray-800 rounded-3xl shadow-2xl overflow-hidden relative"
      >
        {/* Header Graphic */}
        <div className="bg-gradient-to-r from-indigo-500 to-purple-600 p-8 text-center relative overflow-hidden">
          <div className="absolute top-0 left-0 w-full h-full opacity-20 bg-[url('https://www.transparenttextures.com/patterns/cubes.png')]"></div>
          <motion.div
            initial={{ y: 20, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            transition={{ delay: 0.2 }}
          >
            <div className="w-16 h-16 bg-white/20 backdrop-blur-lg rounded-full flex items-center justify-center mx-auto mb-4">
              <CheckCircle className="w-8 h-8 text-white" />
            </div>
            <h1 className="text-2xl font-bold text-white mb-1">预算结算完成</h1>
            <p className="text-indigo-100 text-sm">很有仪式感的结束</p>
          </motion.div>
        </div>

        <div className="p-8 space-y-8">
          {/* Main Stats */}
          <div className="text-center space-y-2">
            <p className="text-gray-500 dark:text-gray-400 text-sm">本次预算结余</p>
            <motion.div 
              initial={{ scale: 0.5, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              transition={{ delay: 0.4, type: 'spring' }}
              className="text-5xl font-bold text-transparent bg-clip-text bg-gradient-to-r from-green-500 to-emerald-600"
            >
              ¥<CountUp end={stats.remaining} duration={2} />
            </motion.div>
          </div>

          {/* Details Grid */}
          <div className="grid grid-cols-2 gap-4">
            <div className="bg-gray-50 dark:bg-gray-700/50 p-4 rounded-2xl">
              <div className="flex items-center space-x-2 text-gray-500 dark:text-gray-400 mb-1">
                <Wallet className="w-4 h-4" />
                <span className="text-xs">总预算</span>
              </div>
              <p className="text-lg font-semibold text-gray-900 dark:text-white">¥{stats.total}</p>
            </div>
            <div className="bg-gray-50 dark:bg-gray-700/50 p-4 rounded-2xl">
              <div className="flex items-center space-x-2 text-gray-500 dark:text-gray-400 mb-1">
                <TrendingUp className="w-4 h-4" />
                <span className="text-xs">已支出</span>
              </div>
              <p className="text-lg font-semibold text-gray-900 dark:text-white">¥{stats.spent}</p>
            </div>
          </div>

          {/* Message */}
          <motion.div 
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.8 }}
            className="bg-indigo-50 dark:bg-indigo-900/20 p-4 rounded-xl border border-indigo-100 dark:border-indigo-800 flex items-start space-x-3"
          >
            <PiggyBank className="w-5 h-5 text-indigo-500 mt-0.5 flex-shrink-0" />
            <div>
              <h3 className="text-sm font-semibold text-indigo-900 dark:text-indigo-300">资金已释放</h3>
              <p className="text-xs text-indigo-700 dark:text-indigo-400 mt-1">
                剩余的 ¥{stats.remaining} 预算额度已重新归入您的可用资金池，可用于新的规划或储蓄。
              </p>
            </div>
          </motion.div>

          {/* Action Button */}
          <motion.button
            whileHover={{ scale: 1.02 }}
            whileTap={{ scale: 0.98 }}
            onClick={() => setShowConfirm(true)}
            className="w-full bg-gray-900 dark:bg-white text-white dark:text-gray-900 py-4 rounded-2xl font-semibold text-lg shadow-xl shadow-gray-200 dark:shadow-none flex items-center justify-center space-x-2"
          >
            <span>完成归档</span>
            <ArrowRight className="w-5 h-5" />
          </motion.button>

          {showConfirm && (
            <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/40">
              <motion.div
                initial={{ opacity: 0, y: 20 }}
                animate={{ opacity: 1, y: 0 }}
                className="w-[92%] max-w-md bg-white dark:bg-gray-800 rounded-2xl shadow-2xl border border-gray-100 dark:border-gray-700 p-6"
              >
                <h3 className="text-lg font-bold text-gray-900 dark:text-white">确认结算归档</h3>
                <p className="text-sm text-gray-600 dark:text-gray-300 mt-2">归档后，该预算计划将从列表中消失。您仍然可以在预算页的“已归档预算”中撤回归档。</p>
                <div className="grid grid-cols-2 gap-3 mt-6">
                  <button
                    onClick={() => setShowConfirm(false)}
                    className="px-4 py-2 rounded-xl border border-gray-200 dark:border-gray-700 text-gray-700 dark:text-gray-300 bg-gray-50 dark:bg-gray-700/50"
                  >
                    取消
                  </button>
                  <button
                    onClick={handleConfirmArchive}
                    className="px-4 py-2 rounded-xl bg-gray-900 dark:bg-white text-white dark:text-gray-900"
                  >
                    确认归档
                  </button>
                </div>
              </motion.div>
            </div>
          )}
        </div>
      </motion.div>
    </div>
  )
}
