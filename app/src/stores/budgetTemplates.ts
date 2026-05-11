import { create } from 'zustand'
import { persist } from 'zustand/middleware'
import { BudgetItem } from './budgets'

export interface BudgetTemplate {
  id: string
  name: string
  items: Omit<BudgetItem, 'id' | 'budget_id' | 'spent_amount' | 'created_at'>[]
  totalAmount: number
}

interface BudgetTemplateState {
  templates: BudgetTemplate[]
  setTemplates: (templates: BudgetTemplate[]) => void
  addTemplate: (template: BudgetTemplate) => void
  deleteTemplate: (id: string) => void
  updateTemplate: (id: string, updates: Partial<BudgetTemplate>) => void
}

export const useBudgetTemplateStore = create<BudgetTemplateState>()(
  persist(
    (set) => ({
      templates: [],
      setTemplates: (templates) => set({ templates }),
      addTemplate: (template) => set((state) => ({ 
        templates: [...state.templates, template] 
      })),
      deleteTemplate: (id) => set((state) => ({ 
        templates: state.templates.filter(t => t.id !== id) 
      })),
      updateTemplate: (id, updates) => set((state) => ({
        templates: state.templates.map(t => t.id === id ? { ...t, ...updates } : t)
      }))
    }),
    {
      name: 'budget-template-storage',
    }
  )
)