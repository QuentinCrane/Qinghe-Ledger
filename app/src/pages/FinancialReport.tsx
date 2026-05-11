import { useState, useMemo, useEffect, useRef } from 'react'
import { motion, AnimatePresence } from 'framer-motion'
import { useNavigate, useLocation } from 'react-router-dom'
import { useExpenseStore } from '../stores/expenses'
import { useWalletStore } from '../stores/wallets'
import { useGoalStore } from '../stores/goals'
import { useBudgetStore } from '../stores/budgets'
import { useReportStore, Report } from '../stores/reports'
import CircularProgress from '../components/CircularProgress'
import { X, Award, Calendar, PieChart, Wallet, Save, ArrowRight, Clock, Activity, TrendingUp, BarChart as BarChartIcon, AlertTriangle, ArrowUpRight, Sparkles, Download, Share2 } from 'lucide-react'
import confetti from 'canvas-confetti'
import { Capacitor } from '@capacitor/core'
import { isWithinInterval, parseISO, format, getHours, differenceInCalendarDays, subDays, subMonths, startOfMonth, endOfMonth } from 'date-fns'
import { zhCN } from 'date-fns/locale'
import { AreaChart, Area, XAxis, YAxis, Tooltip as RechartsTooltip, ResponsiveContainer, BarChart, Bar, Cell, PieChart as RechartsPieChart, Pie, ComposedChart, Line, CartesianGrid, RadarChart, PolarGrid, PolarAngleAxis, Radar, LabelList, Legend } from 'recharts'
import { Filesystem, Directory } from '@capacitor/filesystem'
import { Share } from '@capacitor/share'
import { toPng } from 'html-to-image'

interface ReportState {
  reportId?: string
  type?: 'year' | 'month' | 'custom'
  title?: string
  period?: string
  dateRange?: {
    start: string
    end: string
  }
  compare?: boolean
}

