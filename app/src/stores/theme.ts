import { create } from 'zustand'
import { persist } from 'zustand/middleware'

export type ThemeMode = 'light' | 'dark' | 'system' | 'time'
export type ThemeIntensity = 'bold' | 'subtle'
export type LayoutDensity = 'standard' | 'compact'
export type Currency = 'CNY' | 'USD' | 'EUR' | 'GBP' | 'JPY'
export type ThemeColor = 'emerald' | 'indigo' | 'violet' | 'amber' | 'rose' | 'blue' | 'cyan' | 'teal' | 'lime' | 'orange' | 'pink' | 'slate'

export const themeColors: Record<ThemeColor, Record<number, string>> = {
  emerald: { 50: '#ecfdf5', 100: '#d1fae5', 200: '#a7f3d0', 300: '#6ee7b7', 400: '#34d399', 500: '#10b981', 600: '#059669', 700: '#047857', 800: '#065f46', 900: '#064e3b', 950: '#022c22' },
  indigo: { 50: '#eef2ff', 100: '#e0e7ff', 200: '#c7d2fe', 300: '#a5b4fc', 400: '#818cf8', 500: '#6366f1', 600: '#4f46e5', 700: '#4338ca', 800: '#3730a3', 900: '#312e81', 950: '#1e1b4b' },
  violet: { 50: '#f5f3ff', 100: '#ede9fe', 200: '#ddd6fe', 300: '#c4b5fd', 400: '#a78bfa', 500: '#8b5cf6', 600: '#7c3aed', 700: '#6d28d9', 800: '#5b21b6', 900: '#4c1d95', 950: '#2e1065' },
  amber: { 50: '#fffbeb', 100: '#fef3c7', 200: '#fde68a', 300: '#fcd34d', 400: '#fbbf24', 500: '#f59e0b', 600: '#d97706', 700: '#b45309', 800: '#92400e', 900: '#78350f', 950: '#451a03' },
  rose:   { 50: '#fff1f2', 100: '#ffe4e6', 200: '#fecdd3', 300: '#fda4af', 400: '#fb7185', 500: '#f43f5e', 600: '#e11d48', 700: '#be123c', 800: '#9f1239', 900: '#881337', 950: '#4c0519' },
  blue:   { 50: '#eff6ff', 100: '#dbeafe', 200: '#bfdbfe', 300: '#93c5fd', 400: '#60a5fa', 500: '#3b82f6', 600: '#2563eb', 700: '#1d4ed8', 800: '#1e40af', 900: '#1e3a8a', 950: '#172554' },
  cyan:   { 50: '#ecfeff', 100: '#cffafe', 200: '#a5f3fc', 300: '#67e8f9', 400: '#22d3ee', 500: '#06b6d4', 600: '#0891b2', 700: '#0e7490', 800: '#155e75', 900: '#164e63', 950: '#083344' },
  teal:   { 50: '#f0fdfa', 100: '#ccfbf1', 200: '#99f6e4', 300: '#5eead4', 400: '#2dd4bf', 500: '#14b8a6', 600: '#0d9488', 700: '#0f766e', 800: '#115e59', 900: '#134e4a', 950: '#042f2e' },
  lime:   { 50: '#f7fee7', 100: '#ecfccb', 200: '#d9f99d', 300: '#bef264', 400: '#a3e635', 500: '#84cc16', 600: '#65a30d', 700: '#4d7c0f', 800: '#3f6212', 900: '#365314', 950: '#1a2e05' },
  orange: { 50: '#fff7ed', 100: '#ffedd5', 200: '#fed7aa', 300: '#fdba74', 400: '#fb923c', 500: '#f97316', 600: '#ea580c', 700: '#c2410c', 800: '#9a3412', 900: '#7c2d12', 950: '#431407' },
  pink:   { 50: '#fdf2f8', 100: '#fce7f3', 200: '#fbcfe8', 300: '#f9a8d4', 400: '#f472b6', 500: '#ec4899', 600: '#db2777', 700: '#be185d', 800: '#9d174d', 900: '#831843', 950: '#500724' },
  slate:  { 50: '#f8fafc', 100: '#f1f5f9', 200: '#e2e8f0', 300: '#cbd5e1', 400: '#94a3b8', 500: '#64748b', 600: '#475569', 700: '#334155', 800: '#1f2937', 900: '#0f172a', 950: '#020617' },
}

interface ThemeState {
  themeMode: ThemeMode
  themeColor: ThemeColor
  themeIntensity: ThemeIntensity
  layoutDensity: LayoutDensity
  soundEnabled: boolean
  privacyMode: boolean
  weekStart: 0 | 1
  currency: Currency

  // Time range for time-based dark mode (default 18:00 to 06:00)
  darkStartTime: string
  darkEndTime: string
  setDarkTimeRange: (start: string, end: string) => void

  setThemeMode: (mode: ThemeMode) => void
  setThemeColor: (color: ThemeColor) => void
  setThemeIntensity: (intensity: ThemeIntensity) => void
  setLayoutDensity: (density: LayoutDensity) => void
  toggleSound: () => void
  togglePrivacyMode: () => void
  toggleWeekStart: () => void
  setCurrency: (cur: Currency) => void

  // Convenience for Settings page
  isDarkMode: boolean
  toggleDarkMode: () => void
}

export const useThemeStore = create<ThemeState>()(
  persist(
    (set, get) => ({
      themeMode: 'system',
      themeColor: 'emerald',
      themeIntensity: 'bold',
      layoutDensity: 'standard',
      soundEnabled: true,
      privacyMode: false,
      weekStart: 1,
      currency: 'CNY',

      darkStartTime: '18:00',
      darkEndTime: '06:00',
      setDarkTimeRange: (start, end) => set({ darkStartTime: start, darkEndTime: end }),

      setThemeMode: (mode) => set({ themeMode: mode, isDarkMode: mode === 'dark' }),
      setThemeColor: (color) => set({ themeColor: color }),
      setThemeIntensity: (intensity) => set({ themeIntensity: intensity }),
      setLayoutDensity: (density) => set({ layoutDensity: density }),
      toggleSound: () => set({ soundEnabled: !get().soundEnabled }),
      togglePrivacyMode: () => set({ privacyMode: !get().privacyMode }),
      toggleWeekStart: () => set({ weekStart: get().weekStart === 1 ? 0 : 1 }),
      setCurrency: (cur) => set({ currency: cur }),

      isDarkMode: false,
      toggleDarkMode: () => {
        const current = get().themeMode
        const next = current === 'dark' ? 'light' : 'dark'
        set({ themeMode: next, isDarkMode: next === 'dark' })
      },
    }),
    {
      name: 'theme-storage',
    }
  )
)
