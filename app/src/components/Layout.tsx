import { Outlet, Link, useLocation } from 'react-router-dom'
import { useState } from 'react'
import { motion, AnimatePresence } from 'framer-motion'
import { useAuthStore } from '../stores/auth'
import { useUserStore } from '../stores/user'
import { supabase, isSupabaseConfigured } from '../lib/supabase'
import { 
  Wallet, 
  PieChart, 
  TrendingUp, 
  PlusCircle, 
  Menu, 
  X, 
  LogOut,
  User,
  Target,
  List,
  Calendar,
  Settings
} from 'lucide-react'

const navigation = [
  { name: '首页', href: '/', icon: PieChart },
  { name: '钱包管理', href: '/wallets', icon: Wallet },
  { name: '预算计划', href: '/budgets', icon: TrendingUp },
  { name: '账单流水', href: '/transactions', icon: List },
  { name: '日历视图', href: '/calendar', icon: Calendar },
  { name: '存钱目标', href: '/goals', icon: Target },
  { name: '数据分析', href: '/analytics', icon: TrendingUp },
  { name: '快速记账', href: '/add-expense', icon: PlusCircle },
  { name: '设置', href: '/settings', icon: Settings },
]

export default function Layout() {
  const [sidebarOpen, setSidebarOpen] = useState(false)
  const [touchStart, setTouchStart] = useState<{x: number, y: number} | null>(null)
  const [touchEnd, setTouchEnd] = useState<{x: number, y: number} | null>(null)

  // Minimum swipe distance
  const minSwipeDistance = 50
  // Edge swipe threshold (increase for easier access)
  const edgeSwipeThreshold = 120

  const onTouchStart = (e: React.TouchEvent) => {
    setTouchEnd(null) 
    setTouchStart({
      x: e.targetTouches[0].clientX,
      y: e.targetTouches[0].clientY
    })
  }

  const onTouchMove = (e: React.TouchEvent) => {
    setTouchEnd({
      x: e.targetTouches[0].clientX,
      y: e.targetTouches[0].clientY
    })
  }

  const onTouchEnd = () => {
    if (!touchStart || !touchEnd) return
    
    const distanceX = touchStart.x - touchEnd.x
    const distanceY = touchStart.y - touchEnd.y
    const isHorizontal = Math.abs(distanceX) > Math.abs(distanceY)

    if (!isHorizontal) return // Ignore vertical swipes (scrolling)

    const isLeftSwipe = distanceX > minSwipeDistance
    const isRightSwipe = distanceX < -minSwipeDistance

    if (isLeftSwipe && sidebarOpen) {
      setSidebarOpen(false)
    }
    // Allow right swipe from the left edge to open sidebar
    if (isRightSwipe && !sidebarOpen && touchStart.x < edgeSwipeThreshold) { 
      setSidebarOpen(true)
    }
  }

  const [showBanner, setShowBanner] = useState(() => {
    const saved = localStorage.getItem('localModeBannerDismissed')
    return saved ? JSON.parse(saved) === false : true
  })
  const { user, logout, loginMode } = useAuthStore()
  const { profile } = useUserStore()
  const location = useLocation()

  const handleDismissBanner = () => {
    setShowBanner(false)
    localStorage.setItem('localModeBannerDismissed', 'true')
  }

  const handleLogout = async () => {
    await supabase.auth.signOut()
    logout()
  }

  return (
    <div 
      className="h-screen flex bg-gray-50 dark:bg-gray-900"
      onTouchStart={onTouchStart}
      onTouchMove={onTouchMove}
      onTouchEnd={onTouchEnd}
    >
      {/* 移动端侧边栏遮罩 */}
      {sidebarOpen && (
        <div className="fixed inset-0 z-40 lg:hidden">
          <div className="fixed inset-0 bg-gray-600 bg-opacity-75" onClick={() => setSidebarOpen(false)} />
        </div>
      )}

      {/* 侧边栏 */}
      <div 
        className={`${sidebarOpen ? 'translate-x-0' : '-translate-x-full'} fixed inset-y-0 left-0 z-50 w-64 bg-white dark:bg-gray-800 shadow-lg transition-transform duration-300 ease-in-out lg:translate-x-0 lg:static lg:inset-0 border-r dark:border-gray-700`}
        style={{ paddingTop: 'env(safe-area-inset-top)' }}
      >
        <div className="flex items-center justify-between h-16 px-4 border-b border-gray-200 dark:border-gray-700">
          <div className="flex items-center">
            <img src="/logo.svg" alt="Logo" className="h-8 w-8 mr-2 rounded-md" />
            <h1 className="text-xl font-semibold text-gray-900 dark:text-white">青荷记账</h1>
          </div>
          <button
            onClick={() => setSidebarOpen(false)}
            className="lg:hidden p-2 rounded-md text-gray-400 hover:text-gray-500"
          >
            <X className="h-6 w-6" />
          </button>
        </div>
        
        <nav className="mt-5 px-2">
          {navigation.map((item) => {
            const isActive = location.pathname === item.href
            return (
              <Link
                key={item.name}
                to={item.href}
                className={`${
                isActive
                  ? 'bg-primary-50 dark:bg-primary-900/30 text-primary-700 dark:text-primary-400 border-primary-200 dark:border-primary-800'
                  : 'text-gray-600 dark:text-gray-400 hover:bg-gray-50 dark:hover:bg-gray-700 hover:text-gray-900 dark:hover:text-white border-transparent'
              } group flex items-center px-2 py-2 text-sm font-medium rounded-md border mb-1`}
            >
              <item.icon className={`${
                isActive ? 'text-primary-500' : 'text-gray-400'
              } mr-3 h-5 w-5`} />
                {item.name}
              </Link>
            )
          })}
        </nav>

        {/* 用户信息 */}
        <div className="absolute bottom-0 left-0 right-0 p-4 border-t border-gray-200 dark:border-gray-700 bg-gray-50 dark:bg-gray-800/50">
          <div className="flex items-center">
            <div className="flex-shrink-0 relative">
              {profile?.avatar ? (
                 <span className="text-3xl">{profile.avatar}</span>
              ) : (
                 <User className="h-8 w-8 text-gray-400" />
              )}
              {loginMode === 'local' && (
                <div className="absolute -bottom-1 -right-1 bg-gray-800 text-white text-[10px] px-1 rounded border border-white dark:border-gray-700">
                  Local
                </div>
              )}
            </div>
            <div className="ml-3 flex-1">
              <p className="text-sm font-medium text-gray-700 dark:text-gray-200">{profile?.username || user?.email || '用户'}</p>
              <button
                onClick={handleLogout}
                className="text-xs text-gray-500 dark:text-gray-400 hover:text-gray-700 dark:hover:text-gray-200 flex items-center"
              >
                <LogOut className="h-3 w-3 mr-1" />
                退出登录
              </button>
            </div>
          </div>
        </div>
      </div>

      {/* 主内容区 */}
      <div className="flex-1 flex flex-col overflow-hidden">
        {/* 顶部导航栏 */}
        <div 
          className="lg:hidden bg-white dark:bg-gray-800 shadow-sm border-b dark:border-gray-700"
          style={{ paddingTop: 'env(safe-area-inset-top)' }}
        >
          <div className="flex items-center justify-between h-16 px-4">
            <button
              onClick={() => setSidebarOpen(true)}
              className="p-2 rounded-md text-gray-400 hover:text-gray-500 dark:hover:text-gray-300"
            >
              <Menu className="h-6 w-6" />
            </button>
            <div className="flex items-center">
              <img src="/logo.svg" alt="Logo" className="h-8 w-8 mr-2 rounded-md" />
              <h1 className="text-lg font-semibold text-gray-900 dark:text-white">青荷记账</h1>
            </div>
            <div className="w-10" />
          </div>
        </div>

        {/* 页面内容 */}
        <main className="flex-1 overflow-y-auto">
          <div className="py-6">
            <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
              {!isSupabaseConfigured && showBanner && (
                <div className="mb-4 rounded-md border border-yellow-200 bg-yellow-50 px-4 py-3 text-sm text-yellow-800 flex items-center justify-between shadow-sm animate-in fade-in slide-in-from-top-2">
                  <span>当前为本地演示模式：未配置后端，数据操作将以空数据显示或受限。</span>
                  <button 
                    onClick={handleDismissBanner}
                    className="p-1 hover:bg-yellow-100 rounded-full transition-colors"
                    title="关闭提醒"
                  >
                    <X className="h-4 w-4 text-yellow-600" />
                  </button>
                </div>
              )}
              <Outlet />
            </div>
          </div>
        </main>
      </div>

      {/* Global FAB */}
      <AnimatePresence>
        {location.pathname !== '/add-expense' && 
         location.pathname !== '/report' && 
         location.pathname !== '/reports-center' && 
         !location.pathname.includes('/settle') && (
          <motion.div
            initial={{ scale: 0, opacity: 0 }}
            animate={{ scale: 1, opacity: 1 }}
            exit={{ scale: 0, opacity: 0 }}
            className="fixed bottom-8 right-8 z-50"
          >
            <Link
              to="/add-expense"
              className="relative flex items-center justify-center w-14 h-14 bg-primary-600 text-white rounded-full shadow-lg hover:bg-primary-700 hover:shadow-xl transition-all duration-300"
            >
              <PlusCircle className="h-8 w-8" />
              {!isSupabaseConfigured && (
                <div className="absolute -top-1 -right-1 bg-gradient-to-br from-yellow-300 to-yellow-500 text-yellow-900 text-[10px] font-black px-1.5 py-0.5 rounded-[4px] shadow-sm border border-yellow-200 z-10 transform rotate-6 tracking-wider">
                  BETA
                </div>
              )}
            </Link>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  )
}
