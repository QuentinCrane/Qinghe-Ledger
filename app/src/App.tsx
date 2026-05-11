import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom'
import { useEffect } from 'react'
import { supabase, isSupabaseConfigured } from './lib/supabase'
import { useAuthStore } from './stores/auth'
import { useUserStore } from './stores/user'
import ThemeController from './components/ThemeController'
import WidgetUpdater from './components/WidgetUpdater'
import Layout from './components/Layout'
import Home from './pages/Home'
import Wallets from './pages/Wallets'
import Budgets from './pages/Budgets'
import BudgetDetail from './pages/BudgetDetail'
import BudgetSettlement from './pages/BudgetSettlement'
import Analytics from './pages/Analytics'
import FinancialReport from './pages/FinancialReport'
import ReportsCenter from './pages/ReportsCenter'
import Goals from './pages/Goals'
import Transactions from './pages/Transactions'
import AddExpense from './pages/AddExpense'
import CalendarView from './pages/CalendarView'
import Login from './pages/Login'
import Register from './pages/Register'
import Admin from './pages/Admin'
import Settings from './pages/Settings'

function App() {
  const { setUser, isAuthenticated } = useAuthStore()

  useEffect(() => {
    // Check for local login session
    const localSession = localStorage.getItem('local_login_session')
    if (localSession) {
      const adminUser: any = { id: 'admin-local', email: 'local@user' }
      setUser(adminUser, 'local')
      
      // Ensure local profile exists
      const { profile, setProfile } = useUserStore.getState()
      if (!profile) {
         setProfile({
           username: '本地用户',
           avatar: '👤',
           setupCompleted: true
         })
      }
      return
    }

    if (!isSupabaseConfigured) return
    supabase.auth.getSession().then(({ data: { session } }) => {
      if (session?.user) {
        setUser(session.user, 'cloud')
      }
    })
    const { data: { subscription } } = supabase.auth.onAuthStateChange((_event, session) => {
      if (session?.user) {
        setUser(session.user, 'cloud')
      }
    })
    return () => subscription.unsubscribe()
  }, [setUser])

  return (
    <BrowserRouter>
      <ThemeController />
      <WidgetUpdater />
      <Routes>
        <Route path="/login" element={!isAuthenticated ? <Login /> : <Navigate to="/" />} />
        <Route path="/register" element={!isAuthenticated ? <Register /> : <Navigate to="/" />} />
        <Route path="/admin" element={<Admin />} />
        <Route path="/" element={isAuthenticated ? <Layout /> : <Navigate to="/login" />}>
          <Route index element={<Home />} />
          <Route path="wallets" element={<Wallets />} />
          <Route path="budgets" element={<Budgets />} />
          <Route path="budgets/:id" element={<BudgetDetail />} />
          <Route path="budgets/:id/settle" element={<BudgetSettlement />} />
          <Route path="goals" element={<Goals />} />
          <Route path="transactions" element={<Transactions />} />
          <Route path="calendar" element={<CalendarView />} />
          <Route path="analytics" element={<Analytics />} />
          <Route path="report" element={<FinancialReport />} />
          <Route path="reports-center" element={<ReportsCenter />} />
          <Route path="add-expense" element={<AddExpense />} />
          <Route path="settings" element={<Settings />} />
        </Route>
      </Routes>
    </BrowserRouter>
  )
}

export default App
