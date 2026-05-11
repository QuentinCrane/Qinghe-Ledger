import { create } from 'zustand'
import { persist } from 'zustand/middleware'

export interface LogEntry {
  id: string
  timestamp: number
  level: 'info' | 'warn' | 'error'
  message: string
  details?: any
}

interface LoggerState {
  logs: LogEntry[]
  addLog: (level: 'info' | 'warn' | 'error', message: string, details?: any) => void
  clearLogs: () => void
}

export const useLoggerStore = create<LoggerState>()(
  persist(
    (set, get) => ({
      logs: [],
      addLog: (level, message, details) => {
        const newLog: LogEntry = {
          id: Math.random().toString(36).substring(2, 9),
          timestamp: Date.now(),
          level,
          message,
          details
        }
        // Keep only last 100 logs to prevent storage overflow
        const currentLogs = get().logs
        const updatedLogs = [newLog, ...currentLogs].slice(0, 100)
        set({ logs: updatedLogs })
        
        // Also log to console
        if (level === 'error') {
            console.error(`[${level.toUpperCase()}] ${message}`, details)
        } else {
            console.log(`[${level.toUpperCase()}] ${message}`, details || '')
        }
      },
      clearLogs: () => set({ logs: [] })
    }),
    {
      name: 'app-logs',
    }
  )
)

export const logger = {
  info: (message: string, details?: any) => useLoggerStore.getState().addLog('info', message, details),
  warn: (message: string, details?: any) => useLoggerStore.getState().addLog('warn', message, details),
  error: (message: string, details?: any) => useLoggerStore.getState().addLog('error', message, details),
}
