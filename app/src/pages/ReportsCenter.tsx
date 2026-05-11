import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useReportStore } from '../stores/reports'
import { motion, AnimatePresence } from 'framer-motion'
import PageTransition from '../components/PageTransition'
import { Calendar, ChevronRight, FileText, Sparkles, Trash2, Clock, ArrowRight, BarChart3 } from 'lucide-react'
import { format } from 'date-fns'
import { zhCN } from 'date-fns/locale'

export default function ReportsCenter() {
  const navigate = useNavigate()
  const { reports, deleteReport } = useReportStore()
  const [activeTab, setActiveTab] = useState<'year' | 'month' | 'custom'>('year')
  const [enableCompare, setEnableCompare] = useState(true)
  
  // Generator State
  const [selectedYear, setSelectedYear] = useState(new Date().getFullYear())
  const [selectedMonth, setSelectedMonth] = useState(new Date().getMonth() + 1)
  const [customStart, setCustomStart] = useState('')
  const [customEnd, setCustomEnd] = useState('')

  const handleGenerate = () => {
    let title = ''
    let period = ''
    let startStr = ''
    let endStr = ''

    if (activeTab === 'year') {
      title = `${selectedYear}年度财务报告`
      period = `${selectedYear}年`
      startStr = `${selectedYear}-01-01`
      endStr = `${selectedYear}-12-31`
    } else if (activeTab === 'month') {
      title = `${selectedYear}年${selectedMonth}月财务报告`
      period = `${selectedYear}年${selectedMonth}月`
      // Calculate start and end of month
      const start = new Date(selectedYear, selectedMonth - 1, 1)
      const end = new Date(selectedYear, selectedMonth, 0)
      startStr = format(start, 'yyyy-MM-dd')
      endStr = format(end, 'yyyy-MM-dd')
    } else {
      if (!customStart || !customEnd) {
        alert('请选择开始和结束日期')
        return
      }
      title = '自定义时段报告'
      period = `${customStart} 至 ${customEnd}`
      startStr = customStart
      endStr = customEnd
    }

    navigate('/report', { 
      state: { 
        type: activeTab,
        title,
        period,
        dateRange: { start: startStr, end: endStr },
        compare: enableCompare
      } 
    })
  }

  return (
    <PageTransition>
      <div className="min-h-screen bg-gray-50 dark:bg-gray-900 pb-20 pt-6 px-4">
        <div className="max-w-2xl mx-auto space-y-8">
          
          {/* Header */}
          <div className="flex items-center space-x-3">
            <div className="w-10 h-10 bg-gradient-to-br from-indigo-500 to-purple-600 rounded-xl flex items-center justify-center shadow-lg shadow-indigo-500/30">
              <Sparkles className="w-6 h-6 text-white" />
            </div>
            <div>
              <h1 className="text-2xl font-bold text-gray-900 dark:text-white">数据报告中心</h1>
              <p className="text-xs text-gray-500 dark:text-gray-400">生成、查看和管理您的财务洞察</p>
            </div>
          </div>

          {/* Generator Card */}
          <motion.div 
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            className="bg-white dark:bg-gray-800 rounded-3xl p-6 shadow-xl shadow-gray-200/50 dark:shadow-none border border-gray-100 dark:border-gray-700"
          >
            <div className="flex items-center justify-between mb-6">
              <h2 className="text-lg font-bold text-gray-900 dark:text-white flex items-center">
                <BarChart3 className="w-5 h-5 mr-2 text-indigo-500" />
                生成新报告
              </h2>
            </div>

            {/* Tabs */}
            <div className="flex p-1 bg-gray-100 dark:bg-gray-700 rounded-xl mb-6">
              {(['year', 'month', 'custom'] as const).map((tab) => (
                <button
                  key={tab}
                  onClick={() => setActiveTab(tab)}
                  className={`flex-1 py-2 text-sm font-medium rounded-lg transition-all ${
                    activeTab === tab 
                      ? 'bg-white dark:bg-gray-600 text-indigo-600 dark:text-white shadow-sm' 
                      : 'text-gray-500 dark:text-gray-400 hover:text-gray-700 dark:hover:text-gray-200'
                  }`}
                >
                  {tab === 'year' && '年度'}
                  {tab === 'month' && '月度'}
                  {tab === 'custom' && '自定义'}
                </button>
              ))}
            </div>

            {/* Controls */}
            <div className="space-y-4 mb-6">
              <AnimatePresence mode="wait">
                {activeTab === 'year' && (
                  <motion.div 
                    key="year"
                    initial={{ opacity: 0, x: -10 }}
                    animate={{ opacity: 1, x: 0 }}
                    exit={{ opacity: 0, x: 10 }}
                  >
                    <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">选择年份</label>
                    <select 
                      value={selectedYear}
                      onChange={(e) => setSelectedYear(Number(e.target.value))}
                      className="w-full px-4 py-3 rounded-xl bg-gray-50 dark:bg-gray-700 border-none focus:ring-2 focus:ring-indigo-500 dark:text-white"
                    >
                      {Array.from({ length: 5 }, (_, i) => new Date().getFullYear() - i).map(year => (
                        <option key={year} value={year}>{year}年</option>
                      ))}
                    </select>
                  </motion.div>
                )}

                {activeTab === 'month' && (
                  <motion.div 
                    key="month"
                    initial={{ opacity: 0, x: -10 }}
                    animate={{ opacity: 1, x: 0 }}
                    exit={{ opacity: 0, x: 10 }}
                    className="grid grid-cols-2 gap-4"
                  >
                    <div>
                      <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">年份</label>
                      <select 
                        value={selectedYear}
                        onChange={(e) => setSelectedYear(Number(e.target.value))}
                        className="w-full px-4 py-3 rounded-xl bg-gray-50 dark:bg-gray-700 border-none focus:ring-2 focus:ring-indigo-500 dark:text-white"
                      >
                        {Array.from({ length: 5 }, (_, i) => new Date().getFullYear() - i).map(year => (
                          <option key={year} value={year}>{year}年</option>
                        ))}
                      </select>
                    </div>
                    <div>
                      <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">月份</label>
                      <select 
                        value={selectedMonth}
                        onChange={(e) => setSelectedMonth(Number(e.target.value))}
                        className="w-full px-4 py-3 rounded-xl bg-gray-50 dark:bg-gray-700 border-none focus:ring-2 focus:ring-indigo-500 dark:text-white"
                      >
                        {Array.from({ length: 12 }, (_, i) => i + 1).map(month => (
                          <option key={month} value={month}>{month}月</option>
                        ))}
                      </select>
                    </div>
                  </motion.div>
                )}

                {activeTab === 'custom' && (
                  <motion.div 
                    key="custom"
                    initial={{ opacity: 0, x: -10 }}
                    animate={{ opacity: 1, x: 0 }}
                    exit={{ opacity: 0, x: 10 }}
                    className="space-y-4"
                  >
                    <div>
                      <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">开始日期</label>
                      <input 
                        type="date" 
                        value={customStart}
                        onChange={(e) => setCustomStart(e.target.value)}
                        className="w-full px-4 py-3 rounded-xl bg-gray-50 dark:bg-gray-700 border-none focus:ring-2 focus:ring-indigo-500 dark:text-white"
                      />
                    </div>
                    <div>
                      <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-2">结束日期</label>
                      <input 
                        type="date" 
                        value={customEnd}
                        onChange={(e) => setCustomEnd(e.target.value)}
                        className="w-full px-4 py-3 rounded-xl bg-gray-50 dark:bg-gray-700 border-none focus:ring-2 focus:ring-indigo-500 dark:text-white"
                      />
                    </div>
                  </motion.div>
                )}
              </AnimatePresence>
            </div>

            <button
              onClick={handleGenerate}
              className="w-full bg-gray-900 dark:bg-indigo-600 text-white py-3 rounded-xl font-bold text-lg shadow-lg hover:bg-gray-800 dark:hover:bg-indigo-700 transition-all flex items-center justify-center group"
            >
              <span>开始生成</span>
              <ArrowRight className="w-5 h-5 ml-2 group-hover:translate-x-1 transition-transform" />
            </button>

            <div className="mt-5 flex items-center justify-between rounded-xl bg-gray-50 dark:bg-gray-700 px-4 py-3">
              <div>
                <div className="text-sm font-semibold text-gray-900 dark:text-white">对比上期</div>
                <div className="text-xs text-gray-500 dark:text-gray-300">自动生成本期 vs 上期变化</div>
              </div>
              <button
                type="button"
                onClick={() => setEnableCompare(v => !v)}
                className={`relative inline-flex h-7 w-12 items-center rounded-full transition-colors ${enableCompare ? 'bg-indigo-600' : 'bg-gray-300 dark:bg-gray-600'}`}
                aria-pressed={enableCompare}
              >
                <span
                  className={`inline-block h-5 w-5 transform rounded-full bg-white transition-transform ${enableCompare ? 'translate-x-6' : 'translate-x-1'}`}
                />
              </button>
            </div>
          </motion.div>

          {/* History Section */}
          <div>
            <div className="flex items-center justify-between mb-4 px-2">
              <h2 className="text-lg font-bold text-gray-900 dark:text-white flex items-center">
                <Clock className="w-5 h-5 mr-2 text-indigo-500" />
                历史报告
              </h2>
            </div>

            {reports.length === 0 ? (
              <div className="text-center py-12 bg-white dark:bg-gray-800 rounded-3xl border border-dashed border-gray-200 dark:border-gray-700">
                <FileText className="w-12 h-12 mx-auto mb-3 text-gray-300" />
                <p className="text-gray-400 text-sm">暂无保存的报告</p>
              </div>
            ) : (
              <div className="space-y-3">
                {reports.map((report) => (
                  <motion.div
                    key={report.id}
                    layout
                    initial={{ opacity: 0, y: 10 }}
                    animate={{ opacity: 1, y: 0 }}
                    className="bg-white dark:bg-gray-800 p-4 rounded-2xl shadow-sm border border-gray-100 dark:border-gray-700 relative overflow-hidden group cursor-pointer hover:shadow-md transition-all"
                    onClick={() => navigate('/report', { state: { reportId: report.id } })}
                  >
                    <div className="flex items-center justify-between">
                      <div className="flex items-center space-x-4">
                        <div className="w-12 h-12 rounded-full bg-indigo-50 dark:bg-indigo-900/30 flex items-center justify-center text-indigo-600 dark:text-indigo-400 font-bold text-xs shadow-inner">
                          {report.period.length > 5 ? '报告' : report.period}
                        </div>
                        <div>
                          <h3 className="font-bold text-gray-900 dark:text-white">{report.title}</h3>
                          <div className="flex items-center text-xs text-gray-500 mt-1">
                            <Calendar className="w-3 h-3 mr-1" />
                            {format(new Date(report.generatedAt), 'yyyy年MM月dd日 HH:mm', { locale: zhCN })}
                          </div>
                        </div>
                      </div>
                      <ChevronRight className="w-5 h-5 text-gray-300 group-hover:text-indigo-500 transition-colors" />
                    </div>

                    <button
                      onClick={(e) => {
                        e.stopPropagation()
                        if (confirm('确定要删除这份报告吗？')) {
                          deleteReport(report.id)
                        }
                      }}
                      className="absolute top-4 right-12 p-2 text-gray-400 hover:text-red-500 transition-colors opacity-0 group-hover:opacity-100"
                    >
                      <Trash2 className="w-4 h-4" />
                    </button>
                  </motion.div>
                ))}
              </div>
            )}
          </div>

        </div>
      </div>
    </PageTransition>
  )
}
