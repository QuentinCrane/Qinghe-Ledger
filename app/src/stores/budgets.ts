import { create } from 'zustand'
import { persist } from 'zustand/middleware'

export interface Budget {
  id: string
  user_id: string
  name: string
  total_amount: number
  period: string
  start_date?: string
  end_date?: string
  status?: 'active' | 'archived'
  archived_at?: string
  created_at: string
}

export interface BudgetAllocation {
  date: string // YYYY-MM-DD
  amount: number
}

export interface BudgetItem {
  id: string
  budget_id: string
  name: string
  budget_amount: number
  spent_amount: number
  pending_reimbursement_amount?: number
  category?: string
  icon?: string
  color?: string
  created_at: string
  calculation_type?: 'manual' | 'formula' | 'calendar'
  formula_params?: {
    days: number
    daily_cost: number
  }
  allocations?: BudgetAllocation[]
}

interface BudgetState {
  budgets: Budget[]
  currentBudget: Budget | null
  budgetItems: BudgetItem[]
  setBudgets: (budgets: Budget[]) => void
  addBudget: (budget: Budget) => void
  setCurrentBudget: (budget: Budget | null) => void
  setBudgetItems: (items: BudgetItem[]) => void
  addBudgetItem: (item: BudgetItem) => void
  updateBudgetItemSpent: (id: string, spent: number) => void
  updateBudgetItem: (id: string, updates: Partial<BudgetItem>) => void
  updateBudget: (id: string, updates: Partial<Budget>) => void
}

export const useBudgetStore = create<BudgetState>()(
  persist(
    (set) => ({
      budgets: [],
      currentBudget: null,
      budgetItems: [],
      setBudgets: (budgets) => set({ budgets }),
      addBudget: (budget) => set((state) => ({ budgets: [...state.budgets, budget] })),
      updateBudget: (id, updates) => set((state) => ({
        budgets: state.budgets.map(budget => 
          budget.id === id ? { ...budget, ...updates } : budget
        ),
        currentBudget: state.currentBudget?.id === id 
          ? { ...state.currentBudget, ...updates } 
          : state.currentBudget
      })),
      setCurrentBudget: (budget) => set({ currentBudget: budget }),
      setBudgetItems: (items) => set({ budgetItems: items }),
      addBudgetItem: (item) => set((state) => ({ budgetItems: [...state.budgetItems, item] })),
      updateBudgetItemSpent: (id, spent) => set((state) => ({
        budgetItems: state.budgetItems.map(item =>
          item.id === id ? { ...item, spent_amount: spent } : item
        )
      })),
      updateBudgetItem: (id, updates) => set((state) => ({
        budgetItems: state.budgetItems.map(item =>
          item.id === id ? { ...item, ...updates } : item
        )
      }))
    }),
    {
      name: 'budget-storage',
    }
  )
)
