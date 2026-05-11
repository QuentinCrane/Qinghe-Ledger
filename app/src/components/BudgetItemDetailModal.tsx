import { useMemo } from 'react'
import { motion } from 'framer-motion'
import { X, TrendingUp, Calendar, ArrowUpRight, ArrowDownLeft } from 'lucide-react'
import { BudgetItem } from '../stores/budgets'
import { useExpenseStore } from '../stores/expenses'
import { format } from 'date-fns'
import { zhCN } from 'date-fns/locale'
import { PieChart, Pie, Cell, ResponsiveContainer, Tooltip, BarChart, Bar, XAxis, YAxis, CartesianGrid } from 'recharts'
import ProgressBar from './ProgressBar'
import { getExpenseBudgetImpact } from '../utils/budgetUtils'

interface BudgetItemDetailModalProps {
  item: BudgetItem | null
  onClose: () => void
}

export default function BudgetItemDetailModal({ item, onClose }: BudgetItemDetailModalProps) {
  const { expenses } = useExpenseStore()

  const itemExpenses = useMemo(() => {
    if (!item) return []
    return expenses
      .filter(e => e.budget_item_id === item.id)
      .sort((a, b) => new Date(b.expense_date).getTime() - new Date(a.expense_date).getTime())
  }, [item, expenses])

  const totalSpent = useMemo(() => {
    const grossSpent = itemExpenses
      .filter(e => e.type === 'expense')
      .reduce((sum, e) => sum + e.amount, 0)
    const reimbursedTotal = itemExpenses
      .filter(e => e.type === 'expense' && e.pending_reimbursement_status === 'reimbursed')
      .reduce((sum, e) => sum + Math.max(0, Math.min(e.pending_reimbursement_amount || 0, e.amount)), 0)
    const netSpent = itemExpenses.reduce((sum, e) => sum + getExpenseBudgetImpact(e), 0)
    return { grossSpent, reimbursedTotal, netSpent }
  }, [itemExpenses])

  const remaining = item ? item.budget_amount - totalSpent.netSpent : 0
  const percentage = item && item.budget_amount > 0 ? (totalSpent.netSpent / item.budget_amount) * 100 : 0
  const remainingPercentLabel =
    item.budget_amount > 0
      ? ((remaining / item.budget_amount) * 100).toFixed(0)
      : totalSpent.netSpent > 0
        ? '∞'
        : '0'

  // Daily Trend Data
  const trendData = useMemo(() => {
    const map = new Map<string, number>()
    // Use all expenses for trend to show history
    itemExpenses.forEach(e => {
      const date = format(new Date(e.expense_date), 'MM-dd')
      map.set(date, (map.get(date) || 0) + getExpenseBudgetImpact(e))
    })
    // Convert to array and sort by date, take last 7 entries
    return Array.from(map.entries())
        .map(([date, amount]) => ({ date, amount }))
        .sort((a, b) => a.date.localeCompare(b.date))
        .slice(-7)
  }, [itemExpenses])

  if (!item) return null

  return (
    <motion.div
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      exit={{ opacity: 0 }}
      onClick={onClose}
      className="fixed inset-0 z-[100] flex items-center justify-center p-4 bg-black/20 backdrop-blur-sm"
    >
      <motion.div
        initial={{ opacity: 0, scale: 0.95, y: 20 }}
        animate={{ opacity: 1, scale: 1, y: 0 }}
        exit={{ opacity: 0, scale: 0.95, y: 20 }}
        onClick={(e) => e.stopPropagation()}
        className="bg-white dark:bg-gray-800 rounded-3xl shadow-2xl w-full max-w-md overflow-hidden relative z-10 flex flex-col max-h-[70vh] will-change-transform"
      >
        {/* Header */}
        <div className="p-6 border-b border-gray-100 dark:border-gray-700 flex justify-between items-center bg-gray-50/50 dark:bg-gray-900/50">
          <div className="flex items-center space-x-3">
            <div 
                className="w-10 h-10 rounded-xl flex items-center justify-center text-xl shadow-sm"
                style={{ backgroundColor: item.color || '#F3F4F6' }}
            >
                {item.icon || '💡'}
            </div>
            <div>
                <h3 className="text-xl font-bold text-gray-900 dark:text-white">{item.name}</h3>
            </div>
          </div>
          <button onClick={onClose} className="p-2 hover:bg-gray-100 dark:hover:bg-gray-700 rounded-full transition-colors text-gray-400 hover:text-gray-600 dark:hover:text-gray-300">
            <X className="w-6 h-6" />
          </button>
        </div>

        <div className="flex-1 overflow-y-auto custom-scrollbar p-5 space-y-6">
            {/* Summary Cards */}
            <div className="grid grid-cols-3 gap-3">
                <div className="p-3 bg-green-50 dark:bg-green-900/20 rounded-2xl border border-green-100 dark:border-green-900/30">
                    <p className="text-[10px] text-green-600 dark:text-green-400 font-medium mb-0.5">总预算</p>
                    <p className="text-lg font-bold text-green-700 dark:text-green-300">¥{item.budget_amount.toFixed(0)}</p>
                </div>
                <div className="p-3 bg-blue-50 dark:bg-blue-900/20 rounded-2xl border border-blue-100 dark:border-blue-900/30">
                    <p className="text-[10px] text-blue-600 dark:text-blue-400 font-medium mb-0.5">预算占用</p>
                    <p className="text-lg font-bold text-blue-700 dark:text-blue-300">¥{totalSpent.netSpent.toFixed(0)}</p>
                </div>
                <div className={`p-3 rounded-2xl border ${remaining < 0 ? 'bg-red-50 dark:bg-red-900/20 border-red-100 dark:border-red-900/30' : 'bg-gray-50 dark:bg-gray-700/30 border-gray-100 dark:border-gray-700'}`}>
                    <p className={`text-[10px] font-medium mb-0.5 ${remaining < 0 ? 'text-red-600 dark:text-red-400' : 'text-gray-600 dark:text-gray-400'}`}>剩余</p>
                    <p className={`text-lg font-bold ${remaining < 0 ? 'text-red-700 dark:text-red-300' : 'text-gray-700 dark:text-gray-200'}`}>¥{remaining.toFixed(0)}</p>
                </div>
            </div>

            {/* Progress */}
            <div>
                <div className="flex justify-between text-xs font-medium text-gray-600 dark:text-gray-400 mb-1.5">
                    <span>预算进度</span>
                    <span className={percentage > 100 ? 'text-red-500 dark:text-red-400' : 'text-green-500 dark:text-green-400'}>{percentage.toFixed(1)}%</span>
                </div>
                <ProgressBar value={totalSpent.netSpent} max={item.budget_amount} color={percentage > 100 ? '#EF4444' : '#10B981'} height={10} />
            </div>

            {/* Charts */}
            <div className="grid grid-cols-1 gap-5">
                 <div className="bg-gray-50 dark:bg-gray-700/30 rounded-2xl p-4">
                    <h4 className="text-xs font-bold text-gray-700 dark:text-gray-200 mb-3 flex items-center">
                        <Calendar className="w-3 h-3 mr-2" />
                        预算占比
                    </h4>
                    <div className="flex items-center justify-between">
                         <div className="w-28 h-28 relative">
                             <ResponsiveContainer width="100%" height="100%">
                                <PieChart>
                                    <Pie
                                        data={[
                                            { name: '已占用', value: totalSpent.netSpent },
                                            { name: '剩余', value: Math.max(0, remaining) }
                                        ]}
                                        cx="50%"
                                        cy="50%"
                                        innerRadius={25}
                                        outerRadius={40}
                                        paddingAngle={4}
                                        dataKey="value"
                                    >
                                        <Cell fill="#3B82F6" />
                                        <Cell fill="#10B981" />
                                    </Pie>
                                    <Tooltip 
                                        formatter={(value: number) => `¥${value.toFixed(2)}`}
                                        contentStyle={{ borderRadius: '8px', fontSize: '12px' }}
                                    />
                                </PieChart>
                             </ResponsiveContainer>
                             <div className="absolute inset-0 flex items-center justify-center flex-col pointer-events-none">
                                <span className="text-[10px] text-gray-400">剩余</span>
                                <span className={`text-sm font-bold ${remaining < 0 ? 'text-red-500' : 'text-green-500'}`}>
                                    {remainingPercentLabel}%
                                </span>
                             </div>
                         </div>
                         <div className="flex-1 ml-4 space-y-2">
                            <div className="flex items-center justify-between text-xs">
                                <div className="flex items-center text-gray-500">
                                    <div className="w-2 h-2 rounded-full bg-blue-500 mr-2"></div>
                                    预算占用
                                </div>
                                <span className="font-bold text-gray-700">¥{totalSpent.netSpent.toFixed(2)}</span>
                            </div>
                            <div className="flex items-center justify-between text-xs">
                                <div className="flex items-center text-gray-500">
                                    <div className={`w-2 h-2 rounded-full mr-2 ${remaining < 0 ? 'bg-red-500' : 'bg-green-500'}`}></div>
                                    剩余可用
                                </div>
                                <span className={`font-bold ${remaining < 0 ? 'text-red-500' : 'text-gray-700'}`}>¥{remaining.toFixed(2)}</span>
                            </div>
                            {totalSpent.reimbursedTotal > 0 && (
                              <div className="flex items-center justify-between text-xs">
                                  <div className="flex items-center text-gray-500">
                                      <div className="w-2 h-2 rounded-full bg-emerald-500 mr-2"></div>
                                      已报销
                                  </div>
                                  <span className="font-bold text-gray-700">¥{totalSpent.reimbursedTotal.toFixed(2)}</span>
                              </div>
                            )}
                        </div>
                    </div>
                </div>

                <div className="bg-gray-50 rounded-2xl p-4">
                    <h4 className="text-xs font-bold text-gray-700 mb-3 flex items-center">
                        <TrendingUp className="w-3 h-3 mr-2" />
                        近期趋势
                    </h4>
                    <div className="h-32">
                         {trendData.length > 0 ? (
                            <ResponsiveContainer width="100%" height="100%">
                                <BarChart data={trendData}>
                                    <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#e5e7eb" />
                                    <XAxis dataKey="date" axisLine={false} tickLine={false} tick={{fontSize: 10, fill: '#9CA3AF'}} interval="preserveStartEnd" />
                                    <Tooltip 
                                        cursor={{fill: 'rgba(0,0,0,0.02)'}}
                                        contentStyle={{ borderRadius: '8px', border: 'none', boxShadow: '0 4px 6px -1px rgba(0, 0, 0, 0.1)', fontSize: '12px' }}
                                    />
                                    <Bar dataKey="amount" fill="#3B82F6" radius={[4, 4, 0, 0]} barSize={20} />
                                </BarChart>
                            </ResponsiveContainer>
                         ) : (
                             <div className="h-full flex items-center justify-center text-gray-400 text-xs">暂无趋势数据</div>
                         )}
                    </div>
                </div>
            </div>

            {/* Transactions List */}
            <div>
                <h4 className="text-sm font-bold text-gray-900 dark:text-white mb-3">收支记录</h4>
                <div className="space-y-2">
                    {itemExpenses.length > 0 ? (
                        itemExpenses.map(expense => (
                            <div key={expense.id} className="flex items-center justify-between p-3 bg-gray-50 dark:bg-gray-700/30 hover:bg-gray-100 dark:hover:bg-gray-700/50 rounded-xl transition-colors border border-transparent hover:border-gray-200 dark:hover:border-gray-600">
                                <div className="flex items-center space-x-3">
                                    <div className={`p-1.5 rounded-lg ${expense.type === 'expense' ? 'bg-red-100 dark:bg-red-900/20 text-red-600 dark:text-red-400' : 'bg-green-100 dark:bg-green-900/20 text-green-600 dark:text-green-400'}`}>
                                        {expense.type === 'expense' ? <ArrowUpRight className="w-3.5 h-3.5" /> : <ArrowDownLeft className="w-3.5 h-3.5" />}
                                    </div>
                                    <div>
                                        <p className="text-xs font-bold text-gray-900 dark:text-white">{expense.description || '无备注'}</p>
                                        <p className="text-[10px] text-gray-400 dark:text-gray-500">
                                          {format(new Date(expense.expense_date), 'MM-dd HH:mm', { locale: zhCN })}
                                          {expense.type === 'expense' && expense.pending_reimbursement_status === 'reimbursed' && (
                                            <span className="ml-2 text-emerald-600 dark:text-emerald-400">
                                              报销¥{Math.max(0, Math.min(expense.pending_reimbursement_amount || 0, expense.amount)).toFixed(2)}
                                            </span>
                                          )}
                                        </p>
                                    </div>
                                </div>
                                <span className={`text-sm font-bold ${expense.type === 'expense' ? 'text-gray-900 dark:text-white' : 'text-green-600 dark:text-green-400'}`}>
                                    {expense.type === 'expense' ? '-' : '+'} {expense.amount.toFixed(2)}
                                </span>
                            </div>
                        ))
                    ) : (
                        <div className="text-center py-6 text-gray-400 text-xs bg-gray-50 dark:bg-gray-700/30 rounded-xl border border-dashed border-gray-200 dark:border-gray-700">
                            暂无相关记录
                        </div>
                    )}
                </div>
            </div>
        </div>
      </motion.div>
    </motion.div>
  )
}
