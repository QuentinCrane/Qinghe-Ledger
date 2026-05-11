import { create } from 'zustand'
import { persist } from 'zustand/middleware'

export interface Expense {
  id: string
  wallet_id: string
  budget_id?: string | null
  budget_item_id: string | null
  amount: number
  description: string
  expense_date: string
  created_at: string
  type: 'expense' | 'income'
  category?: string
  is_pending_reimbursement?: boolean
  pending_reimbursement_amount?: number
  pending_reimbursement_status?: 'pending' | 'reimbursed'
  reimbursed_at?: string
  reimburse_wallet_id?: string
}

interface ExpenseState {
  expenses: Expense[]
  setExpenses: (expenses: Expense[]) => void
  addExpense: (expense: Expense) => void
  updateExpense: (expense: Expense) => void
  patchExpense: (id: string, updates: Partial<Expense>) => void
  deleteExpense: (id: string) => void
}

export const useExpenseStore = create<ExpenseState>()(
  persist(
    (set) => ({
      expenses: [],
      setExpenses: (expenses) => set({ expenses }),
      addExpense: (expense) => set((state) => ({ expenses: [expense, ...state.expenses] })),
      updateExpense: (updatedExpense) => set((state) => ({
        expenses: state.expenses.map((e) => (e.id === updatedExpense.id ? updatedExpense : e))
      })),
      patchExpense: (id, updates) => set((state) => ({
        expenses: state.expenses.map((e) => (e.id === id ? { ...e, ...updates } : e))
      })),
      deleteExpense: (id) => set((state) => ({
        expenses: state.expenses.filter(expense => expense.id !== id)
      }))
    }),
    {
      name: 'expense-storage',
    }
  )
)
