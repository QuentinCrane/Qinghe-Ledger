import { create } from 'zustand'
import { persist } from 'zustand/middleware'

export interface Category {
  id: string
  name: string
  icon: string
  type: 'expense' | 'income'
  isCustom?: boolean
}

interface CategoryState {
  categories: Category[]
  setCategories: (categories: Category[]) => void
  addCategory: (category: Category) => void
  deleteCategory: (id: string) => void
  updateCategory: (id: string, updates: Partial<Category>) => void
  getCategoriesByType: (type: 'expense' | 'income') => Category[]
}

const defaultCategories: Category[] = [
  // Expense Categories
  { id: 'food', name: '餐饮', icon: '🍽️', type: 'expense' },
  { id: 'transport', name: '交通', icon: '🚗', type: 'expense' },
  { id: 'shopping', name: '购物', icon: '🛍️', type: 'expense' },
  { id: 'entertainment', name: '娱乐', icon: '🎬', type: 'expense' },
  { id: 'education', name: '教育', icon: '📚', type: 'expense' },
  { id: 'medical', name: '医疗', icon: '🏥', type: 'expense' },
  { id: 'clothing', name: '服装', icon: '👕', type: 'expense' },
  { id: 'housing', name: '住房', icon: '🏠', type: 'expense' },
  { id: 'other', name: '其他', icon: '📦', type: 'expense' },
  
  // Income Categories
  { id: 'salary', name: '工资', icon: '💰', type: 'income' },
  { id: 'bonus', name: '奖金', icon: '🎁', type: 'income' },
  { id: 'investment', name: '理财', icon: '📈', type: 'income' },
  { id: 'part_time', name: '兼职', icon: '⚡', type: 'income' },
  { id: 'gift', name: '红包', icon: '🧧', type: 'income' },
  { id: 'other_income', name: '其他收入', icon: '💎', type: 'income' }
]

export const useCategoryStore = create<CategoryState>()(
  persist(
    (set, get) => ({
      categories: defaultCategories,
      setCategories: (categories) => set({ categories }),
      addCategory: (category) => set((state) => ({ 
        categories: [...state.categories, { ...category, isCustom: true }] 
      })),
      deleteCategory: (id) => set((state) => ({
        categories: state.categories.filter(c => c.id !== id || !c.isCustom) // Only delete custom categories
      })),
      updateCategory: (id, updates) => set((state) => ({
        categories: state.categories.map(c => c.id === id ? { ...c, ...updates } : c)
      })),
      getCategoriesByType: (type) => get().categories.filter(c => c.type === type)
    }),
    {
      name: 'category-storage',
    }
  )
)
