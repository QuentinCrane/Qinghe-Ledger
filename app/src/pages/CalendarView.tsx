import { useState, useMemo } from 'react'
import { createPortal } from 'react-dom'
import { useExpenseStore } from '../stores/expenses'
import type { Expense } from '../stores/expenses'
import { 
  format, 
  startOfMonth, 
  endOfMonth, 
  startOfWeek, 
  endOfWeek, 
  eachDayOfInterval, 
  addMonths, 
  subMonths, 
  addWeeks, 
  subWeeks, 
  addYears, 
  subYears, 
  isSameMonth, 
  isToday, 
  parseISO,
  startOfYear,
  endOfYear,
  eachMonthOfInterval
} from 'date-fns'
import { zhCN } from 'date-fns/locale'
import { ChevronLeft, ChevronRight, X } from 'lucide-react'
import { motion, AnimatePresence } from 'framer-motion'
import { useWalletStore } from '../stores/wallets'
import { useBudgetStore } from '../stores/budgets'

type ViewType = 'week' | 'month' | 'year'

export default function CalendarView() {
  const { expenses } = useExpenseStore()
  const { wallets } = useWalletStore()
  const { budgetItems } = useBudgetStore()
  const [currentDate, setCurrentDate] = useState(new Date())
  const [view, setView] = useState<ViewType>('month')
  const [selectedDay, setSelectedDay] = useState<string | null>(null)

  // Helper to get wallet name
  const getWalletName = (id: string) => {
    return wallets.find(w => w.id === id)?.name || '未知钱包'
  }

  // Helper to get category name
  const getCategoryName = (id: string | null) => {
    if (!id) return '一般'
    return budgetItems.find(b => b.id === id)?.name || '其他'
  }

  const getReimbursedAmount = (expense: Expense) => {
    if (expense.type !== 'expense') return 0
    if (expense.pending_reimbursement_status !== 'reimbursed') return 0
    return Math.max(0, Math.min(expense.pending_reimbursement_amount || 0, expense.amount))
  }

  const getDayRecords = (dateKey: string) => {
    const tx = expenses
      .filter(e => format(parseISO(e.expense_date), 'yyyy-MM-dd') === dateKey)
      .map(e => ({ kind: 'transaction' as const, expense: e, time: e.expense_date }))

    const reimbursement = expenses
      .filter(e => e.pending_reimbursement_status === 'reimbursed' && e.reimbursed_at && format(parseISO(e.reimbursed_at), 'yyyy-MM-dd') === dateKey)
      .map(e => ({ kind: 'reimbursement' as const, expense: e, time: e.reimbursed_at as string }))

    return [...tx, ...reimbursement].sort((a, b) => new Date(b.time).getTime() - new Date(a.time).getTime())
  }

  // 计算每一天的收支总额
  const dailyStats = useMemo(() => {
    const map = new Map<string, { income: number; expense: number; reimbursement: number }>()
    expenses.forEach(expense => {
      const date = format(parseISO(expense.expense_date), 'yyyy-MM-dd')
      const current = map.get(date) || { income: 0, expense: 0, reimbursement: 0 }
      if (expense.type === 'income') {
        current.income += expense.amount
      } else {
        current.expense += expense.amount
      }
      map.set(date, current)

      if (expense.pending_reimbursement_status === 'reimbursed' && expense.reimbursed_at) {
        const reimbursedDate = format(parseISO(expense.reimbursed_at), 'yyyy-MM-dd')
        const current2 = map.get(reimbursedDate) || { income: 0, expense: 0, reimbursement: 0 }
        current2.reimbursement += Math.max(0, Math.min(expense.pending_reimbursement_amount || 0, expense.amount))
        map.set(reimbursedDate, current2)
      }
    })
    return map
  }, [expenses])

  // 计算每月的收支总额（用于年视图）
  const monthlyStats = useMemo(() => {
    const map = new Map<string, { income: number; expense: number; reimbursement: number }>()
    expenses.forEach(expense => {
      const date = format(parseISO(expense.expense_date), 'yyyy-MM')
      const current = map.get(date) || { income: 0, expense: 0, reimbursement: 0 }
      if (expense.type === 'income') {
        current.income += expense.amount
      } else {
        current.expense += expense.amount
      }
      map.set(date, current)

      if (expense.pending_reimbursement_status === 'reimbursed' && expense.reimbursed_at) {
        const reimbursedMonth = format(parseISO(expense.reimbursed_at), 'yyyy-MM')
        const current2 = map.get(reimbursedMonth) || { income: 0, expense: 0, reimbursement: 0 }
        current2.reimbursement += Math.max(0, Math.min(expense.pending_reimbursement_amount || 0, expense.amount))
        map.set(reimbursedMonth, current2)
      }
    })
    return map
  }, [expenses])

  const navigate = (direction: 'prev' | 'next') => {
    if (view === 'week') {
      setCurrentDate(d => direction === 'prev' ? subWeeks(d, 1) : addWeeks(d, 1))
    } else if (view === 'month') {
      setCurrentDate(d => direction === 'prev' ? subMonths(d, 1) : addMonths(d, 1))
    } else {
      setCurrentDate(d => direction === 'prev' ? subYears(d, 1) : addYears(d, 1))
    }
  }

  const getDaysToRender = () => {
    if (view === 'week') {
      const start = startOfWeek(currentDate, { weekStartsOn: 1 }) // 周一为一周开始
      const end = endOfWeek(currentDate, { weekStartsOn: 1 })
      return eachDayOfInterval({ start, end })
    } else if (view === 'month') {
      const start = startOfWeek(startOfMonth(currentDate), { weekStartsOn: 1 })
      const end = endOfWeek(endOfMonth(currentDate), { weekStartsOn: 1 })
      return eachDayOfInterval({ start, end })
    }
    return []
  }

  const getMonthsToRender = () => {
    const start = startOfYear(currentDate)
    const end = endOfYear(currentDate)
    return eachMonthOfInterval({ start, end })
  }

  const renderHeader = () => {
    let title = ''
    if (view === 'week') {
      const start = startOfWeek(currentDate, { weekStartsOn: 1 })
      const end = endOfWeek(currentDate, { weekStartsOn: 1 })
      title = `${format(start, 'yyyy年MM月dd日', { locale: zhCN })} - ${format(end, 'MM月dd日', { locale: zhCN })}`
    } else if (view === 'month') {
      title = format(currentDate, 'yyyy年MM月', { locale: zhCN })
    } else {
      title = format(currentDate, 'yyyy年', { locale: zhCN })
    }

    return (
      <div className="flex items-center justify-between mb-6">
        <div className="flex items-center space-x-4">
          <h2 className="text-xl font-bold text-gray-900">{title}</h2>
          <div className="flex bg-gray-100 rounded-lg p-1">
            {(['week', 'month', 'year'] as const).map((v) => (
              <button
                key={v}
                onClick={() => setView(v)}
                className={`px-3 py-1 text-sm rounded-md transition-colors ${
                  view === v
                    ? 'bg-white text-gray-900 shadow-sm'
                    : 'text-gray-500 hover:text-gray-700'
                }`}
              >
                {{ week: '周', month: '月', year: '年' }[v]}
              </button>
            ))}
          </div>
        </div>
        <div className="flex space-x-2">
          <button
            onClick={() => navigate('prev')}
            className="p-2 hover:bg-gray-100 rounded-full text-gray-600"
          >
            <ChevronLeft className="h-5 w-5" />
          </button>
          <button
            onClick={() => setCurrentDate(new Date())}
            className="px-3 py-1 text-sm text-green-600 hover:bg-green-50 rounded-md"
          >
            今天
          </button>
          <button
            onClick={() => navigate('next')}
            className="p-2 hover:bg-gray-100 rounded-full text-gray-600"
          >
            <ChevronRight className="h-5 w-5" />
          </button>
        </div>
      </div>
    )
  }

  const renderMonthView = () => {
    const days = getDaysToRender()
    const weekDays = ['一', '二', '三', '四', '五', '六', '日']

    return (
      <div className="bg-white dark:bg-gray-800 rounded-xl shadow-sm border border-gray-200 dark:border-gray-700 overflow-hidden">
        <div className="grid grid-cols-7 border-b border-gray-200 dark:border-gray-700 bg-gray-50 dark:bg-gray-900">
          {weekDays.map(day => (
            <div key={day} className="py-3 text-center text-sm font-medium text-gray-500 dark:text-gray-400">
              周{day}
            </div>
          ))}
        </div>
        <div className="grid grid-cols-7 divide-x divide-y divide-gray-200 dark:divide-gray-700 dark:bg-gray-700 bg-gray-100">
          {days.map((day, idx) => {
            const dateKey = format(day, 'yyyy-MM-dd')
            const stats = dailyStats.get(dateKey) || { income: 0, expense: 0, reimbursement: 0 }
            const isCurrentMonth = isSameMonth(day, currentDate)
            
            return (
              <motion.div
                layoutId={`day-cell-${dateKey}`}
                key={dateKey}
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                whileHover={{ backgroundColor: isCurrentMonth ? '#F9FAFB' : '#F3F4F6' }}
                whileTap={{ scale: 0.98 }}
                onClick={() => setSelectedDay(dateKey)}
                transition={{ delay: idx * 0.01 }}
                className={`min-h-[100px] p-2 ${
                  isCurrentMonth ? 'bg-white dark:bg-gray-800' : 'bg-gray-50/50 dark:bg-gray-900/50'
                } ${isToday(day) ? 'bg-green-50 dark:bg-green-900/20' : ''} transition-colors cursor-pointer group relative overflow-hidden will-change-transform`}
              >
                <div className="flex justify-between items-start relative z-10">
                  <motion.span 
                    layoutId={`day-number-${dateKey}`}
                    className={`text-sm font-medium ${
                    isToday(day) 
                      ? 'bg-green-500 text-white w-6 h-6 rounded-full flex items-center justify-center' 
                      : isCurrentMonth ? 'text-gray-700 dark:text-gray-200' : 'text-gray-400 dark:text-gray-600'
                  }`}>
                    {format(day, 'd')}
                  </motion.span>
                  <div className="flex flex-col items-end gap-1">
                    {stats.income > 0 && (
                      <span className="text-[10px] font-semibold text-green-600 bg-green-50 px-1 py-0.5 rounded">
                        +¥{stats.income.toLocaleString()}
                      </span>
                    )}
                    {stats.expense > 0 && (
                      <span className="text-[10px] font-semibold text-red-500 bg-red-50 px-1 py-0.5 rounded">
                        -¥{stats.expense.toLocaleString()}
                      </span>
                    )}
                    {stats.reimbursement > 0 && (
                      <span className="text-[10px] font-semibold text-emerald-600 bg-emerald-50 px-1 py-0.5 rounded">
                        报销+¥{stats.reimbursement.toLocaleString()}
                      </span>
                    )}
                  </div>
                </div>
                <div className="mt-2 space-y-1 relative z-10">
                  {/* 这里可以显示前几条支出的简略信息 */}
                  {getDayRecords(dateKey)
                    .slice(0, 2)
                    .map((record, i) => (
                      <div
                        key={`${record.kind}-${record.expense.id}-${i}`}
                        className={`text-xs truncate pl-1 border-l-2 ${
                          record.kind === 'reimbursement'
                            ? 'border-emerald-500 text-emerald-600'
                            : record.expense.type === 'income'
                              ? 'border-green-500 text-green-600'
                              : 'border-red-200 text-gray-500'
                        }`}
                      >
                        {record.kind === 'reimbursement' ? `报销到账：${record.expense.description}` : record.expense.description}
                      </div>
                    ))}
                  {getDayRecords(dateKey).length > 2 && (
                    <div className="text-xs text-gray-400 pl-1">...</div>
                  )}
                </div>
                
                {/* Background Hover Effect */}
                <motion.div
                    className="absolute inset-0 bg-gray-100 opacity-0 group-hover:opacity-50 transition-opacity pointer-events-none"
                />
              </motion.div>
            )
          })}
        </div>
      </div>
    )
  }

  const renderWeekView = () => {
    const days = getDaysToRender()
    const weekDays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日']

    return (
      <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-7 gap-4">
        {days.map((day, idx) => {
          const dateKey = format(day, 'yyyy-MM-dd')
          const dayRecords = getDayRecords(dateKey)
          const stats = dailyStats.get(dateKey) || { income: 0, expense: 0, reimbursement: 0 }

          return (
            <motion.div
              key={dateKey}
              initial={{ y: 20, opacity: 0 }}
              animate={{ y: 0, opacity: 1 }}
              whileHover={{ y: -5, boxShadow: "0 10px 15px -3px rgba(0, 0, 0, 0.1), 0 4px 6px -2px rgba(0, 0, 0, 0.05)" }}
              transition={{ delay: idx * 0.05, type: "spring", stiffness: 300, damping: 30 }}
              className={`bg-white rounded-xl shadow-sm border ${
                isToday(day) ? 'border-green-500 ring-1 ring-green-500' : 'border-gray-200'
              } p-4 flex flex-col h-full min-h-[250px] lg:min-h-[400px] transition-colors will-change-transform`}
            >
              <div className="text-center mb-4 pb-4 border-b border-gray-100">
                <div className="text-sm text-gray-500 mb-1">{weekDays[idx]}</div>
                <div className={`text-2xl font-bold ${isToday(day) ? 'text-green-600' : 'text-gray-900'}`}>
                  {format(day, 'd')}
                </div>
                <div className="flex flex-col items-center gap-1 mt-2">
                  {stats.income > 0 && (
                    <div className="text-sm font-semibold text-green-600">
                      +¥{stats.income.toLocaleString()}
                    </div>
                  )}
                  {stats.expense > 0 && (
                    <div className="text-sm font-semibold text-red-600">
                      -¥{stats.expense.toLocaleString()}
                    </div>
                  )}
                  {stats.reimbursement > 0 && (
                    <div className="text-sm font-semibold text-emerald-600">
                      报销+¥{stats.reimbursement.toLocaleString()}
                    </div>
                  )}
                </div>
              </div>
              
              <div className="flex-1 overflow-y-auto space-y-3 custom-scrollbar">
                {dayRecords.length > 0 ? (
                  dayRecords.map(record => (
                    <div key={`${record.kind}-${record.expense.id}-${record.time}`} className="bg-gray-50 p-2 rounded-lg text-sm">
                      <div className="flex justify-between items-start">
                        <span className="text-gray-700 font-medium truncate flex-1 mr-2">
                          {record.kind === 'reimbursement' ? `报销到账：${record.expense.description}` : record.expense.description}
                        </span>
                        <span
                          className={`${
                            record.kind === 'reimbursement'
                              ? 'text-emerald-600'
                              : record.expense.type === 'income'
                                ? 'text-green-600'
                                : 'text-red-600'
                          } font-medium whitespace-nowrap`}
                        >
                          {record.kind === 'reimbursement'
                            ? `+¥${getReimbursedAmount(record.expense)}`
                            : `${record.expense.type === 'income' ? '+' : '-'}¥${record.expense.amount}`}
                        </span>
                      </div>
                    </div>
                  ))
                ) : (
                  <div className="h-full flex items-center justify-center text-gray-400 text-sm">
                    无记录
                  </div>
                )}
              </div>
            </motion.div>
          )
        })}
      </div>
    )
  }

  const renderYearView = () => {
    const months = getMonthsToRender()

    return (
      <div className="grid grid-cols-3 md:grid-cols-4 gap-4">
        {months.map((month, idx) => {
          const monthKey = format(month, 'yyyy-MM')
          const stats = monthlyStats.get(monthKey) || { income: 0, expense: 0, reimbursement: 0 }
          const isCurrentMonth = isSameMonth(month, new Date())

          return (
            <motion.div
              key={monthKey}
              initial={{ scale: 0.9, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              whileHover={{ scale: 1.05, boxShadow: "0 10px 15px -3px rgba(0, 0, 0, 0.1), 0 4px 6px -2px rgba(0, 0, 0, 0.05)" }}
              whileTap={{ scale: 0.95 }}
              transition={{ delay: idx * 0.05, type: "spring", stiffness: 300, damping: 30 }}
              onClick={() => {
                setCurrentDate(month)
                setView('month')
              }}
              className={`bg-white rounded-xl shadow-sm border ${
                isCurrentMonth ? 'border-green-500 ring-1 ring-green-500' : 'border-gray-200'
              } p-6 cursor-pointer hover:shadow-md transition-all will-change-transform`}
            >
              <div className="flex justify-between items-center mb-4">
                <span className="text-lg font-medium text-gray-900">
                  {format(month, 'M月')}
                </span>
                {isCurrentMonth && (
                  <span className="text-xs bg-green-100 text-green-700 px-2 py-1 rounded-full">
                    本月
                  </span>
                )}
              </div>
              <div className="space-y-2">
                <div className="flex justify-between items-center">
                  <span className="text-xs text-gray-500">收入</span>
                  <span className={`text-sm font-bold ${stats.income > 0 ? 'text-green-600' : 'text-gray-300'}`}>
                    +¥{stats.income.toLocaleString()}
                  </span>
                </div>
                <div className="flex justify-between items-center">
                  <span className="text-xs text-gray-500">支出</span>
                  <span className={`text-sm font-bold ${stats.expense > 0 ? 'text-red-600' : 'text-gray-300'}`}>
                    -¥{stats.expense.toLocaleString()}
                  </span>
                </div>
                {stats.reimbursement > 0 && (
                  <div className="flex justify-between items-center">
                    <span className="text-xs text-gray-500">报销</span>
                    <span className="text-sm font-bold text-emerald-600">
                      +¥{stats.reimbursement.toLocaleString()}
                    </span>
                  </div>
                )}
                <div className="pt-2 mt-2 border-t border-gray-100 flex justify-between items-center">
                  <span className="text-xs text-gray-500">结余</span>
                  <span className={`text-sm font-bold ${(stats.income - stats.expense) >= 0 ? 'text-gray-900' : 'text-red-600'}`}>
                    ¥{(stats.income - stats.expense).toLocaleString()}
                  </span>
                </div>
              </div>
            </motion.div>
          )
        })}
      </div>
    )
  }

  return (
    <div className="max-w-6xl mx-auto">
      {renderHeader()}
      <div className="mt-6">
        {view === 'month' && renderMonthView()}
        {view === 'week' && renderWeekView()}
        {view === 'year' && renderYearView()}
      </div>

      {/* Day Detail Modal */}
      {createPortal(
        <AnimatePresence>
          {selectedDay && (
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4 sm:p-6">
              <motion.div
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                onClick={() => setSelectedDay(null)}
                className="fixed inset-0 bg-black/40 backdrop-blur-sm"
              />
              
              <motion.div
                layoutId={`day-cell-${selectedDay}`}
                className="w-full max-w-lg bg-white dark:bg-gray-800 rounded-2xl shadow-2xl overflow-hidden relative z-10 max-h-[80vh] flex flex-col will-change-transform"
              >
                <div className="p-6 bg-gray-50 dark:bg-gray-900 border-b border-gray-100 dark:border-gray-700 flex justify-between items-center sticky top-0 z-20">
                  <div>
                     <div className="flex items-center space-x-2">
                        <motion.span 
                            layoutId={`day-number-${selectedDay}`}
                            className={`text-2xl font-bold ${
                                isToday(parseISO(selectedDay)) ? 'text-green-600' : 'text-gray-900 dark:text-white'
                            }`}
                        >
                            {format(parseISO(selectedDay), 'd')}日
                        </motion.span>
                        <span className="text-gray-500 dark:text-gray-400 text-sm">{format(parseISO(selectedDay), 'yyyy年M月')}</span>
                     </div>
                     <div className="flex space-x-3 mt-1 text-xs sm:text-sm">
                        <span className="text-green-600 font-medium">
                            收入: +¥{(dailyStats.get(selectedDay)?.income || 0).toLocaleString()}
                        </span>
                        <span className="text-red-600 font-medium">
                            支出: -¥{(dailyStats.get(selectedDay)?.expense || 0).toLocaleString()}
                        </span>
                        <span className="text-emerald-600 font-medium">
                            报销: +¥{(dailyStats.get(selectedDay)?.reimbursement || 0).toLocaleString()}
                        </span>
                     </div>
                  </div>
                  <button 
                    onClick={() => setSelectedDay(null)}
                    className="p-2 bg-white dark:bg-gray-800 rounded-full hover:bg-gray-100 dark:hover:bg-gray-700 transition-colors shadow-sm"
                  >
                    <X className="w-5 h-5 text-gray-500 dark:text-gray-400" />
                  </button>
                </div>

                <div className="p-4 overflow-y-auto flex-1 custom-scrollbar space-y-3">
                    {getDayRecords(selectedDay).length > 0 ? (
                        getDayRecords(selectedDay).map((record, index) => (
                            <motion.div 
                                key={`${record.kind}-${record.expense.id}-${record.time}`}
                                initial={{ opacity: 0, y: 10 }}
                                animate={{ opacity: 1, y: 0 }}
                                transition={{ delay: index * 0.05 }}
                                className="bg-white dark:bg-gray-700/30 p-4 rounded-xl border border-gray-100 dark:border-gray-700 shadow-sm flex justify-between items-center will-change-transform"
                            >
                                <div>
                                    <div className="font-medium text-gray-900 dark:text-white">
                                      {record.kind === 'reimbursement' ? `报销到账：${record.expense.description}` : (record.expense.description || getCategoryName(record.expense.budget_item_id))}
                                    </div>
                                    <div className="flex items-center mt-1 space-x-2 text-xs text-gray-500 dark:text-gray-400">
                                        <span className="bg-gray-100 dark:bg-gray-600 px-1.5 py-0.5 rounded">
                                          {getWalletName(
                                            record.kind === 'reimbursement'
                                              ? (record.expense.reimburse_wallet_id || record.expense.wallet_id)
                                              : record.expense.wallet_id
                                          )}
                                        </span>
                                        <span>{format(parseISO(record.time), 'HH:mm')}</span>
                                    </div>
                                </div>
                                <div
                                  className={`font-bold ${
                                    record.kind === 'reimbursement'
                                      ? 'text-emerald-600 dark:text-emerald-400'
                                      : record.expense.type === 'income'
                                        ? 'text-green-600 dark:text-green-400'
                                        : 'text-gray-900 dark:text-white'
                                  }`}
                                >
                                    {record.kind === 'reimbursement'
                                      ? `+¥${getReimbursedAmount(record.expense).toFixed(2)}`
                                      : `${record.expense.type === 'income' ? '+' : '-'}¥${record.expense.amount.toFixed(2)}`}
                                </div>
                            </motion.div>
                        ))
                    ) : (
                        <div className="text-center py-10 text-gray-400">
                            <p>今日无收支记录</p>
                        </div>
                    )}
                </div>
              </motion.div>
            </div>
          )}
        </AnimatePresence>,
        document.body
      )}
    </div>
  )
}