export default function FinancialReport() {
  const navigate = useNavigate()
  const location = useLocation()
  const state = location.state as ReportState
  const { expenses } = useExpenseStore()
  const { budgetItems } = useBudgetStore()
  const { wallets } = useWalletStore()
  const { goals } = useGoalStore()
  const { addReport, reports } = useReportStore()
  const [step, setStep] = useState(0)
  const [isSaved, setIsSaved] = useState(false)
  const [autoPlay, setAutoPlay] = useState(true)
  const [exportOpen, setExportOpen] = useState(false)
  const [exportBusy, setExportBusy] = useState(false)
  const [exportError, setExportError] = useState<string | null>(null)
  const [viewportWidth, setViewportWidth] = useState(() => (typeof window !== 'undefined' ? window.innerWidth : 1024))
  const posterRef = useRef<HTMLDivElement | null>(null)

  // 1. Determine Data Source
  // If reportId is present, we load from store.
  // Otherwise, we generate on the fly using params from state.
  const savedReport = useMemo(() => 
    state?.reportId ? reports.find(r => r.id === state.reportId) : null
  , [state?.reportId, reports])

  useEffect(() => {
    if (savedReport) {
      setIsSaved(true)
    }
  }, [savedReport])

  // 2. Calculate Stats
  const stats: any = useMemo(() => {
    if (savedReport) return savedReport.stats

    // If generating new report, filter expenses based on date range
    let filteredExpenses = expenses
    const getReimbursedAmount = (e: any) => Math.max(0, Math.min(e?.pending_reimbursement_amount || 0, e?.amount || 0))
    if (state?.dateRange) {
      filteredExpenses = expenses.filter(e => {
        const date = parseISO(e.expense_date)
        return isWithinInterval(date, {
          start: parseISO(state.dateRange!.start),
          end: parseISO(state.dateRange!.end)
        })
      })
    } else {
      // Default fallback (shouldn't happen if accessed correctly)
      // Maybe default to current year if no params
      const currentYear = new Date().getFullYear()
      filteredExpenses = expenses.filter(e => 
        e.expense_date.startsWith(currentYear.toString())
      )
    }

    const totalSpent = filteredExpenses
      .filter(e => e.type === 'expense')
      .reduce((sum, e) => sum + e.amount, 0)

    const reimbursementTotal = (() => {
      if (state?.dateRange) {
        const start = parseISO(state.dateRange.start)
        const end = parseISO(state.dateRange.end)
        return expenses
          .filter(e => e.pending_reimbursement_status === 'reimbursed' && e.reimbursed_at)
          .filter(e => isWithinInterval(parseISO(e.reimbursed_at!), { start, end }))
          .reduce((sum, e) => sum + getReimbursedAmount(e), 0)
      }
      const currentYear = new Date().getFullYear()
      return expenses
        .filter(e => e.pending_reimbursement_status === 'reimbursed' && e.reimbursed_at)
        .filter(e => e.reimbursed_at!.startsWith(currentYear.toString()))
        .reduce((sum, e) => sum + getReimbursedAmount(e), 0)
    })()

    const totalIncome = filteredExpenses
      .filter(e => e.type === 'income')
      .reduce((sum, e) => sum + e.amount, 0) + reimbursementTotal

    const transactionCount = filteredExpenses.length
    
    // Top Category
    const catMap: Record<string, number> = {}
    filteredExpenses.filter(e => e.type === 'expense').forEach(e => {
       let cat = e.category
       if (!cat && e.budget_item_id) {
         const item = budgetItems.find(i => i.id === e.budget_item_id)
         if (item) cat = item.name
       }
       cat = cat || '其他'
       catMap[cat] = (catMap[cat] || 0) + e.amount
    })
    const topCategory = Object.entries(catMap).sort((a, b) => b[1] - a[1])[0] || ['无', 0] as [string, number]

    // Peak Day
    const dayMap: Record<string, number> = {}
    filteredExpenses.filter(e => e.type === 'expense').forEach(e => {
        const date = e.expense_date.split('T')[0]
        dayMap[date] = (dayMap[date] || 0) + e.amount
    })
    const peakDay = Object.entries(dayMap).sort((a, b) => b[1] - a[1])[0] as [string, number] | undefined

          // Spending Trend (Daily)
          const trendData = Object.entries(dayMap)
            .sort((a, b) => a[0].localeCompare(b[0]))
            .map(([date, amount]) => ({
              date: format(parseISO(date), 'MM-dd'),
              amount
            }))

    // Hourly Activity
    const hourMap: Record<number, number> = {}
    filteredExpenses.filter(e => e.type === 'expense').forEach(e => {
       const hour = getHours(parseISO(e.created_at || e.expense_date))
       hourMap[hour] = (hourMap[hour] || 0) + 1
    })
    const peakHour = Object.entries(hourMap).sort((a, b) => b[1] - a[1])[0]
    const peakHourStr = peakHour ? `${peakHour[0]}:00 - ${parseInt(peakHour[0])+1}:00` : '未知'

    // Category Distribution (Amount)
    const categoryData = Object.entries(catMap)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5)
      .map(([name, value], index) => ({
        name,
        value,
        color: ['#FBBF24', '#34D399', '#60A5FA', '#F472B6', '#A78BFA'][index % 5]
      }))

    // Category Frequency (Count)
    const catCountMap: Record<string, number> = {}
    filteredExpenses.filter(e => e.type === 'expense').forEach(e => {
       let cat = e.category
       if (!cat && e.budget_item_id) {
         const item = budgetItems.find(i => i.id === e.budget_item_id)
         if (item) cat = item.name
       }
       cat = cat || '其他'
       catCountMap[cat] = (catCountMap[cat] || 0) + 1
    })
    const categoryCountData = Object.entries(catCountMap)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5)
      .map(([name, count], index) => ({ name, count, color: ['#FBBF24', '#34D399', '#60A5FA', '#F472B6', '#A78BFA'][index % 5] }))

    // Daily heatmap grid (last 8 weeks)
    const dayAmountMap: Record<string, number> = {}
    filteredExpenses.filter(e => e.type === 'expense').forEach(e => {
      const d = e.expense_date.split('T')[0]
      dayAmountMap[d] = (dayAmountMap[d] || 0) + e.amount
    })
    let heatmapGrid: { date: string; intensity: number }[] = []
    let heatmapLabel = '最近8周每日支出热度'
    if (state?.type === 'month') {
      const src = state?.dateRange ? parseISO(state.dateRange.start) : new Date()
      const mStart = new Date(src.getFullYear(), src.getMonth(), 1)
      const mEnd = new Date(src.getFullYear(), src.getMonth() + 1, 0)
      const days: { date: string; value: number }[] = []
      for (let d = new Date(mStart); d <= mEnd; d.setDate(d.getDate() + 1)) {
        const key = format(d, 'yyyy-MM-dd')
        days.push({ date: key, value: dayAmountMap[key] || 0 })
      }
      const maxDaily = Math.max(1, ...days.map(h => h.value))
      heatmapGrid = days.map(h => ({ date: h.date, intensity: Number((h.value / maxDaily).toFixed(2)) }))
      heatmapLabel = '本月每日支出热度'
    } else if (state?.type === 'year') {
      const src = state?.dateRange ? parseISO(state.dateRange.start) : new Date()
      const yStart = new Date(src.getFullYear(), 0, 1)
      const yEnd = new Date(src.getFullYear(), 11, 31)
      const buckets: number[] = Array.from({ length: 53 }, () => 0)
      Object.entries(dayAmountMap).forEach(([k, v]) => {
        const d = parseISO(k)
        const idx = Math.floor((d.getTime() - yStart.getTime()) / (7 * 86400000))
        const bi = Math.min(52, Math.max(0, idx))
        buckets[bi] += v
      })
      const maxW = Math.max(1, ...buckets)
      heatmapGrid = buckets.map((v, i) => ({ date: format(new Date(yStart.getTime() + i * 7 * 86400000), 'yyyy-MM-dd'), intensity: Number((v / maxW).toFixed(2)) }))
      heatmapLabel = '本年每周支出热度'
    } else {
      const allDatesSorted = Object.keys(dayAmountMap).sort()
      const endDate = allDatesSorted.length ? parseISO(allDatesSorted[allDatesSorted.length - 1]) : new Date()
      const heatmapDays = Array.from({ length: 56 }, (_, i) => {
        const d = new Date(endDate)
        d.setDate(d.getDate() - (55 - i))
        const key = format(d, 'yyyy-MM-dd')
        return { date: key, value: dayAmountMap[key] || 0 }
      })
      const maxDaily = Math.max(1, ...heatmapDays.map(h => h.value))
      heatmapGrid = heatmapDays.map(h => ({ date: h.date, intensity: Number((h.value / maxDaily).toFixed(2)) }))
      heatmapLabel = '最近8周每日支出热度'
    }

    const walletTypeMap: Record<string, string> = Object.fromEntries(wallets.map(w => [w.id, w.type]))
    const typeNameMap: Record<string, string> = { daily: '现金/电子', savings: '储蓄账户', credit: '信用卡', other: '其他' }
    const paymentTypeAgg: Record<string, number> = {}
    filteredExpenses.filter(e => e.type === 'expense').forEach(e => {
      const t = typeNameMap[walletTypeMap[e.wallet_id] || 'other']
      paymentTypeAgg[t] = (paymentTypeAgg[t] || 0) + e.amount
    })
    const paymentMethodData = Object.entries(paymentTypeAgg).map(([name, value]) => ({ name, value }))

    const radarData = Object.entries(catCountMap).map(([name, count]) => ({ name, value: count }))

    const uniqueDays = Array.from(new Set(filteredExpenses.map(e => e.expense_date.split('T')[0])).values()).sort()
    const longestStreak = (() => {
      let best = 0, cur = 0
      let prev: Date | null = null
      uniqueDays.forEach(d => {
        const dt = parseISO(d)
        if (!prev || (dt.getTime() - prev.getTime()) / 86400000 <= 1.1) {
          cur += 1
        } else {
          cur = 1
        }
        best = Math.max(best, cur)
        prev = dt
      })
      return best
    })()
    const currentStreak = (() => {
      let cur = 0
      let prev: Date | null = null
      uniqueDays.reverse().forEach(d => {
        const dt = parseISO(d)
        if (!prev) {
          cur = 1
        } else {
          if ((prev.getTime() - dt.getTime()) / 86400000 <= 1.1) {
            cur += 1
          } else {
            return
          }
        }
        prev = dt
      })
      return cur
    })()

    const dailyNetMap: Record<string, number> = {}
    filteredExpenses.forEach(e => {
      const d = e.expense_date.split('T')[0]
      const delta = e.type === 'income' ? e.amount : -e.amount
      dailyNetMap[d] = (dailyNetMap[d] || 0) + delta
    })
    const orderedDays = Object.keys(dailyNetMap).sort()
    const longestSavingStreak = (() => {
      let best = 0, cur = 0
      let prev: string | null = null
      orderedDays.forEach(d => {
        if ((dailyNetMap[d] || 0) > 0) {
          if (!prev || (parseISO(d).getTime() - parseISO(prev).getTime()) / 86400000 <= 1.1) {
            cur += 1
          } else {
            cur = 1
          }
          best = Math.max(best, cur)
          prev = d
        } else {
          prev = d
          cur = 0
        }
      })
      return best
    })()
    const currentSavingStreak = (() => {
      let cur = 0
      let prev: string | null = null
      orderedDays.reverse().forEach(d => {
        if ((dailyNetMap[d] || 0) > 0) {
          if (!prev) {
            cur = 1
          } else {
            if ((parseISO(prev).getTime() - parseISO(d).getTime()) / 86400000 <= 1.1) {
              cur += 1
            } else {
              return
            }
          }
          prev = d
        } else {
          return
        }
      })
      return cur
    })()

    const subscriptionCandidates = (() => {
      const groups: Record<string, { dates: string[]; amounts: number[] }> = {}
      filteredExpenses.filter(e => e.type === 'expense').forEach(e => {
        const key = (e.description || '').trim()
        if (!key) return
        const d = e.expense_date.split('T')[0]
        if (!groups[key]) groups[key] = { dates: [], amounts: [] }
        groups[key].dates.push(d)
        groups[key].amounts.push(e.amount)
      })
      const res: { name: string; monthly: number; occurrences: number; annual: number }[] = []
      Object.entries(groups).forEach(([name, g]) => {
        if (g.dates.length < 3) return
        const sorted = g.dates.sort()
        const diffs = [] as number[]
        for (let i = 1; i < sorted.length; i++) {
          const a = parseISO(sorted[i - 1])
          const b = parseISO(sorted[i])
          diffs.push(Math.abs((b.getTime() - a.getTime()) / 86400000))
        }
        const amtAvg = g.amounts.reduce((s, v) => s + v, 0) / g.amounts.length
        const amtVarOk = g.amounts.every(v => Math.abs(v - amtAvg) / Math.max(1, amtAvg) < 0.12)
        const periodOk = diffs.filter(d => d >= 25 && d <= 35).length >= Math.max(1, Math.floor(diffs.length * 0.6))
        if (amtVarOk && periodOk) {
          const monthly = Math.round(amtAvg)
          res.push({ name, monthly, occurrences: g.dates.length, annual: monthly * 12 })
        }
      })
      return res.sort((a, b) => b.monthly - a.monthly).slice(0, 6)
    })()

    const wordFreq: Record<string, number> = {}
    filteredExpenses.forEach(e => {
      const text = (e.description || '').toLowerCase()
      const tokens = text.split(/[^a-zA-Z0-9\u4e00-\u9fa5]+/).filter(Boolean)
      tokens.forEach(t => {
        if (!t) return
        if (['的','了','和','与','在','于','及','the','and','to','for','of'].includes(t)) return
        wordFreq[t] = (wordFreq[t] || 0) + 1
      })
    })
    const wordCloud = Object.entries(wordFreq).sort((a, b) => b[1] - a[1]).slice(0, 20).map(([text, weight]) => ({ text, weight }))

    const avgDaily = (trendData.length ? trendData.reduce((s, d) => s + (d.amount as number), 0) / trendData.length : 0)
    const nextMonthPred = Math.max(0, avgDaily * 30)
    const prediction = { low: Math.round(nextMonthPred * 0.9), high: Math.round(nextMonthPred * 1.1) }

    const clamp = (v: number, min: number, max: number) => Math.min(max, Math.max(min, v))
    const net = totalIncome - totalSpent

    const budgetTotal = budgetItems.reduce((s, i) => s + (i.budget_amount || 0), 0)
    const savingsRecommended = Math.round(totalIncome * 0.2)
    const waterfallData = [
      { name: '收入', start: 0, value: totalIncome, positive: true },
      { name: '储蓄(20%)', start: totalIncome, value: -savingsRecommended, positive: false },
      { name: '预算', start: totalIncome - savingsRecommended, value: -budgetTotal, positive: false },
      { name: '支出', start: totalIncome - savingsRecommended - budgetTotal, value: -totalSpent, positive: false },
      { name: '结余', start: 0, value: totalIncome - savingsRecommended - budgetTotal - totalSpent, positive: (totalIncome - totalSpent) >= 0 }
    ]

    const topEvents = filteredExpenses
      .slice()
      .sort((a, b) => Math.abs(b.amount) - Math.abs(a.amount))
      .slice(0, 5)
      .map(e => ({
        date: e.expense_date.split('T')[0],
        type: e.type,
        amount: e.amount,
        description: e.description,
        category: e.category || ''
      }))

    const emojiFor = (text: string) => {
      const t = text.toLowerCase()
      if (/[餐食饭菜食物]/.test(t)) return '🍜'
      if (/[交通出行公交地铁车]/.test(t)) return '🚗'
      if (/[房租住房家居]/.test(t)) return '🏠'
      if (/[学习教育书籍]/.test(t)) return '📚'
      if (/[娱乐游戏电影]/.test(t)) return '🎮'
      if (/[医疗医院药]/.test(t)) return '🏥'
      if (/[购物买东西]/.test(t)) return '🛍️'
      if (/[旅行机票酒店]/.test(t)) return '✈️'
      if (/[礼物红包]/.test(t)) return '🎁'
      if (/[水电燃气电费]/.test(t)) return '💡'
      if (/[通讯电话手机]/.test(t)) return '📱'
      return '🌟'
    }
    const peakEmoji = (() => {
      if (!peakDay) return '🌟'
      const day = peakDay[0]
      const events = filteredExpenses.filter(e => e.type === 'expense' && e.expense_date.startsWith(day)).slice().sort((a, b) => b.amount - a.amount)
      const top = events[0]
      const txt = `${top?.description || ''} ${top?.category || ''}`
      return emojiFor(txt)
    })()

    const budgetUsage = budgetItems.map(item => {
      const spent = filteredExpenses
        .filter(e => e.type === 'expense' && e.budget_item_id === item.id)
        .reduce((s, e) => s + e.amount, 0)
      const surplus = (item.budget_amount || 0) - spent
      return { name: item.name, budget: item.budget_amount || 0, spent, surplus }
    })
    const surplusTop = budgetUsage.filter(b => b.surplus > 0).sort((a, b) => b.surplus - a.surplus).slice(0, 5)
    const deficitTop = budgetUsage.filter(b => b.surplus < 0).sort((a, b) => a.surplus - b.surplus).slice(0, 5)

    const savingsRateScore = (() => {
      if (totalIncome <= 0) return 60
      const r = net / Math.max(1, totalIncome)
      return Math.round(clamp(r * 120, 0, 100))
    })()

    const budgetScore = (() => {
      const totalBudget = budgetUsage.reduce((s, b) => s + b.budget, 0)
      const over = budgetUsage.filter(b => b.surplus < 0).reduce((s, b) => s + Math.abs(b.surplus), 0)
      if (totalBudget <= 0) return 70
      const ok = 1 - over / Math.max(1, totalBudget)
      return Math.round(clamp(ok * 100, 0, 100))
    })()

    const stabilityScore = (() => {
      const daily = Object.values(dayMap)
      if (daily.length <= 1) return 70
      const mean = daily.reduce((s, v) => s + v, 0) / daily.length
      if (mean <= 0) return 70
      const variance = daily.reduce((s, v) => s + Math.pow(v - mean, 2), 0) / daily.length
      const std = Math.sqrt(variance)
      const cv = std / mean
      return Math.round(clamp(100 - cv * 60, 0, 100))
    })()

    const consistencyScore = (() => {
      const days = Math.max(1, (state?.dateRange ? differenceInCalendarDays(parseISO(state.dateRange.end), parseISO(state.dateRange.start)) + 1 : 30))
      const ratio = Math.min(1, (transactionCount / days) * 0.9)
      const streakRatio = Math.min(1, currentStreak / 14)
      return Math.round(clamp((ratio * 60 + streakRatio * 40), 0, 100))
    })()

    const healthBreakdown = [
      {
        key: 'savings',
        label: '结余能力',
        score: savingsRateScore,
        detail: totalIncome > 0 ? `结余率 ${(net / Math.max(1, totalIncome) * 100).toFixed(1)}%` : '本期无收入'
      },
      {
        key: 'budget',
        label: '预算控制',
        score: budgetScore,
        detail: budgetTotal > 0 ? `预算总额 ¥${Math.round(budgetTotal)} · 超支 ¥${Math.round(budgetUsage.filter(b => b.surplus < 0).reduce((s, b) => s + Math.abs(b.surplus), 0))}` : '未设置预算项'
      },
      {
        key: 'stability',
        label: '波动稳定',
        score: stabilityScore,
        detail: '日支出波动越小，越接近稳定状态'
      },
      {
        key: 'consistency',
        label: '记录习惯',
        score: consistencyScore,
        detail: `连续记账 ${currentStreak} 天`
      }
    ]

    const healthScore = Math.round(savingsRateScore * 0.35 + budgetScore * 0.25 + stabilityScore * 0.2 + consistencyScore * 0.2)

    const compare = (() => {
      if (state?.compare === false) return undefined
      if (!state?.dateRange || !state?.type) return undefined

      const curStart = parseISO(state.dateRange.start)
      const curEnd = parseISO(state.dateRange.end)
      const prevRange = (() => {
        if (state.type === 'year') {
          const y = curStart.getFullYear()
          return { start: `${y - 1}-01-01`, end: `${y - 1}-12-31` }
        }
        if (state.type === 'month') {
          const prevStart = startOfMonth(subMonths(curStart, 1))
          const prevEnd = endOfMonth(prevStart)
          return { start: format(prevStart, 'yyyy-MM-dd'), end: format(prevEnd, 'yyyy-MM-dd') }
        }
        const len = differenceInCalendarDays(curEnd, curStart) + 1
        const prevEnd = subDays(curStart, 1)
        const prevStart = subDays(prevEnd, Math.max(0, len - 1))
        return { start: format(prevStart, 'yyyy-MM-dd'), end: format(prevEnd, 'yyyy-MM-dd') }
      })()

      const prevExpenses = expenses.filter(e => {
        const date = parseISO(e.expense_date)
        return isWithinInterval(date, { start: parseISO(prevRange.start), end: parseISO(prevRange.end) })
      })
      const prevTotalSpent = prevExpenses.filter(e => e.type === 'expense').reduce((s, e) => s + e.amount, 0)
      const prevReimbursementTotal = expenses
        .filter(e => e.pending_reimbursement_status === 'reimbursed' && e.reimbursed_at)
        .filter(e => isWithinInterval(parseISO(e.reimbursed_at!), { start: parseISO(prevRange.start), end: parseISO(prevRange.end) }))
        .reduce((s, e) => s + getReimbursedAmount(e), 0)
      const prevTotalIncome = prevExpenses.filter(e => e.type === 'income').reduce((s, e) => s + e.amount, 0) + prevReimbursementTotal
      const prevTransactionCount = prevExpenses.length

      return {
        prev: { totalSpent: prevTotalSpent, totalIncome: prevTotalIncome, transactionCount: prevTransactionCount },
        delta: {
          totalSpent: totalSpent - prevTotalSpent,
          totalIncome: totalIncome - prevTotalIncome,
          transactionCount: transactionCount - prevTransactionCount,
          net: net - (prevTotalIncome - prevTotalSpent)
        }
      }
    })()

    // Month intensity for background (amount-based)
    const monthSum: Record<number, number> = {}
    filteredExpenses.filter(e => e.type === 'expense').forEach(e => {
      const month = new Date(e.expense_date).getMonth() // 0-11
      monthSum[month] = (monthSum[month] || 0) + e.amount
    })
    const maxMonth = Math.max(1, ...Object.values(monthSum))
    const monthIntensity = Array.from({ length: 12 }, (_, i) => {
      const v = (monthSum[i] || 0) / maxMonth
      return Number(v.toFixed(2))
    })

    // Persona Logic (Adjust thresholds based on period duration?)
    // For simplicity, we keep logic but maybe scale thresholds? 
    // Let's just keep simple logic for now.
    let persona = '理财新手'
    if (totalSpent > 10000) persona = '消费达人'
    if (totalIncome > totalSpent * 1.5) persona = '存钱大师'
    if (topCategory[0].includes('食') || topCategory[0].includes('餐')) persona = '美食家'
    if (transactionCount > 100) persona = '记账狂魔'
    if (totalSpent === 0 && totalIncome === 0) persona = '佛系青年'

    return { totalSpent, totalIncome, reimbursementTotal, transactionCount, topCategory, peakDay, persona, healthScore, healthBreakdown, compare, trendData, peakHourStr, categoryData, categoryCountData, monthIntensity, heatmapGrid, heatmapLabel, paymentMethodData, radarData, longestStreak, currentStreak, longestSavingStreak, currentSavingStreak, subscriptionCandidates, wordCloud, prediction, waterfallData, topEvents, peakEmoji, surplusTop, deficitTop }
  }, [expenses, budgetItems, savedReport, state, wallets])
  const accentColor = (stats.categoryData?.[0]?.color) || (stats.totalIncome > stats.totalSpent ? '#34D399' : '#EF4444')
  const toRGBA = (hex: string, a: number) => {
    const h = hex.replace('#','')
    const r = parseInt(h.substring(0,2), 16)
    const g = parseInt(h.substring(2,4), 16)
    const b = parseInt(h.substring(4,6), 16)
    return `rgba(${r},${g},${b},${a})`
  }

  useEffect(() => {
    if (typeof window === 'undefined') return
    const onResize = () => setViewportWidth(window.innerWidth)
    window.addEventListener('resize', onResize, { passive: true })
    return () => window.removeEventListener('resize', onResize)
  }, [])

  const isNative = Capacitor.isNativePlatform()
  const isMobile = viewportWidth < 640
  const isTablet = viewportWidth >= 640 && viewportWidth < 1024
  const particles = useMemo(() => {
    const palette = ['#60A5FA','#F472B6','#34D399','#F59E0B','#A78BFA']
    const count = isMobile ? 16 : 28
    return Array.from({ length: count }, (_, i) => ({
      x: Math.random() * 100,
      y: Math.random() * 100,
      size: 4 + Math.random() * 8,
      color: palette[i % palette.length],
      delay: Math.random() * 1.2,
      duration: isMobile ? (3 + Math.random() * 2) : (4 + Math.random() * 3)
    }))
  }, [isMobile])

  const auroraBlobs = useMemo(() => {
    const palette = ['#8ED8EC','#84F1BD','#60A5FA','#A78BFA','#F472B6']
    const count = isMobile ? 2 : 4
    return Array.from({ length: count }, (_, i) => ({
      x: Math.random() * 100,
      y: Math.random() * 100,
      w: 140 + Math.random() * 180,
      h: 140 + Math.random() * 180,
      c1: palette[i % palette.length],
      c2: palette[(i + 1) % palette.length],
      delay: Math.random() * 1.5,
      duration: isMobile ? (8 + Math.random() * 4) : (10 + Math.random() * 6),
      rotate: (Math.random() - 0.5) * 30
    }))
  }, [isMobile])

  const formatMoney = (n: number) => `¥${Math.round(n).toLocaleString()}`
  const signNumber = (n: number) => `${n > 0 ? '+' : ''}${Math.round(n).toLocaleString()}`
  const safeFilePart = (s: string) => s.replace(/[\\/:*?"<>|]/g, '-').replace(/\s+/g, '-').slice(0, 60)

  const exportPoster = async (mode: 'download' | 'share') => {
    if (!posterRef.current) return
    if (exportBusy) return
    setExportBusy(true)
    setExportError(null)
    try {
      const dataUrl = await toPng(posterRef.current, {
        cacheBust: true,
        pixelRatio: 2,
        backgroundColor: '#ffffff'
      })

      const fileName = safeFilePart(`${reportTitle}-${reportPeriod || 'report'}`) + '.png'

      if (isNative) {
        const base64 = dataUrl.split(',')[1] || ''
        await Filesystem.writeFile({
          path: fileName,
          data: base64,
          directory: Directory.Cache
        })
        const uriResult = await Filesystem.getUri({ path: fileName, directory: Directory.Cache })
        await Share.share({
          title: '财务报告长图',
          text: `${reportTitle} ${reportPeriod ? `(${reportPeriod})` : ''}`,
          url: uriResult.uri,
          dialogTitle: '分享报告'
        })
        setExportOpen(false)
        return
      }

      const blob = await (await fetch(dataUrl)).blob()

      if (mode === 'share' && 'share' in navigator) {
        try {
          const file = new File([blob], fileName, { type: 'image/png' })
          const canShare = (navigator as any).canShare?.({ files: [file] })
          if (canShare) {
            await (navigator as any).share({ title: reportTitle, text: reportPeriod, files: [file] })
            setExportOpen(false)
            return
          }
        } catch {
        }
      }

      const url = URL.createObjectURL(blob)
      const a = document.createElement('a')
      a.href = url
      a.download = fileName
      document.body.appendChild(a)
      a.click()
      document.body.removeChild(a)
      URL.revokeObjectURL(url)
      setExportOpen(false)
    } catch (e: any) {
      setExportError(e?.message || '导出失败')
    } finally {
      setExportBusy(false)
    }
  }

  const handleSaveReport = () => {
    if (isSaved) return
    const newReport: Report = {
      id: (crypto && 'randomUUID' in crypto) ? crypto.randomUUID() : Math.random().toString(36).slice(2),
      title: state?.title || '财务报告',
      period: state?.period || '未知时段',
      type: state?.type,
      dateRange: state?.dateRange,
      generatedAt: new Date().toISOString(),
      stats: stats
    }
    addReport(newReport)
    setIsSaved(true)
    alert('报告已保存到历史记录')
  }

  // --- Visuals ---
  const reportTitle = savedReport?.title || state?.title || '财务报告'
  const reportPeriod = savedReport?.period || state?.period || ''

  const slides = [
    // 0. Intro
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <div className="text-center text-white px-6">
          <motion.div 
            initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }}
            className="text-lg font-light tracking-widest mb-4 uppercase opacity-80"
          >
            {reportPeriod}
          </motion.div>
          <motion.h1 
            initial={{ scale: 0.8, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} transition={{ delay: 0.2 }}
            className="text-4xl sm:text-5xl font-bold mb-6 leading-tight"
          >
            {savedReport ? '时光回顾' : '您的财务旅程'}
          </motion.h1>
          <motion.div
             initial={{ width: 0 }} animate={{ width: '60%' }} transition={{ delay: 0.5, duration: 0.8 }}
             className="h-1 bg-white/30 mx-auto rounded-full mb-8"
          />
          <motion.p 
            initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ delay: 0.6 }}
            className="text-white/90 text-sm sm:text-base max-w-xs mx-auto"
          >
            每一笔支出，都记录着生活的热爱。<br/>让我们看看这一段时光的足迹。
          </motion.p>
          <motion.div
             initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: 1, repeat: Infinity, repeatType: 'reverse', duration: 1.5 }}
             className="absolute bottom-12 left-0 right-0 flex justify-center opacity-50"
          >
             <span className="text-xs tracking-widest uppercase">点击屏幕继续</span>
          </motion.div>
        </div>
      )
    },
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div
          className={`text-white w-full ${isMobile ? 'px-5' : 'px-8'}`}
          initial={{ opacity: 0, y: 24 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.5 }}
        >
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <Activity className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">财务健康评分</span>
          </div>
          <div className={`flex ${isMobile ? 'flex-col items-center' : 'flex-row items-start'} gap-6`}>
            <div className="flex justify-center">
              <CircularProgress
                value={Math.max(0, Math.min(100, stats.healthScore ?? 0))}
                max={100}
                size={isMobile ? 120 : isTablet ? 140 : 160}
                strokeWidth={12}
                color={(stats.healthScore ?? 0) >= 80 ? '#34D399' : (stats.healthScore ?? 0) >= 60 ? '#FBBF24' : '#FB7185'}
                trackColor="rgba(255,255,255,0.22)"
                showValue
                suffix=""
                textClassName="text-white"
              >
                <span className="text-xs text-white/80">综合得分</span>
              </CircularProgress>
            </div>
            <div className="flex-1 w-full space-y-3">
              {(stats.healthBreakdown ?? []).map((b: any) => (
                <div key={b.key} className="w-full p-3 bg-white/5 rounded-xl border border-white/10">
                  <div className="flex items-center justify-between mb-2">
                    <div className="text-sm font-semibold">{b.label}</div>
                    <div className="text-sm font-bold">{Math.round(b.score)}/100</div>
                  </div>
                  <div className="w-full h-2 bg-white/10 rounded-full overflow-hidden">
                    <div className="h-2 rounded-full bg-white" style={{ width: `${Math.max(0, Math.min(100, b.score))}%` }} />
                  </div>
                  <div className="mt-2 text-xs text-white/75">{b.detail}</div>
                </div>
              ))}
            </div>
          </div>

          {stats.compare && (
            <div className="mt-6 grid grid-cols-1 sm:grid-cols-3 gap-3">
              <div className="p-4 bg-white/5 rounded-xl border border-white/10">
                <div className="text-xs text-white/70 mb-1">支出变化</div>
                <div className={`text-xl font-extrabold ${stats.compare.delta.totalSpent <= 0 ? 'text-emerald-300' : 'text-rose-300'}`}>
                  {signNumber(stats.compare.delta.totalSpent)}
                </div>
                <div className="text-xs text-white/70 mt-1">上期 {formatMoney(stats.compare.prev.totalSpent)}</div>
              </div>
              <div className="p-4 bg-white/5 rounded-xl border border-white/10">
                <div className="text-xs text-white/70 mb-1">收入变化</div>
                <div className={`text-xl font-extrabold ${stats.compare.delta.totalIncome >= 0 ? 'text-emerald-300' : 'text-rose-300'}`}>
                  {signNumber(stats.compare.delta.totalIncome)}
                </div>
                <div className="text-xs text-white/70 mt-1">上期 {formatMoney(stats.compare.prev.totalIncome)}</div>
              </div>
              <div className="p-4 bg-white/5 rounded-xl border border-white/10">
                <div className="text-xs text-white/70 mb-1">净现金流变化</div>
                <div className={`text-xl font-extrabold ${stats.compare.delta.net >= 0 ? 'text-emerald-300' : 'text-rose-300'}`}>
                  {signNumber(stats.compare.delta.net)}
                </div>
                <div className="text-xs text-white/70 mt-1">本期净额 {formatMoney(stats.totalIncome - stats.totalSpent)}</div>
              </div>
            </div>
          )}

          <div className="mt-3 text-sm text-white/90">评分由结余能力、预算控制、波动稳定、记账习惯综合得到，用于趋势对比与复盘。</div>
        </motion.div>
      )
    },
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div className="text-white w-full px-8" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <TrendingUp className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">现金流瀑布图</span>
          </div>
          <div className="h-56 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <ComposedChart data={stats.waterfallData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                <CartesianGrid strokeDasharray="3 3" stroke="#374151" />
                <XAxis dataKey="name" tick={{ fill: '#FFFFFF' }} />
                <YAxis tick={{ fill: '#FFFFFF' }} />
                <RechartsTooltip contentStyle={{ backgroundColor: 'rgba(0,0,0,0.8)', border: 'none', borderRadius: 8, color: '#fff' }} formatter={(v: number) => `¥${Math.abs(v).toFixed(0)}`} />
                <Bar dataKey="start" stackId="a" fill="rgba(0,0,0,0)" />
                <Bar dataKey="value" stackId="a" radius={[6,6,0,0]}>
                  {stats.waterfallData.map((entry: any, index: number) => (
                    <Cell key={`wf-${index}`} fill={entry.name === '收入' ? '#10B981' : entry.name.startsWith('储蓄') ? '#3B82F6' : entry.name === '预算' ? '#F59E0B' : entry.name === '支出' ? '#EF4444' : '#6366F1'} />
                  ))}
                  <LabelList dataKey="value" position="insideTop" formatter={(v: number) => `¥${Math.abs(v).toFixed(0)}`} style={{ fill: '#FFFFFF' }} />
                </Bar>
              </ComposedChart>
            </ResponsiveContainer>
          </div>
          <div className="mt-3 text-sm text-white/90">结构：收入 → 建议储蓄(20%) → 预算分配 → 实际支出 → 结余；有助于理解现金流路径与盈余空间。</div>
        </motion.div>
      )
    },
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div className="text-white w-full px-8" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <Calendar className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">大额事件时间轴</span>
          </div>
          <div className="space-y-4">
            {(stats.topEvents ?? []).map((ev: any, i: number) => (
              <div key={i} className="flex items-center justify-between p-4 bg-white/5 rounded-xl border border-white/10">
                <div>
                  <div className="text-sm text-white/90">{ev.date}</div>
                  <div className="text-lg font-bold">{ev.description || (ev.type === 'expense' ? '支出' : '收入')}</div>
                  <div className="text-xs text-white/70">{ev.category}</div>
                </div>
                <div className={ev.type === 'expense' ? 'text-rose-400 font-bold' : 'text-emerald-400 font-bold'}>¥{ev.amount.toFixed(0)}</div>
              </div>
            ))}
          </div>
          <div className="mt-3 text-sm text-white/90">按金额排序展示峰值日的大额交易，结合备注与分类，用于复盘资金节点与风险事件。</div>
        </motion.div>
      )
    },
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div className="text-white w-full px-8" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <BarChartIcon className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">类别盈余/超支榜</span>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-6">
            <div>
              <div className="text-sm text-white/90 mb-3">盈余 Top</div>
              <div className="space-y-2">
                {(stats.surplusTop ?? []).map((b: any, i: number) => (
                  <div key={i} className="p-3 bg-white/5 rounded-lg flex items-center justify-between">
                    <div className="flex-1">
                      <div className="text-sm font-medium">{b.name}</div>
                      <div className="text-xs text-white/70">预算 ¥{b.budget.toFixed(0)} · 支出 ¥{b.spent.toFixed(0)}</div>
                    </div>
                    <div className="text-emerald-600 font-bold">+¥{b.surplus.toFixed(0)}</div>
                  </div>
                ))}
              </div>
            </div>
            <div>
              <div className="text-sm text-white/90 mb-3">超支 Top</div>
              <div className="space-y-2">
                {(stats.deficitTop ?? []).map((b: any, i: number) => (
                  <div key={i} className="p-3 bg-white/5 rounded-lg flex items-center justify-between">
                    <div className="flex-1">
                      <div className="text-sm font-medium">{b.name}</div>
                      <div className="text-xs text-white/70">预算 ¥{b.budget.toFixed(0)} · 支出 ¥{b.spent.toFixed(0)}</div>
                    </div>
                    <div className="text-rose-600 font-bold">¥{b.surplus.toFixed(0)}</div>
                  </div>
                ))}
              </div>
            </div>
          </div>
          <div className="mt-3 text-sm text-white/90">按预算项计算盈余/超支，建议对高频超支类别调整预算或采取限额策略。</div>
        </motion.div>
      )
    },
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div className="text-white w-full px-8" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <PieChart className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">支付方式画像</span>
          </div>
          <div className="h-56 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <RechartsPieChart>
                <Pie data={stats.paymentMethodData ?? []} cx="50%" cy="50%" innerRadius={60} outerRadius={90} paddingAngle={5} dataKey="value" isAnimationActive animationDuration={900}>
                  {(stats.paymentMethodData ?? []).map((_, index: number) => (
                    <Cell key={`pm-${index}`} fill={['#10B981','#3B82F6','#F59E0B','#8B5CF6','#EC4899'][index % 5]} />
                  ))}
                </Pie>
                <RechartsTooltip contentStyle={{ backgroundColor: 'rgba(0,0,0,0.8)', border: 'none', borderRadius: 8, color: '#fff' }} formatter={(v: number) => `¥${v.toFixed(0)}`} />
                <Legend wrapperStyle={{ color: '#FFFFFF' }} />
              </RechartsPieChart>
            </ResponsiveContainer>
          </div>
          <div className="mt-3 text-sm text-white/90">按钱包类型近似映射支付渠道占比，便于发现手续费与资金周转优化空间。</div>
        </motion.div>
      )
    },
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div className="text-white w-full px-8" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <Activity className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">偏好雷达图</span>
          </div>
          <div className="h-56 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <RadarChart data={stats.radarData ?? []}>
                <PolarGrid stroke="#374151" />
                <PolarAngleAxis dataKey="name" tick={{ fill: '#FFFFFF', fontSize: 10 }} />
                <Radar dataKey="value" stroke="#6366F1" fill="#6366F1" fillOpacity={0.4} isAnimationActive animationDuration={900} />
              </RadarChart>
            </ResponsiveContainer>
          </div>
          <div className="mt-3 text-sm text-white/90">类别偏好雷达用于识别消费结构与常见场景，辅助制定更细粒度的预算。</div>
        </motion.div>
      )
    },
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div className="text-white w-full px-8" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <Award className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">连续打卡与节省</span>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-6">
            <div className="p-4 bg-white/5 rounded-xl">
              <div className="text-sm text-white/90 mb-2">记账连胜</div>
              <div className="text-3xl font-bold">{stats.currentStreak}</div>
              <div className="text-xs text-white/70 mt-1">最长 {stats.longestStreak}</div>
            </div>
            <div className="p-4 bg-white/5 rounded-xl">
              <div className="text-sm text-white/90 mb-2">结余连胜</div>
              <div className="text-3xl font-bold">{stats.currentSavingStreak}</div>
              <div className="text-xs text-white/70 mt-1">最长 {stats.longestSavingStreak}</div>
            </div>
          </div>
          <div className="mt-3 text-sm text-white/90">记账连胜与结余连胜反映行为习惯与节省连续性，可作为激励指标。</div>
        </motion.div>
      )
    },
    
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div className="text-white w-full px-8" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <Save className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">目标与达成</span>
          </div>
          <div className="space-y-3">
            {goals.map((g) => {
              const pct = Math.min(100, Math.round((g.current_amount / Math.max(1, g.target_amount)) * 100))
              return (
                <div key={g.id} className="p-3 bg-white/5 rounded-lg">
                  <div className="flex items-center justify-between mb-2">
                    <div className="font-medium">{g.name}</div>
                    <div className="text-sm text-white/90">{pct}%</div>
                  </div>
                  <div className="w-full h-2 bg-white/10 rounded-full">
                    <div className="h-2 rounded-full" style={{ width: `${pct}%`, backgroundColor: '#10B981' }} />
                  </div>
                  <div className="text-xs text-white/70 mt-1">目标 ¥{g.target_amount} · 当前 ¥{g.current_amount}</div>
                </div>
              )
            })}
            {goals.length === 0 && <div className="text-white/70">暂无目标</div>}
          </div>
        </motion.div>
      )
    },
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div className="text-white w-full px-8" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <TrendingUp className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">预测与建议</span>
          </div>
          <div className="flex items-center space-x-3 text-lg font-bold mb-3">
            <ArrowUpRight className="w-5 h-5" />
            <span>下月支出预测：¥{stats.prediction.low} - ¥{stats.prediction.high}</span>
            <AlertTriangle className="w-5 h-5 text-yellow-300" />
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 mb-3">
            <div className="flex items-center space-x-2 bg-white/5 border border-white/10 rounded-xl px-3 py-2">
              <TrendingUp className="w-4 h-4" />
              <span className="text-sm">趋势稳定</span>
            </div>
            <div className="flex items-center space-x-2 bg-white/5 border border-white/10 rounded-xl px-3 py-2">
              <Save className="w-4 h-4" />
              <span className="text-sm">建议储蓄 20%</span>
            </div>
            <div className="flex items-center space-x-2 bg-white/5 border border-white/10 rounded-xl px-3 py-2">
              <Sparkles className="w-4 h-4" />
              <span className="text-sm">高频类别降额</span>
            </div>
          </div>
          <div className="text-sm text-white/90">建议：将收入的 20% 用于储蓄，优先保证固定开销；对于高频类别适度下调预算。</div>
          <div className="mt-3 text-sm text-white/90">依据近期开销的日均水平估算区间，结合盈余目标适度调整预算。</div>
        </motion.div>
      )
    },
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <motion.div className="text-white w-full px-8" initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="flex items-center space-x-2 mb-6 opacity-80">
            <Activity className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">年度关键词</span>
          </div>
          <div className="flex flex-wrap gap-3">
            {(stats.wordCloud ?? []).map((w: any, i: number) => (
              <div
                key={i}
                className="px-3 py-1 rounded-full text-white/90"
                style={{
                  backgroundImage: 'linear-gradient(135deg, rgba(99,102,241,0.25), rgba(59,130,246,0.25))',
                  fontSize: `${Math.min(28, 12 + w.weight * 2)}px`,
                  transform: `rotate(${(i % 5) - 2}deg) scale(${1 + Math.min(0.5, w.weight / 10)})`,
                  boxShadow: '0 6px 18px rgba(0,0,0,0.2)'
                }}
              >
                {w.text}
              </div>
            ))}
          </div>
          <div className="mt-3 text-sm text-white/90">关键词云基于备注/描述生成，权重越高显示越大，帮助快速把握年度主题。</div>
        </motion.div>
      )
    },
    // 1. Total Overview
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <div className="text-white w-full px-8">
          <div className="flex items-center space-x-2 mb-8 opacity-80">
            <Wallet className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">总览</span>
          </div>
          <motion.div initial={{ x: -50, opacity: 0 }} animate={{ x: 0, opacity: 1 }}>
            <p className="text-white/90 text-lg mb-2">这段时间，您共支出了</p>
            <h2 className="text-5xl font-bold mb-8">¥{stats.totalSpent.toFixed(0)}</h2>
          </motion.div>
          
          <motion.div initial={{ x: 50, opacity: 0 }} animate={{ x: 0, opacity: 1 }} transition={{ delay: 0.3 }}>
            <p className="text-white/90 text-lg mb-2">共记账</p>
            <h2 className="text-4xl font-bold">{stats.transactionCount} <span className="text-2xl font-normal">笔</span></h2>
          </motion.div>

          {stats.totalIncome > 0 && (
             <motion.div initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: 0.5 }} className="mt-8">
                <p className="text-white/90 text-sm mb-1">总收入</p>
                <p className="text-2xl font-semibold">¥{stats.totalIncome.toFixed(0)}</p>
             </motion.div>
          )}
        </div>
      )
    },
    // 2. Top Category
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <div className="text-white w-full px-8">
           <div className="flex items-center space-x-2 mb-8 opacity-80">
            <PieChart className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">消费偏好</span>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-6 items-center">
            <div className="h-64 w-full">
              <ResponsiveContainer width="100%" height="100%">
                <RechartsPieChart>
                  <Pie
                    data={stats.categoryData ?? []}
                    cx="50%"
                    cy="50%"
                    innerRadius={60}
                    outerRadius={80}
                    paddingAngle={5}
                    dataKey="value"
                    isAnimationActive
                    animationDuration={900}
                  >
                    {(stats.categoryData ?? []).map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={entry.color} />
                    ))}
                  </Pie>
                  <RechartsTooltip 
                    formatter={(value: number) => `¥${value}`}
                    contentStyle={{ backgroundColor: 'rgba(0,0,0,0.8)', border: 'none', borderRadius: '8px', color: '#fff' }}
                  />
                </RechartsPieChart>
              </ResponsiveContainer>
            </div>
            <div className="space-y-2">
              {(stats.categoryData ?? []).map((c, i) => (
                <div key={i} className="flex items-center justify-between bg-white/5 border border-white/10 rounded-xl px-3 py-2">
                  <div className="flex items-center space-x-2">
                    <span className="w-3 h-3 rounded-sm" style={{ backgroundColor: c.color }} />
                    <span className="text-white/90 text-sm">{c.name}</span>
                  </div>
                  <div className="text-white font-semibold">¥{(c.value as number).toFixed(0)}</div>
                </div>
              ))}
            </div>
          </div>

          <motion.div initial={{ scale: 0.5, opacity: 0 }} animate={{ scale: 1, opacity: 1 }}>
             <p className="text-white/90 text-lg mb-2">您最爱的领域是</p>
             <div className="bg-white/10 text-white inline-block px-6 py-2 rounded-full text-2xl font-bold mb-4 shadow-lg border border-white/30">
                {stats.topCategory[0]}
             </div>
             <p className="text-white/90 text-sm">
               占总支出的 {stats.totalSpent > 0 ? ((stats.topCategory[1] / stats.totalSpent) * 100).toFixed(1) : 0}%
             </p>
          </motion.div>
        </div>
      )
    },
    
    // 4. Trend & Habits
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <div className="text-white w-full px-8">
           <div className="flex items-center space-x-2 mb-6 opacity-80">
            <Activity className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">消费习惯</span>
          </div>

          <div className="h-48 w-full mb-8">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={stats.trendData ?? []}>
                <defs>
                  <linearGradient id="colorAmount" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#fff" stopOpacity={0.8}/>
                    <stop offset="95%" stopColor="#fff" stopOpacity={0}/>
                  </linearGradient>
                </defs>
                <RechartsTooltip 
                  contentStyle={{ backgroundColor: 'rgba(0,0,0,0.8)', border: 'none', borderRadius: '8px', color: '#fff' }}
                  labelStyle={{ color: '#ccc' }}
                />
              <Area type="monotone" dataKey="amount" stroke="#fff" fillOpacity={1} fill="url(#colorAmount)" />
              </AreaChart>
            </ResponsiveContainer>
          </div>

          <div className="mt-2">
            <div className="text-sm text-white/90 mb-2">{stats.heatmapLabel}</div>
            <div className="grid grid-cols-12 sm:grid-cols-8 gap-1">
              {(stats.heatmapGrid ?? []).map((cell, idx) => (
                <div
                  key={cell.date + idx}
                  title={`${format(parseISO(cell.date), 'MM-dd')}: 热度 ${Math.round((cell.intensity || 0) * 100)}%`}
                  className="w-full aspect-square rounded"
                  style={{ backgroundColor: toRGBA(accentColor, 0.08 + 0.72 * (cell.intensity || 0)) }}
                />
              ))}
            </div>
          </div>

          <motion.div initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }}>
             <div className="flex items-center space-x-4 mb-4">
               <div className="bg-white/20 p-3 rounded-xl">
                 <Clock className="w-6 h-6" />
               </div>
               <div>
                 <p className="text-white/90 text-sm">最活跃时段</p>
                 <p className="text-xl font-bold">{stats.peakHourStr ?? '未知'}</p>
               </div>
             </div>
             <div className="flex items-center space-x-4">
               <div className="bg-white/20 p-3 rounded-xl">
                 <TrendingUp className="w-6 h-6" />
               </div>
               <div>
                 <p className="text-white/90 text-sm">日均支出</p>
                 <p className="text-xl font-bold">¥{(stats.totalSpent / ((stats.trendData?.length ?? 1))).toFixed(0)}</p>
               </div>
             </div>
          </motion.div>
        </div>
      )
    },
    // 5. Peak Day
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <div className="text-white w-full px-8">
           <div className="flex items-center space-x-2 mb-12 opacity-80">
            <Calendar className="w-6 h-6" />
            <span className="text-sm font-medium tracking-wider">特殊时刻</span>
          </div>

          {stats.peakDay ? (
             <motion.div initial={{ y: 50, opacity: 0 }} animate={{ y: 0, opacity: 1 }}>
               <p className="text-white/90 text-lg mb-4">{stats.peakEmoji} 还记得这一天吗？</p>
               <h2 className="text-4xl font-bold mb-2">{stats.peakDay[0]}</h2>
               <p className="text-white/80 mb-8">那天您似乎格外豪爽</p>
               
               <div className="border-l-4 border-white/50 pl-4">
                 <p className="text-sm text-white/90">单日支出高达</p>
                 <p className="text-3xl font-bold">¥{stats.peakDay[1].toFixed(0)}</p>
               </div>
             </motion.div>
          ) : (
            <div className="text-2xl opacity-80">还没有足够的记录来分析您的巅峰时刻~</div>
          )}
        </div>
      )
    },
    // 6. Summary & Persona
    {
      bg: 'bg-[#8ED8EC]',
      content: (
        <div className="text-white w-full px-8 text-center">
           <motion.div 
             initial={{ scale: 0, rotate: -180 }} 
             animate={{ scale: 1, rotate: 0 }} 
             transition={{ type: 'spring', duration: 1 }}
             className="w-32 h-32 bg-gradient-to-tr from-yellow-400 to-orange-500 rounded-full mx-auto mb-8 flex items-center justify-center shadow-2xl shadow-orange-500/50"
           >
             <Award className="w-16 h-16 text-white" />
           </motion.div>

           <p className="text-white/70 text-sm tracking-widest uppercase mb-4">您的年度关键词</p>
           <motion.h1 
             initial={{ scale: 2, opacity: 0 }} 
             animate={{ scale: 1, opacity: 1 }}
             transition={{ delay: 0.5 }}
             className="text-5xl font-black text-white mb-12"
           >
             {stats.persona}
           </motion.h1>

           <div className="flex flex-col space-y-4 items-center">
             <motion.button
               whileHover={{ scale: 1.05 }}
               whileTap={{ scale: 0.95 }}
               onClick={() => navigate('/reports-center')}
               className="bg-white/10 text-white border border-white/30 px-8 py-3 rounded-full font-bold shadow-lg w-48 flex items-center justify-center space-x-2"
             >
               <span>退出报告</span>
               <ArrowRight className="w-4 h-4" />
             </motion.button>
             
             {!savedReport && (
               <motion.button
                 whileHover={{ scale: 1.05 }}
                 whileTap={{ scale: 0.95 }}
                 onClick={handleSaveReport}
                 disabled={isSaved}
                 className={`flex items-center justify-center space-x-2 px-8 py-3 rounded-full font-bold border w-48 transition-colors ${
                   isSaved 
                   ? 'bg-green-500/20 border-green-500 text-green-400 cursor-default' 
                   : 'border-white/30 text-white hover:bg-white/10'
                 }`}
               >
                 <Save className="w-4 h-4" />
                 <span>{isSaved ? '已保存' : '保存报告'}</span>
               </motion.button>
             )}
           </div>
        </div>
      )
    }
  ]

  const nextSlide = () => {
    if (step < slides.length - 1) {
      setStep(step + 1)
    }
  }

  // Auto-advance logic
  useEffect(() => {
    if (!autoPlay) return
    const timer = setTimeout(() => {
      if (step < slides.length - 1) {
        setStep(prev => prev + 1)
      }
    }, 5000)
    return () => clearTimeout(timer)
  }, [step, slides.length, autoPlay])

  // Auto fire confetti on last slide
  useEffect(() => {
    if (step === slides.length - 1) {
      const duration = 2200
      const end = Date.now() + duration
      const colors = ['#ffffff', '#8ED8EC', '#84F1BD', '#60A5FA']
      const frame = () => {
        confetti({ particleCount: isMobile ? 4 : 6, angle: 60, spread: 60, origin: { x: 0 }, colors })
        confetti({ particleCount: isMobile ? 4 : 6, angle: 120, spread: 60, origin: { x: 1 }, colors })
        confetti({ particleCount: isMobile ? 2 : 3, startVelocity: 40, spread: 140, origin: { y: 0.8 }, colors })
        if (Date.now() < end) requestAnimationFrame(frame)
      }
      frame()
    }
  }, [step, slides.length])

  return (
    <div className="fixed inset-0 z-50 overflow-hidden font-sans" style={{ backgroundImage: 'linear-gradient(180deg, #8ED8EC 0%, #84F1BD 100%)' }}>
      {/* Progress Bar */}
      <div className="absolute top-0 left-0 right-0 z-30 flex space-x-1 p-2">
        {slides.map((_, i) => (
          <div key={i} className="h-1 flex-1 bg-white/20 rounded-full overflow-hidden">
             <motion.div 
               className="h-full bg-white"
               initial={{ width: '0%' }}
               animate={{ width: i < step ? '100%' : i === step ? '100%' : '0%' }}
               transition={i === step && autoPlay ? { duration: 5, ease: 'linear' } : { duration: 0 }}
             />
          </div>
        ))}
      </div>

      <AnimatePresence mode="wait">
        <motion.div
          key={step}
          initial={{ opacity: 0, scale: 1.1 }}
          animate={{ opacity: 1, scale: 1 }}
          exit={{ opacity: 0, scale: 0.9 }}
          transition={{ duration: 0.5 }}
          className={`w-full h-full flex flex-col items-center ${isMobile ? 'justify-start pt-14 pb-10' : 'justify-center'} relative ${slides[step].bg}`}
          onClick={nextSlide}
        >
          <div className="absolute inset-0" style={{ backgroundImage: 'linear-gradient(180deg, #8ED8EC 0%, #84F1BD 100%)' }} />
          <motion.div className="absolute inset-0 pointer-events-none">
            {auroraBlobs.map((b, i) => (
              <motion.div
                key={`ab-${i}`}
                className="absolute rounded-[40%]"
                style={{
                  top: `${b.y}%`,
                  left: `${b.x}%`,
                  width: b.w,
                  height: b.h,
                  backgroundImage: `radial-gradient( 60% 80% at 30% 30%, ${toRGBA(b.c1, 0.28)}, transparent 70%), radial-gradient( 60% 80% at 70% 70%, ${toRGBA(b.c2, 0.22)}, transparent 70%)`,
                  filter: isMobile ? 'blur(28px)' : 'blur(40px)',
                  willChange: 'transform, opacity'
                }}
                initial={{ opacity: 0.55, rotate: b.rotate }}
                animate={{ x: [0, isMobile ? 18 : 30, isMobile ? -14 : -20, 0], y: [0, isMobile ? -20 : -28, isMobile ? 20 : 28, 0], opacity: [0.55, 0.8, 0.5, 0.55], rotate: [b.rotate, -b.rotate] }}
                transition={{ repeat: Infinity, duration: b.duration, delay: b.delay, ease: 'easeInOut' }}
              />
            ))}
            {particles.map((p, i) => (
              <motion.div
                key={`pt-${i}`}
                className="absolute rounded-full"
                style={{ top: `${p.y}%`, left: `${p.x}%`, width: p.size, height: p.size, backgroundColor: toRGBA(p.color, 0.35), willChange: 'transform, opacity' }}
                initial={{ opacity: 0.7 }}
                animate={{ x: [0, isMobile ? 18 : 24, isMobile ? -14 : -20, 0], y: [0, isMobile ? -20 : -26, isMobile ? 20 : 26, 0], opacity: [0.7, 0.95, 0.6, 0.7] }}
                transition={{ repeat: Infinity, duration: p.duration, delay: p.delay, ease: 'easeInOut' }}
              />
            ))}
          </motion.div>
          
          <div className="absolute top-6 right-6 z-20 flex items-center gap-2">
            <button
              onClick={(e) => { e.stopPropagation(); setExportOpen(true) }}
              className="p-2 bg-black/20 text-white rounded-full hover:bg-black/30 transition-colors backdrop-blur-sm"
              title="导出 / 分享"
            >
              <Download className="w-6 h-6" />
            </button>
            <button
              onClick={(e) => { e.stopPropagation(); navigate('/reports-center'); }}
              className="p-2 bg-black/20 text-white rounded-full hover:bg-black/30 transition-colors backdrop-blur-sm"
              title="退出"
            >
              <X className="w-6 h-6" />
            </button>
          </div>
          {/* AutoPlay Toggle */}
          <button
            onClick={(e) => { e.stopPropagation(); setAutoPlay(p => !p) }}
            className={`absolute top-6 left-6 px-3 py-1 rounded-full text-xs font-bold bg-white/10 text-white border border-white/30 z-20`}
          >
            {autoPlay ? '暂停自动播放' : '恢复自动播放'}
          </button>

          <div className="relative z-10 w-full px-3 sm:px-6 md:px-10 max-w-md sm:max-w-lg md:max-w-2xl lg:max-w-3xl">
            <motion.div
              initial={{ opacity: 0, y: 12 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.4 }}
              className={`rounded-3xl ${isMobile ? 'backdrop-blur-lg' : 'backdrop-blur-xl'} backdrop-brightness-95 border border-white/20 shadow-xl ${isMobile ? 'p-4' : 'p-6'} text-white max-h-[calc(100vh-96px)] overflow-y-auto no-scrollbar`}
              style={{ backgroundColor: 'rgba(236,239,244,0.20)', willChange: 'transform, opacity' }}
            >
              {slides[step].content}
            </motion.div>
          </div>
        </motion.div>
      </AnimatePresence>

      <AnimatePresence>
        {exportOpen && (
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            onClick={() => { if (!exportBusy) setExportOpen(false) }}
            className="fixed inset-0 z-[70] bg-black/30 backdrop-blur-sm flex items-center justify-center px-4"
          >
            <motion.div
              initial={{ opacity: 0, scale: 0.98, y: 12 }}
              animate={{ opacity: 1, scale: 1, y: 0 }}
              exit={{ opacity: 0, scale: 0.98, y: 12 }}
              onClick={(e) => e.stopPropagation()}
              className="w-full max-w-md bg-white/95 rounded-3xl shadow-2xl border border-white/40 overflow-hidden"
            >
              <div className="p-5 flex items-center justify-between">
                <div>
                  <div className="text-lg font-extrabold text-gray-900">导出长图</div>
                  <div className="text-xs text-gray-500 mt-1">{reportTitle}{reportPeriod ? ` · ${reportPeriod}` : ''}</div>
                </div>
                <button
                  onClick={() => setExportOpen(false)}
                  disabled={exportBusy}
                  className="p-2 rounded-full hover:bg-gray-100 text-gray-500 disabled:opacity-50"
                >
                  <X className="w-5 h-5" />
                </button>
              </div>

              <div className="px-5 pb-5 space-y-3">
                {exportError && (
                  <div className="p-3 rounded-xl bg-rose-50 text-rose-700 text-sm border border-rose-100 flex items-center">
                    <AlertTriangle className="w-4 h-4 mr-2" />
                    {exportError}
                  </div>
                )}

                <button
                  onClick={() => exportPoster('download')}
                  disabled={exportBusy}
                  className="w-full py-3 rounded-xl bg-gray-900 text-white font-bold flex items-center justify-center gap-2 disabled:opacity-60"
                >
                  <Download className="w-5 h-5" />
                  {exportBusy ? '正在生成...' : '保存到本地'}
                </button>

                <button
                  onClick={() => exportPoster('share')}
                  disabled={exportBusy}
                  className="w-full py-3 rounded-xl bg-indigo-600 text-white font-bold flex items-center justify-center gap-2 disabled:opacity-60"
                >
                  <Share2 className="w-5 h-5" />
                  {exportBusy ? '正在生成...' : '分享'}
                </button>

                <div className="text-xs text-gray-500 leading-relaxed">
                  {isNative ? '将通过系统分享菜单导出图片。' : '浏览器将下载图片；支持的浏览器可直接分享。'}
                </div>
              </div>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>

      <div className="fixed left-[-10000px] top-0 z-[-1] pointer-events-none">
        <div
          ref={posterRef}
          className="bg-white text-gray-900 rounded-3xl overflow-hidden"
          style={{ width: isMobile ? 390 : isTablet ? 520 : 620 }}
        >
          <div className="p-7 text-white" style={{ backgroundImage: 'linear-gradient(135deg, #60A5FA 0%, #34D399 100%)' }}>
            <div className="text-xs opacity-90">{reportPeriod}</div>
            <div className="text-2xl font-extrabold mt-2">{reportTitle}</div>
            <div className="mt-5 flex items-center gap-4">
              <CircularProgress
                value={Math.max(0, Math.min(100, stats.healthScore ?? 0))}
                max={100}
                size={92}
                strokeWidth={10}
                color={(stats.healthScore ?? 0) >= 80 ? '#34D399' : (stats.healthScore ?? 0) >= 60 ? '#FBBF24' : '#FB7185'}
                trackColor="rgba(255,255,255,0.25)"
                showValue
                textClassName="text-white"
              />
              <div className="flex-1 grid grid-cols-2 gap-3">
                <div className="p-3 rounded-2xl bg-white/15 border border-white/20">
                  <div className="text-xs opacity-80">本期支出</div>
                  <div className="text-lg font-extrabold mt-1">{formatMoney(stats.totalSpent)}</div>
                </div>
                <div className="p-3 rounded-2xl bg-white/15 border border-white/20">
                  <div className="text-xs opacity-80">本期收入</div>
                  <div className="text-lg font-extrabold mt-1">{formatMoney(stats.totalIncome)}</div>
                </div>
                <div className="p-3 rounded-2xl bg-white/15 border border-white/20">
                  <div className="text-xs opacity-80">净结余</div>
                  <div className="text-lg font-extrabold mt-1">{formatMoney(stats.totalIncome - stats.totalSpent)}</div>
                </div>
                <div className="p-3 rounded-2xl bg-white/15 border border-white/20">
                  <div className="text-xs opacity-80">交易笔数</div>
                  <div className="text-lg font-extrabold mt-1">{Math.round(stats.transactionCount).toLocaleString()}</div>
                </div>
              </div>
            </div>
          </div>

          <div className="p-7 space-y-6">
            {stats.compare && (
              <div className="p-4 rounded-2xl bg-gray-50 border border-gray-100">
                <div className="text-sm font-bold text-gray-900 mb-3">本期 vs 上期</div>
                <div className="grid grid-cols-3 gap-3">
                  <div className="p-3 rounded-xl bg-white border border-gray-100">
                    <div className="text-xs text-gray-500">支出</div>
                    <div className={`text-lg font-extrabold mt-1 ${stats.compare.delta.totalSpent <= 0 ? 'text-emerald-600' : 'text-rose-600'}`}>
                      {signNumber(stats.compare.delta.totalSpent)}
                    </div>
                    <div className="text-[11px] text-gray-500 mt-1">上期 {formatMoney(stats.compare.prev.totalSpent)}</div>
                  </div>
                  <div className="p-3 rounded-xl bg-white border border-gray-100">
                    <div className="text-xs text-gray-500">收入</div>
                    <div className={`text-lg font-extrabold mt-1 ${stats.compare.delta.totalIncome >= 0 ? 'text-emerald-600' : 'text-rose-600'}`}>
                      {signNumber(stats.compare.delta.totalIncome)}
                    </div>
                    <div className="text-[11px] text-gray-500 mt-1">上期 {formatMoney(stats.compare.prev.totalIncome)}</div>
                  </div>
                  <div className="p-3 rounded-xl bg-white border border-gray-100">
                    <div className="text-xs text-gray-500">净额</div>
                    <div className={`text-lg font-extrabold mt-1 ${stats.compare.delta.net >= 0 ? 'text-emerald-600' : 'text-rose-600'}`}>
                      {signNumber(stats.compare.delta.net)}
                    </div>
                    <div className="text-[11px] text-gray-500 mt-1">本期 {formatMoney(stats.totalIncome - stats.totalSpent)}</div>
                  </div>
                </div>
              </div>
            )}

            <div className="grid grid-cols-1 gap-4">
              <div className="p-4 rounded-2xl border border-gray-100">
                <div className="flex items-center justify-between mb-3">
                  <div className="text-sm font-bold text-gray-900">支出趋势</div>
                  <div className="text-xs text-gray-500">{(stats.trendData ?? []).length ? `${(stats.trendData ?? []).length} 天` : '暂无数据'}</div>
                </div>
                <div className="h-52 w-full">
                  <ResponsiveContainer width="100%" height="100%">
                    <AreaChart data={stats.trendData ?? []} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                      <defs>
                        <linearGradient id="posterTrend" x1="0" y1="0" x2="0" y2="1">
                          <stop offset="5%" stopColor={accentColor} stopOpacity={0.6}/>
                          <stop offset="95%" stopColor={accentColor} stopOpacity={0.05}/>
                        </linearGradient>
                      </defs>
                      <XAxis dataKey="date" hide />
                      <YAxis hide />
                      <Area type="monotone" dataKey="amount" stroke={accentColor} fill="url(#posterTrend)" strokeWidth={2} />
                    </AreaChart>
                  </ResponsiveContainer>
                </div>
              </div>

              <div className="grid grid-cols-2 gap-4">
                <div className="p-4 rounded-2xl border border-gray-100">
                  <div className="text-sm font-bold text-gray-900 mb-3">支出类别 Top5</div>
                  <div className="h-48 w-full">
                    <ResponsiveContainer width="100%" height="100%">
                      <RechartsPieChart>
                        <Pie data={stats.categoryData ?? []} cx="50%" cy="50%" innerRadius={42} outerRadius={70} dataKey="value">
                          {(stats.categoryData ?? []).map((entry: any, index: number) => (
                            <Cell key={`pc-${index}`} fill={entry.color} />
                          ))}
                        </Pie>
                      </RechartsPieChart>
                    </ResponsiveContainer>
                  </div>
                </div>

                <div className="p-4 rounded-2xl border border-gray-100">
                  <div className="text-sm font-bold text-gray-900 mb-3">健康评分拆解</div>
                  <div className="space-y-3">
                    {(stats.healthBreakdown ?? []).slice(0, 4).map((b: any) => (
                      <div key={`pb-${b.key}`}>
                        <div className="flex items-center justify-between text-xs text-gray-600 mb-1">
                          <span>{b.label}</span>
                          <span className="font-semibold text-gray-900">{Math.round(b.score)}</span>
                        </div>
                        <div className="w-full h-2 bg-gray-100 rounded-full overflow-hidden">
                          <div className="h-2 rounded-full" style={{ width: `${Math.max(0, Math.min(100, b.score))}%`, backgroundColor: accentColor }} />
                        </div>
                      </div>
                    ))}
                  </div>
                </div>
              </div>
            </div>
          </div>

          <div className="px-7 pb-7 text-[11px] text-gray-500">
            生成时间：{format(new Date(), 'yyyy-MM-dd HH:mm', { locale: zhCN })}
          </div>
        </div>
      </div>
    </div>
  )
}
