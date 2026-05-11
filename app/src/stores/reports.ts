import { create } from 'zustand'
import { persist } from 'zustand/middleware'

export interface ReportStats {
  totalSpent: number
  totalIncome: number
  transactionCount: number
  topCategory: [string, number]
  peakDay: [string, number] | undefined
  persona: string
  healthScore?: number
  healthBreakdown?: { key: string; label: string; score: number; detail: string }[]
  compare?: {
    prev: {
      totalSpent: number
      totalIncome: number
      transactionCount: number
    }
    delta: {
      totalSpent: number
      totalIncome: number
      transactionCount: number
      net: number
    }
  }
  trendData?: { date: string; amount: number }[]
  peakHourStr?: string
  categoryData?: { name: string; value: number; color: string }[]
  categoryCountData?: { name: string; count: number; color?: string }[]
  monthIntensity?: number[]
}

export interface Report {
  id: string
  title: string
  period: string // e.g., "2024", "2024-12"
  type?: 'year' | 'month' | 'custom'
  dateRange?: { start: string; end: string }
  generatedAt: string
  stats: ReportStats
}

interface ReportState {
  reports: Report[]
  addReport: (report: Report) => void
  deleteReport: (id: string) => void
  clearReports: () => void
  setReports: (reports: Report[]) => void
}

export const useReportStore = create<ReportState>()(
  persist(
    (set) => ({
      reports: [],
      addReport: (report) => set((state) => ({ 
        reports: [report, ...state.reports.filter(r => r.id !== report.id)] 
      })),
      deleteReport: (id) => set((state) => ({ 
        reports: state.reports.filter(r => r.id !== id) 
      })),
      clearReports: () => set({ reports: [] }),
      setReports: (reports) => set({ reports })
    }),
    {
      name: 'report-storage',
    }
  )
)
