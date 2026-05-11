import { useEffect } from 'react';
import { useBudgetStore } from '../stores/budgets';
import { useExpenseStore } from '../stores/expenses';
import { useGoalStore } from '../stores/goals';
import WidgetBridge from '../plugins/WidgetBridge';
import { startOfMonth, endOfMonth, isWithinInterval, differenceInDays, getDaysInMonth, parseISO, format } from 'date-fns';
import { Capacitor } from '@capacitor/core';
import { useNavigate } from 'react-router-dom';
import { getExpenseBudgetImpact } from '../utils/budgetUtils';

export default function WidgetUpdater() {
  const budgets = useBudgetStore(state => state.budgets);
  const budgetItems = useBudgetStore(state => state.budgetItems);
  const expenses = useExpenseStore(state => state.expenses);
  const goals = useGoalStore(state => state.goals);
  const navigate = useNavigate();

  useEffect(() => {
    if (!Capacitor.isNativePlatform()) return;

    const checkShortcut = async () => {
      try {
        const { shortcut } = await WidgetBridge.checkShortcut();
        if (shortcut === 'add_expense') {
          navigate('/add-expense');
        }
      } catch (error) {
        console.error('Shortcut check failed:', error);
      }
    };

    checkShortcut();

    const handleVisibilityChange = () => {
      if (document.visibilityState === 'visible') {
        checkShortcut();
      }
    };

    document.addEventListener('visibilitychange', handleVisibilityChange);
    return () => document.removeEventListener('visibilitychange', handleVisibilityChange);
  }, [navigate]);

  useEffect(() => {
    const updateWidget = async () => {
      if (!Capacitor.isNativePlatform()) return;

      try {
        const now = new Date();
        const currentMonthInterval = {
          start: startOfMonth(now),
          end: endOfMonth(now)
        };

        // 1. Determine the "Current" budget for this month
        const activeBudget = budgets.find(b => b.period === 'monthly') || budgets[0];

        const monthlyExpenses = expenses.filter(e => 
          isWithinInterval(parseISO(e.expense_date), currentMonthInterval)
        );

        const totalExpense = monthlyExpenses.reduce((sum, e) => sum + getExpenseBudgetImpact(e), 0);
          
        const totalIncome = monthlyExpenses
          .filter(e => e.type === 'income')
          .reduce((sum, e) => sum + e.amount, 0);

        const totalBudget = activeBudget?.total_amount || 0;
        const remaining = totalBudget - totalExpense;
        const percent = totalBudget > 0 ? Math.round((totalExpense / totalBudget) * 100) : 0;

        // Daily Allowance Logic
        const daysInMonth = getDaysInMonth(now);
        const dayOfMonth = now.getDate();
        const daysRemaining = daysInMonth - dayOfMonth + 1; // Include today
        const dailyAllowance = daysRemaining > 0 ? (remaining / daysRemaining) : 0;

        // Recent Transactions (Last 3)
        const sortedExpenses = [...expenses].sort((a, b) => 
          new Date(b.expense_date).getTime() - new Date(a.expense_date).getTime()
        );
        const recentTransactions = sortedExpenses.slice(0, 3).map(e => ({
          title: e.description || e.category,
          amount: e.amount.toFixed(2),
          date: format(new Date(e.expense_date), 'MM-dd'),
          type: e.type
        }));

        // Top Categories
        const categoryMap = new Map<string, number>();
        monthlyExpenses.filter(e => e.type === 'expense').forEach(e => {
          const name = e.category || (e.budget_item_id ? (budgetItems.find(i => i.id === e.budget_item_id)?.name || '') : '') || '其他';
          const current = categoryMap.get(name) || 0;
          categoryMap.set(name, current + getExpenseBudgetImpact(e));
        });
        const sortedCategories = Array.from(categoryMap.entries())
          .sort((a, b) => b[1] - a[1])
          .slice(0, 3)
          .map(([name, amount]) => ({
            name,
            amount: amount.toFixed(2),
            percent: totalExpense > 0 ? Math.round((amount / totalExpense) * 100) : 0
          }));

        // Savings Goal (Total Progress)
        const totalTarget = goals.reduce((sum, g) => sum + g.target_amount, 0);
        const totalSaved = goals.reduce((sum, g) => sum + g.current_amount, 0);
        const savingsPercent = totalTarget > 0 ? Math.round((totalSaved / totalTarget) * 100) : 0;
        const firstGoal = goals.length > 0 ? goals[0] : null;

        const data = {
          total: totalBudget.toFixed(2),
          remaining: remaining.toFixed(2),
          expense: totalExpense.toFixed(2),
          income: totalIncome.toFixed(2),
          percent: Math.min(percent, 100),
          dailyAllowance: dailyAllowance.toFixed(2),
          daysRemaining: daysRemaining,
          recentTransactions: JSON.stringify(recentTransactions),
          topCategories: JSON.stringify(sortedCategories),
          savings: {
            totalSaved: totalSaved.toFixed(2),
            totalTarget: totalTarget.toFixed(2),
            percent: Math.min(savingsPercent, 100),
            topGoalName: firstGoal?.name || '无目标',
            topGoalSaved: firstGoal?.current_amount.toFixed(2) || '0.00',
            topGoalTarget: firstGoal?.target_amount.toFixed(2) || '0.00',
            topGoalPercent: firstGoal ? Math.min(Math.round((firstGoal.current_amount / firstGoal.target_amount) * 100), 100) : 0
          }
        };

        // Use the Native Bridge to save data and trigger immediate update
        await WidgetBridge.updateWidgetData(data);
        
      } catch (error) {
        console.error('Widget update failed:', error);
      }
    };

    updateWidget();
  }, [budgets, budgetItems, expenses, goals]);

  return null;
}
