import { Budget, BudgetItem } from '../stores/budgets'
import { Expense } from '../stores/expenses'
import { startOfMonth, endOfMonth, startOfYear, endOfYear, isWithinInterval, parseISO } from 'date-fns'

export function getExpenseBudgetImpact(expense: Expense): number {
  if (expense.type !== 'expense') return 0
  const reimbursed = expense.pending_reimbursement_status === 'reimbursed'
    ? Math.max(0, Math.min(expense.pending_reimbursement_amount || 0, expense.amount))
    : 0
  return Math.max(0, expense.amount - reimbursed)
}

export function calculateItemSpent(
  item: BudgetItem, 
  budget: Budget, 
  expenses: Expense[],
  targetDate: Date = new Date()
): number {
  // Filter expenses for this item
  const itemExpenses = expenses.filter(e => e.type === 'expense' && e.budget_item_id === item.id)
  
  return itemExpenses.reduce((total, expense) => {
    const expenseDate = parseISO(expense.expense_date)
    
    let isValid = false
    
    if (budget.period === 'custom') {
      if (budget.start_date && budget.end_date) {
        isValid = isWithinInterval(expenseDate, {
          start: parseISO(budget.start_date),
          end: parseISO(budget.end_date)
        })
      }
    } else if (budget.period === 'monthly') {
      const start = startOfMonth(targetDate)
      const end = endOfMonth(targetDate)
      isValid = isWithinInterval(expenseDate, { start, end })
    } else if (budget.period === 'yearly') {
      const start = startOfYear(targetDate)
      const end = endOfYear(targetDate)
      isValid = isWithinInterval(expenseDate, { start, end })
    } else {
      // Default to true if no period specified? Or false?
      // Let's assume all time if unknown, but better to be strict.
      isValid = true
    }
    
    return isValid ? total + getExpenseBudgetImpact(expense) : total
  }, 0)
}

export function calculateBudgetSpent(
  budget: Budget, 
  items: BudgetItem[], 
  expenses: Expense[],
  targetDate: Date = new Date()
): number {
  // 1. Calculate sum of all budget items
  const relatedItems = items.filter(i => i.budget_id === budget.id)
  const itemsTotal = relatedItems.reduce((total, item) => {
    return total + calculateItemSpent(item, budget, expenses, targetDate)
  }, 0)

  // 2. Calculate expenses directly linked to the budget but NOT to any item (General expenses)
  const generalExpenses = expenses.filter(e => 
    e.type === 'expense' && e.budget_id === budget.id && !e.budget_item_id
  )
  
  const generalTotal = generalExpenses.reduce((total, expense) => {
    // We still need to verify date validity just in case, although budget_id link implies intent
    // But let's check if it matches the budget period to be safe and consistent
    const expenseDate = parseISO(expense.expense_date)
    let isValid = false
    
    if (budget.period === 'custom') {
      if (budget.start_date && budget.end_date) {
        isValid = isWithinInterval(expenseDate, {
          start: parseISO(budget.start_date),
          end: parseISO(budget.end_date)
        })
      }
    } else if (budget.period === 'monthly') {
      const start = startOfMonth(targetDate)
      const end = endOfMonth(targetDate)
      isValid = isWithinInterval(expenseDate, { start, end })
    } else if (budget.period === 'yearly') {
      const start = startOfYear(targetDate)
      const end = endOfYear(targetDate)
      isValid = isWithinInterval(expenseDate, { start, end })
    } else {
      isValid = true
    }
    
    return isValid ? total + getExpenseBudgetImpact(expense) : total
  }, 0)

  return itemsTotal + generalTotal
}
