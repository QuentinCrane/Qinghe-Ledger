import { useNavigate } from 'react-router-dom'
import { useState, useEffect } from 'react'
import { motion, AnimatePresence } from 'framer-motion'
import { useCategoryStore } from '../stores/categories'
import { useExpenseStore } from '../stores/expenses'
import { useWalletStore } from '../stores/wallets'
import { useBudgetStore } from '../stores/budgets'
import { useThemeStore, ThemeColor, themeColors } from '../stores/theme'
import { useUserStore } from '../stores/user'
import { useBudgetTemplateStore } from '../stores/budgetTemplates'
import { useGoalStore } from '../stores/goals'
import { useReportStore } from '../stores/reports'
import { useLoggerStore } from '../utils/logger'
import { soundManager } from '../utils/sound'
import { getExpenseBudgetImpact } from '../utils/budgetUtils'
import { Capacitor } from '@capacitor/core'
import { Filesystem, Directory, Encoding } from '@capacitor/filesystem'
import { Share } from '@capacitor/share'
import PageTransition from '../components/PageTransition'
import { 
  Settings as SettingsIcon, 
  Trash2, 
  Download, 
  Upload, 
  AlertTriangle, 
  Palette, 
  Database, 
  ChevronRight,
  Check,
  User,
  Shield,
  Moon,
  Sun,
  Monitor,
  Volume2,
  Eye,
  EyeOff,
  Globe,
  Calendar as CalendarIcon,
  Share2,
  Wifi,
  X,
  Edit2,
  Droplet,
  Smartphone,
  Layout as LayoutIcon,
  CreditCard,
  PieChart
} from 'lucide-react'

// --- Components ---

const ColorButton = ({ color, isSelected, onClick }: { color: ThemeColor, isSelected: boolean, onClick: () => void }) => {
  const bgColor = themeColors[color][500]
  
  return (
    <motion.button
      whileHover={{ scale: 1.1 }}
      whileTap={{ scale: 0.9 }}
      onClick={onClick}
      className={`relative w-10 h-10 rounded-full shadow-md transition-all duration-300 ${isSelected ? 'ring-2 ring-offset-2 ring-gray-400 scale-110' : 'hover:shadow-lg'}`}
      style={{ backgroundColor: bgColor }}
    >
      {isSelected && (
        <motion.div
          initial={{ scale: 0 }}
          animate={{ scale: 1 }}
          transition={{ type: "spring", stiffness: 500, damping: 20 }}
          className="absolute inset-0 flex items-center justify-center"
        >
          <Check className="w-5 h-5 text-white drop-shadow-sm" />
        </motion.div>
      )}
    </motion.button>
  )
}

const ToggleSwitch = ({ isOn, onToggle }: { isOn: boolean, onToggle: () => void }) => {
  const { themeColor } = useThemeStore()
  
  return (
    <div 
      className={`w-12 h-7 flex items-center rounded-full p-1 cursor-pointer transition-colors duration-300 ${isOn ? 'bg-primary-500' : 'bg-gray-200'}`} 
      onClick={onToggle}
    >
      <motion.div
        className="bg-white w-5 h-5 rounded-full shadow-sm"
        layout
        transition={{ type: "spring", stiffness: 500, damping: 30 }}
        animate={{ x: isOn ? 20 : 0 }}
      />
    </div>
  )
}

const SettingItem = ({ 
  icon: Icon, 
  iconColor = "text-gray-500",
  iconBg = "bg-gray-100",
  title, 
  desc, 
  action,
  onClick,
  isDanger = false
}: { 
  icon: any, 
  iconColor?: string,
  iconBg?: string,
  title: string, 
  desc?: string, 
  action?: React.ReactNode,
  onClick?: () => void,
  isDanger?: boolean
}) => (
  <motion.div 
    onClick={onClick}
    whileHover={onClick ? { backgroundColor: "rgba(249, 250, 251, 0.8)" } : {}}
    whileTap={onClick ? { scale: 0.98, backgroundColor: "rgba(243, 244, 246, 0.9)" } : {}}
    className={`p-4 flex items-center justify-between ${onClick ? 'cursor-pointer' : ''} transition-colors first:rounded-t-2xl last:rounded-b-2xl border-b border-gray-100 dark:border-gray-700 last:border-0 bg-white dark:bg-gray-800`}
  >
    <div className="flex items-center">
      <div className={`p-2.5 rounded-xl mr-4 ${iconBg} ${iconColor}`}>
        <Icon className="w-5 h-5" />
      </div>
      <div>
        <div className={`font-medium ${isDanger ? 'text-red-600' : 'text-gray-900 dark:text-white'}`}>{title}</div>
        {desc && <div className="text-xs text-gray-500 dark:text-gray-400 mt-0.5">{desc}</div>}
      </div>
    </div>
    {action || (onClick && <ChevronRight className="w-5 h-5 text-gray-400 dark:text-gray-500" />)}
  </motion.div>
)

const SectionHeader = ({ title }: { title: string }) => (
  <h3 className="px-4 text-xs font-bold text-gray-400 dark:text-gray-500 uppercase tracking-wider mb-3 mt-8 first:mt-2">
    {title}
  </h3>
)

// Export Modal with unified style matching Analytics/BudgetItemDetail
const ExportModal = ({ 
  isOpen, 
  onClose, 
  data 
}: { 
  isOpen: boolean, 
  onClose: () => void, 
  data: any 
}) => {
  const [fileName, setFileName] = useState(`budget_backup_${new Date().toISOString().split('T')[0]}`)
  const [status, setStatus] = useState<'idle' | 'exporting' | 'success' | 'error'>('idle')
  const [errorMsg, setErrorMsg] = useState('')
  const isMobile = Capacitor.isNativePlatform()
  const { profile } = useUserStore()

  useEffect(() => {
    if (isOpen) {
      window.scrollTo({ top: 0, behavior: 'smooth' })
      const root = document.scrollingElement || document.documentElement
      if (root) root.scrollTo({ top: 0, behavior: 'smooth' })
      document.body.scrollTop = 0
      document.documentElement.scrollTop = 0
      setTimeout(() => {
        const contentContainer = document.getElementById('settings-content')
        if (contentContainer) contentContainer.scrollTo({ top: 0, behavior: 'smooth' })
      }, 50)
      setStatus('idle')
      setErrorMsg('')
      setFileName(`budget_backup_${new Date().toISOString().split('T')[0]}`)
    }
  }, [isOpen])

  const handleExport = async () => {
    if (!fileName.trim()) {
      setErrorMsg('请输入文件名')
      return
    }

    setStatus('exporting')
    setErrorMsg('')

    // Simulate "processing" time for animation
    await new Promise(resolve => setTimeout(resolve, 1500))

    try {
      const storeState = useBudgetStore.getState()
      const budgetsState = storeState.budgets
      const itemsState = storeState.budgetItems
      const budgetsNested = budgetsState.map(b => ({
        ...b,
        items: itemsState.filter(i => i.budget_id === b.id)
      }))

      const archivedBudgets = budgetsState.filter(b => b.status === 'archived')
      const activeBudgets = budgetsState.filter(b => b.status !== 'archived')
      const exportData = {
        ...data,
        budgets: budgetsState,
        budgetItems: itemsState,
        budgetsNested,
        budgetTemplates: useBudgetTemplateStore.getState().templates,
        user: profile,
        meta: {
          version: '1.1.3',
          exportDate: new Date().toISOString(),
          platform: isMobile ? 'mobile' : 'web'
        },
        archivedBudgets,
        activeBudgets,
        stats: {
          budgetsCount: budgetsState.length,
          archivedCount: archivedBudgets.length,
          activeCount: activeBudgets.length
        }
      }
      const jsonString = JSON.stringify(exportData, null, 2)
      const fullFileName = `${fileName}.json`

      if (isMobile) {
        // Mobile Export: Write to Cache then Share
        try {
          await Filesystem.writeFile({
            path: fullFileName,
            data: jsonString,
            directory: Directory.Cache,
            encoding: Encoding.UTF8
          })

          const uriResult = await Filesystem.getUri({
            path: fullFileName,
            directory: Directory.Cache
          })

          await Share.share({
            title: '生活费预算备份',
            text: `这是我的预算数据备份 (${new Date().toLocaleDateString()})`,
            url: uriResult.uri,
            dialogTitle: '导出数据'
          })
          
          setStatus('success')
          soundManager.playSuccess()
        } catch (err: any) {
          console.error('Mobile export failed:', err)
          // Fallback for mobile if share fails (rare)
          throw new Error('分享失败，请重试: ' + err.message)
        }
      } else {
        // Web Export: Blob Download
        const blob = new Blob([jsonString], { type: 'application/json' })
        const url = URL.createObjectURL(blob)
        const a = document.createElement('a')
        a.href = url
        a.download = fullFileName
        document.body.appendChild(a)
        a.click()
        document.body.removeChild(a)
        URL.revokeObjectURL(url)
        
        setStatus('success')
        soundManager.playSuccess()
      }
    } catch (err: any) {
      console.error(err)
      setStatus('error')
      setErrorMsg(err.message || '导出失败')
      soundManager.playDelete() // Use error sound
    }
  }

  return (
    <AnimatePresence>
      {isOpen && (
        <motion.div
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          onClick={onClose}
          className="fixed inset-0 bg-black/30 backdrop-blur-sm z-[60] flex items-center justify-center"
        >
          <motion.div
            initial={{ opacity: 0, scale: 0.95, y: 20 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            exit={{ opacity: 0, scale: 0.95, y: 20 }}
            onClick={(e) => e.stopPropagation()}
            className="w-full max-w-lg mx-4 bg-white dark:bg-gray-800 rounded-3xl shadow-2xl overflow-hidden flex flex-col max-h-[80vh]"
          >
            {/* Header */}
            <div className="p-6 border-b border-gray-100 dark:border-gray-700 flex justify-between items-center bg-gray-50/50 dark:bg-gray-800/50">
              <div className="flex items-center space-x-3">
                <div className="w-10 h-10 rounded-xl flex items-center justify-center bg-primary-50 text-primary-600 shadow-sm">
                  <Upload className="w-6 h-6" />
                </div>
                <div>
                  <h3 className="text-xl font-bold text-gray-900 dark:text-white">导出数据</h3>
                </div>
              </div>
              <button 
                onClick={onClose}
                className="p-2 hover:bg-gray-100 dark:hover:bg-gray-700 rounded-full transition-colors text-gray-400 hover:text-gray-600 dark:hover:text-gray-300"
              >
                <X className="w-6 h-6" />
              </button>
            </div>

            <div className="flex-1 overflow-y-auto custom-scrollbar p-6">
              {status === 'idle' || status === 'error' ? (
                <div className="space-y-6">
                  <div>
                    <label className="block text-sm font-bold text-gray-700 mb-2">文件名称</label>
                    <div className="relative">
                      <input
                        type="text"
                        value={fileName}
                        onChange={(e) => setFileName(e.target.value)}
                        className="w-full px-4 py-3 border border-gray-200 rounded-xl focus:ring-2 focus:ring-primary-500 focus:border-transparent bg-gray-50 transition-all"
                        placeholder="输入文件名"
                      />
                      <div className="absolute right-3 top-3.5 text-gray-400 text-sm font-medium">.json</div>
                    </div>
                  </div>
                  
                  <div className="bg-blue-50 p-4 rounded-xl flex items-start border border-blue-100">
                    <Share2 className="w-5 h-5 text-blue-600 mr-3 flex-shrink-0 mt-0.5" />
                    <div className="text-sm text-blue-800 leading-relaxed">
                      {isMobile ? (
                        <p>将通过系统分享菜单导出。您可以选择保存到文件、发送给微信好友或通过其他应用分享。</p>
                      ) : (
                        <p>文件将下载到您的默认下载文件夹。</p>
                      )}
                    </div>
                  </div>

                  {status === 'error' && (
                    <div className="bg-red-50 p-4 rounded-xl flex items-center text-red-700 text-sm border border-red-100">
                      <AlertTriangle className="w-5 h-5 mr-3" />
                      {errorMsg}
                    </div>
                  )}

                  <button
                    onClick={handleExport}
                    className="w-full py-4 bg-primary-600 text-white rounded-xl font-bold hover:bg-primary-700 transition-colors flex justify-center items-center shadow-lg shadow-primary-600/30 active:scale-[0.98]"
                  >
                    <Download className="w-5 h-5 mr-2" />
                    {isMobile ? '开始导出 / 分享' : '确认导出'}
                  </button>
                </div>
              ) : (
                <div className="flex flex-col items-center justify-center py-8">
                  {/* Animation Container */}
                  <div className="relative w-32 h-32 flex items-center justify-center mb-8">
                    {status === 'exporting' && (
                      <>
                        <motion.div
                          className="absolute inset-0 border-4 border-primary-100 rounded-full"
                          animate={{ scale: [1, 1.5], opacity: [1, 0] }}
                          transition={{ duration: 1.5, repeat: Infinity }}
                        />
                        <motion.div
                          className="absolute inset-0 border-4 border-primary-200 rounded-full"
                          animate={{ scale: [1, 1.5], opacity: [1, 0] }}
                          transition={{ duration: 1.5, repeat: Infinity, delay: 0.5 }}
                        />
                        <div className="relative z-10 bg-white p-6 rounded-full shadow-xl">
                          <Wifi className="w-10 h-10 text-primary-600" />
                        </div>
                      </>
                    )}
                    
                    {status === 'success' && (
                      <motion.div
                        initial={{ scale: 0 }}
                        animate={{ scale: 1 }}
                        className="relative z-10 bg-green-100 p-6 rounded-full shadow-xl"
                      >
                        <Check className="w-12 h-12 text-green-600" />
                      </motion.div>
                    )}
                  </div>

                  <h4 className="text-2xl font-bold text-gray-900 mb-3">
                    {status === 'exporting' ? '正在准备数据...' : '导出成功！'}
                  </h4>
                  <p className="text-gray-500 text-center px-4 leading-relaxed">
                    {status === 'exporting' 
                      ? '正在打包您的所有账单、预算和设置...' 
                      : isMobile 
                        ? '请在弹出的分享菜单中选择保存位置' 
                        : `已保存为 ${fileName}.json`
                    }
                  </p>

                  {status === 'success' && (
                    <motion.button
                      initial={{ opacity: 0, y: 10 }}
                      animate={{ opacity: 1, y: 0 }}
                      onClick={onClose}
                      className="mt-8 px-8 py-3 bg-gray-100 text-gray-700 rounded-xl font-bold hover:bg-gray-200 transition-colors"
                    >
                      完成
                    </motion.button>
                  )}
                </div>
              )}
            </div>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  )
}

// Profile Settings Section
const ProfileSettings = () => {
  const { profile, updateProfile } = useUserStore()
  const [isEditing, setIsEditing] = useState(false)
  const [tempUsername, setTempUsername] = useState(profile?.username || '')
  const avatars = ['👨‍🎓', '👩‍🎓', '👨‍💻', '👩‍💻', '🦸‍♂️', '🦸‍♀️', '🐶', '🐱', '🦊', '🐼']

  if (!profile) return null

  const handleSave = () => {
    updateProfile({ username: tempUsername })
    setIsEditing(false)
    soundManager.playSuccess()
  }

  return (
    <div className="bg-white dark:bg-gray-800 rounded-2xl shadow-sm border border-gray-100 dark:border-gray-700 p-5 mb-6 relative overflow-hidden">
      {/* Background Pattern */}
      <div className="absolute top-0 right-0 -mt-4 -mr-4 w-24 h-24 bg-primary-50 dark:bg-primary-900/30 rounded-full blur-2xl opacity-60"></div>
      
      <div className="flex items-center justify-between mb-4 relative z-10">
        <h3 className="text-lg font-bold text-gray-800 dark:text-white flex items-center">
          <User className="w-5 h-5 mr-2 text-primary-600" />
          个人资料
        </h3>
        {!isEditing ? (
          <button 
            onClick={() => { setIsEditing(true); setTempUsername(profile.username) }}
            className="text-primary-600 text-sm font-medium flex items-center hover:bg-primary-50 dark:hover:bg-primary-900/30 px-2 py-1 rounded-lg transition-colors"
          >
            <Edit2 className="w-3 h-3 mr-1" />
            编辑
          </button>
        ) : (
          <div className="flex space-x-2">
            <button 
              onClick={() => setIsEditing(false)}
              className="text-gray-500 text-sm px-2 py-1 hover:bg-gray-100 dark:hover:bg-gray-700 rounded-lg"
            >
              取消
            </button>
            <button 
              onClick={handleSave}
              className="text-primary-600 text-sm font-medium px-2 py-1 bg-primary-50 dark:bg-primary-900/30 hover:bg-primary-100 dark:hover:bg-primary-900/50 rounded-lg"
            >
              保存
            </button>
          </div>
        )}
      </div>

      <div className="flex items-center space-x-4 relative z-10">
        <div className="relative group">
          <div className="w-16 h-16 bg-primary-100 dark:bg-primary-900 rounded-full flex items-center justify-center text-3xl border-4 border-white dark:border-gray-800 shadow-md">
            {profile.avatar || '👤'}
          </div>
          <div className="absolute bottom-0 right-0 bg-white dark:bg-gray-800 rounded-full p-1 shadow-sm border border-gray-100 dark:border-gray-700">
             <div className="w-2.5 h-2.5 bg-primary-500 rounded-full border-2 border-white dark:border-gray-800"></div>
          </div>
        </div>
        
        <div className="flex-1">
          {isEditing ? (
            <div className="space-y-2">
              <input
                type="text"
                value={tempUsername}
                onChange={(e) => setTempUsername(e.target.value)}
                className="w-full px-3 py-1.5 border border-gray-300 dark:border-gray-600 dark:bg-gray-700 dark:text-white rounded-lg text-sm focus:ring-2 focus:ring-primary-500 outline-none"
                placeholder="用户名"
              />
              <div className="flex space-x-2 items-center mt-2">
                <div className="flex space-x-2 overflow-x-auto pb-1 scrollbar-hide max-w-[200px]">
                  {avatars.map(emoji => (
                    <button
                      key={emoji}
                      onClick={() => updateProfile({ avatar: emoji })}
                      className={`flex-shrink-0 w-8 h-8 flex items-center justify-center rounded-full transition-colors ${profile.avatar === emoji ? 'bg-primary-100 ring-2 ring-primary-500' : 'hover:bg-gray-100'}`}
                    >
                      {emoji}
                    </button>
                  ))}
                </div>
                <input 
                  type="text" 
                  maxLength={2}
                  placeholder="DIY"
                  className="w-12 px-1 py-1 text-center border rounded-lg text-sm"
                  value={profile.avatar || ''}
                  onChange={(e) => updateProfile({ avatar: e.target.value })}
                />
              </div>
            </div>
          ) : (
            <div>
              <h4 className="font-bold text-gray-900 text-lg">{profile.username}</h4>
              <p className="text-xs text-gray-500 flex items-center mt-0.5">
                <Smartphone className="w-3 h-3 mr-1" />
                本地存储用户
              </p>
            </div>
          )}
        </div>
      </div>
    </div>
  )
}

// --- Main Settings Page ---

export default function Settings() {
  const { expenses, setExpenses } = useExpenseStore()
  const { wallets, setWallets } = useWalletStore()
  const { budgets, setBudgets, budgetItems, setBudgetItems } = useBudgetStore()
  const { categories, deleteCategory, updateCategory, setCategories } = useCategoryStore()
  const { profile, clearProfile, updateProfile } = useUserStore()
  const { logs, clearLogs } = useLoggerStore()
  const { templates, deleteTemplate, updateTemplate, setTemplates } = useBudgetTemplateStore()
  const { goals, setGoals } = useGoalStore()
  const { reports, setReports } = useReportStore()
  
  const { 
    themeColor, setThemeColor, 
    isDarkMode, toggleDarkMode,
    layoutDensity, setLayoutDensity,
    themeIntensity, setThemeIntensity,
    soundEnabled, toggleSound,
    privacyMode, togglePrivacyMode,
    weekStart, toggleWeekStart,
    currency, setCurrency,
    themeMode, setThemeMode,
    darkStartTime, darkEndTime, setDarkTimeRange
  } = useThemeStore()
  
  const [importError, setImportError] = useState('')
  const [importSuccess, setImportSuccess] = useState('')
  const [showExportModal, setShowExportModal] = useState(false)
  const [activeTab, setActiveTab] = useState('general')
  const [newTag, setNewTag] = useState('')
  const [editingCategory, setEditingCategory] = useState<{id: string, name: string, icon: string} | null>(null)
  const [editingTemplate, setEditingTemplate] = useState<{id: string, name: string} | null>(null)
  
  // Hidden Admin Entry Logic
  const [versionClickCount, setVersionClickCount] = useState(0)
  const navigate = useNavigate()
  
  const handleVersionClick = () => {
    const newCount = versionClickCount + 1
    setVersionClickCount(newCount)
    if (newCount === 5) {
      soundManager.playSuccess()
      alert('即将进入管理员模式...')
      setTimeout(() => {
        navigate('/admin')
        setVersionClickCount(0)
      }, 1000)
    }
  }

  const customCategories = categories.filter(c => c.isCustom)

  const prepareExportData = () => {
    return {
      expenses,
      wallets,
      budgets,
      budgetItems,
      goals,
      reports,
      budgetTemplates: templates,
      categories: customCategories,
      theme: {
        themeMode,
        themeColor,
        themeIntensity,
        layoutDensity,
        soundEnabled,
        privacyMode,
        weekStart,
        currency,
        darkStartTime,
        darkEndTime,
        isDarkMode
      },
      user: profile,
      tags: profile?.tags || []
    }
  }

  const handleImport = (event: React.ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0]
    if (!file) return

    const reader = new FileReader()
    reader.onload = (e) => {
      try {
        const json = JSON.parse(e.target?.result as string)
        if (json.expenses) setExpenses(json.expenses)
        if (json.wallets) setWallets(json.wallets)
        if (json.budgets) setBudgets(json.budgets)
        if (json.goals) setGoals(json.goals)
        if (json.reports) setReports(json.reports)
        
        // Priority: Nested structure -> Flat list
        // This ensures that if the user provides a nested structure (which implies strict ownership),
        // we respect that hierarchy over a potentially flat/mixed list.
        if (json.budgetsNested && Array.isArray(json.budgetsNested) && json.budgetsNested.length > 0) {
          const flattened: any[] = []
          json.budgetsNested.forEach((b: any) => {
            if (Array.isArray(b.items)) {
              b.items.forEach((it: any) => flattened.push(it))
            }
          })
          // Only use if we actually found items, otherwise fall back to flat list if available
          if (flattened.length > 0 || !json.budgetItems) {
             setBudgetItems(flattened)
          } else if (json.budgetItems) {
             setBudgetItems(json.budgetItems)
          }
        } else if (json.budgetItems && Array.isArray(json.budgetItems)) {
          setBudgetItems(json.budgetItems)
        }

        if (json.budgetTemplates) {
          setTemplates(json.budgetTemplates)
        } else if (json.templates) {
          // Support legacy or alternative key
          setTemplates(json.templates)
        }
        
        // Handle User Profile (including tags)
        if (json.user) {
           updateProfile(json.user)
        }

        // Explicitly handle top-level tags if present (merging with existing)
        if (json.tags && Array.isArray(json.tags)) {
           const currentTags = profile?.tags || []
           const newTags = Array.from(new Set([...currentTags, ...json.tags]))
           updateProfile({ tags: newTags })
        }
        
        // Handle Categories: Merge imported custom categories with existing defaults
        if (json.categories) {
          // We can't easily access 'defaultCategories' here, so we filter current categories for non-custom ones
          // This assumes the current state has the correct defaults. 
          // A safer way would be to hardcode defaults or export them, but this works if the user hasn't messed up the defaults.
          const currentDefaults = useCategoryStore.getState().categories.filter(c => !c.isCustom)
          setCategories([...currentDefaults, ...json.categories])
        }

        if (json.theme) {
          if (json.theme.themeColor) setThemeColor(json.theme.themeColor)
          if (json.theme.themeIntensity) setThemeIntensity(json.theme.themeIntensity)
          if (json.theme.layoutDensity) setLayoutDensity(json.theme.layoutDensity)
          if (typeof json.theme.soundEnabled === 'boolean' && json.theme.soundEnabled !== soundEnabled) toggleSound()
          if (typeof json.theme.privacyMode === 'boolean' && json.theme.privacyMode !== privacyMode) togglePrivacyMode()
          if (typeof json.theme.weekStart === 'number' && json.theme.weekStart !== weekStart) toggleWeekStart()
          if (json.theme.currency) setCurrency(json.theme.currency)
          if (json.theme.darkStartTime && json.theme.darkEndTime) setDarkTimeRange(json.theme.darkStartTime, json.theme.darkEndTime)

          if (json.theme.themeMode) {
            setThemeMode(json.theme.themeMode)
          } else if (typeof json.theme.isDarkMode === 'boolean' && json.theme.isDarkMode !== isDarkMode) {
            toggleDarkMode()
          }
        }

        // Recalculate spent_amount to ensure consistency with imported expenses
        try {
          const currentItems = useBudgetStore.getState().budgetItems
          const newItems = currentItems.map(item => ({ ...item, spent_amount: 0 }))
          const exp = useExpenseStore.getState().expenses
          exp.forEach(expense => {
            if (expense.type === 'expense' && expense.budget_item_id) {
              const idx = newItems.findIndex(i => i.id === expense.budget_item_id)
              if (idx !== -1) {
                newItems[idx].spent_amount += getExpenseBudgetImpact(expense)
              }
            }
          })
          setBudgetItems(newItems)
        } catch {}
        setImportSuccess('数据导入成功！应用将刷新。')
        setImportError('')
        soundManager.playSuccess()
        setTimeout(() => window.location.reload(), 1500)
      } catch (err) {
        setImportError('导入失败：文件格式不正确')
        setImportSuccess('')
        soundManager.playDelete()
      }
    }
    reader.readAsText(file)
  }

  const handleRecalculateBudget = () => {
    if (!window.confirm('确定要重新计算所有预算消耗吗？这将根据现有支出记录校正预算数据。')) return

    try {
      // 1. Reset all spent amounts
      const newBudgetItems = budgetItems.map(item => ({ ...item, spent_amount: 0 }))
      
      // 2. Calculate spent from expenses
      expenses.forEach(expense => {
        if (expense.type === 'expense' && expense.budget_item_id) {
          const itemIndex = newBudgetItems.findIndex(i => i.id === expense.budget_item_id)
          if (itemIndex !== -1) {
            newBudgetItems[itemIndex].spent_amount += getExpenseBudgetImpact(expense)
          }
        }
      })

      // 3. Update store
      setBudgetItems(newBudgetItems)
      soundManager.playSuccess()
      alert('预算数据校正完成！')
    } catch (e) {
      console.error(e)
      alert('校正失败')
    }
  }

  const handleDeleteCategory = (id: string) => {
    if (window.confirm('确定要删除这个分类吗？')) {
      deleteCategory(id)
      soundManager.playDelete()
    }
  }

  const handleClearData = () => {
    if (window.confirm('确定要清空所有数据吗？此操作无法撤销！')) {
        setExpenses([])
        setWallets([])
        setBudgets([])
        setBudgetItems([])
        setTemplates([])
        setGoals([])
        soundManager.playDelete()
        alert('所有记账数据已清空')
        navigate('/')
    }
  }

  const navigationItems = [
    { id: 'general', label: '通用', icon: SettingsIcon },
    { id: 'appearance', label: '外观', icon: Palette },
    { id: 'data', label: '数据', icon: Database },
    { id: 'debug', label: '调试', icon: Monitor },
    { id: 'about', label: '关于', icon: Shield },
  ]

  const renderContent = () => (
    <div className="space-y-6">
      {/* Profile Section - Always visible at top of content area on mobile, or as first tab content */}
      <div className="md:hidden">
         <ProfileSettings />
      </div>

      {/* General Settings */}
      {(activeTab === 'general' || window.innerWidth < 768) && (
        <div className={activeTab !== 'general' && window.innerWidth >= 768 ? 'hidden' : ''}>
           <SectionHeader title="偏好设置" />
           <div className="bg-white dark:bg-gray-800 rounded-2xl shadow-sm border border-gray-100 dark:border-gray-700 overflow-hidden mb-6">
            {/* Sound */}
            <SettingItem 
              icon={Volume2}
              iconBg="bg-green-100"
              iconColor="text-green-600"
              title="音效反馈"
              desc="操作成功或失败时的提示音"
              action={<ToggleSwitch isOn={soundEnabled} onToggle={toggleSound} />}
            />

            {/* Privacy Mode */}
            <SettingItem 
              icon={privacyMode ? EyeOff : Eye}
              iconBg="bg-slate-100"
              iconColor="text-slate-600"
              title="隐私模式"
              desc="模糊显示金额数字"
              action={<ToggleSwitch isOn={privacyMode} onToggle={togglePrivacyMode} />}
            />

            {/* Week Start */}
            <SettingItem 
              icon={CalendarIcon}
              iconBg="bg-red-100"
              iconColor="text-red-600"
              title="周起始日"
              desc={weekStart === 1 ? '周一作为一周开始' : '周日作为一周开始'}
              action={
                <button 
                  onClick={toggleWeekStart}
                  className="text-xs font-medium bg-gray-100 px-3 py-1.5 rounded-lg hover:bg-gray-200 transition-colors text-gray-600"
                >
                  {weekStart === 1 ? '设为周日' : '设为周一'}
                </button>
              }
            />

            {/* Currency */}
            <SettingItem 
              icon={Globe}
              iconBg="bg-teal-100"
              iconColor="text-teal-600"
              title="货币单位"
              desc={`当前: ${currency}`}
              action={
                <select 
                  value={currency}
                  onChange={(e) => setCurrency(e.target.value as any)}
                  className="bg-gray-50 border-none text-gray-700 text-xs rounded-lg focus:ring-0 cursor-pointer py-1.5 pl-2 pr-8"
                >
                  <option value="CNY">CNY (¥)</option>
                  <option value="USD">USD ($)</option>
                  <option value="EUR">EUR (€)</option>
                  <option value="GBP">GBP (£)</option>
                  <option value="JPY">JPY (¥)</option>
                </select>
              }
            />
          </div>

          {/* Custom Categories Management */}
          <SectionHeader title="自定义分类管理" />
          <div className="bg-white dark:bg-gray-800 rounded-2xl shadow-sm border border-gray-100 dark:border-gray-700 overflow-hidden mb-6 p-4">
            {customCategories.length === 0 ? (
              <div className="text-center text-gray-500 py-4 text-sm">暂无自定义分类</div>
            ) : (
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                {customCategories.map(cat => (
                  <div key={cat.id} className="flex items-center justify-between p-3 bg-gray-50 dark:bg-gray-700 rounded-xl">
                     <div className="flex items-center">
                       <span className="text-xl mr-2">{cat.icon}</span>
                       <span className="text-sm font-medium text-gray-900 dark:text-white">{cat.name}</span>
                     </div>
                     <div className="flex space-x-1">
                       <button 
                         onClick={() => setEditingCategory({ id: cat.id, name: cat.name, icon: cat.icon })}
                         className="text-blue-500 p-1.5 hover:bg-blue-100 dark:hover:bg-blue-900/30 rounded-lg transition-colors"
                       >
                         <Edit2 className="w-4 h-4" />
                       </button>
                       <button 
                         onClick={() => handleDeleteCategory(cat.id)} 
                         className="text-red-500 p-1.5 hover:bg-red-100 dark:hover:bg-red-900/30 rounded-lg transition-colors"
                       >
                         <Trash2 className="w-4 h-4" />
                       </button>
                     </div>
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* Edit Category Modal */}
          <AnimatePresence>
            {editingCategory && (
              <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/20 backdrop-blur-sm">
                <motion.div
                  initial={{ opacity: 0, scale: 0.95 }}
                  animate={{ opacity: 1, scale: 1 }}
                  exit={{ opacity: 0, scale: 0.95 }}
                  className="bg-white dark:bg-gray-800 rounded-2xl shadow-xl w-full max-w-sm overflow-hidden"
                >
                  <div className="p-4 border-b border-gray-100 dark:border-gray-700 flex justify-between items-center">
                    <h3 className="text-lg font-semibold text-gray-900 dark:text-white">编辑分类</h3>
                    <button onClick={() => setEditingCategory(null)}>
                      <X className="w-5 h-5 text-gray-500" />
                    </button>
                  </div>
                  <div className="p-4 space-y-4">
                    <div>
                      <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">名称</label>
                      <input
                        type="text"
                        value={editingCategory.name}
                        onChange={e => setEditingCategory({...editingCategory, name: e.target.value})}
                        className="w-full px-3 py-2 border rounded-lg dark:bg-gray-700 dark:border-gray-600 dark:text-white"
                      />
                    </div>
                    <div>
                      <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">图标</label>
                      <input
                        type="text"
                        value={editingCategory.icon}
                        onChange={e => setEditingCategory({...editingCategory, icon: e.target.value})}
                        className="w-full px-3 py-2 border rounded-lg dark:bg-gray-700 dark:border-gray-600 dark:text-white"
                        placeholder="输入emoji"
                      />
                    </div>
                    <button
                      onClick={() => {
                        if (editingCategory.name && editingCategory.icon) {
                          updateCategory(editingCategory.id, { name: editingCategory.name, icon: editingCategory.icon })
                          setEditingCategory(null)
                          soundManager.playSuccess()
                        }
                      }}
                      className="w-full py-2 bg-green-500 text-white rounded-xl font-medium hover:bg-green-600"
                    >
                      保存修改
                    </button>
                  </div>
                </motion.div>
              </div>
            )}
          </AnimatePresence>

          {/* Edit Template Modal */}
          <AnimatePresence>
            {editingTemplate && (
              <div className="fixed inset-0 z-50 flex items-center justify-center p-4 backdrop-blur-md">
                <motion.div
                  initial={{ opacity: 0, scale: 0.95 }}
                  animate={{ opacity: 1, scale: 1 }}
                  exit={{ opacity: 0, scale: 0.95 }}
                  className="bg-white dark:bg-gray-800 rounded-2xl shadow-xl w-full max-w-sm overflow-hidden"
                >
                  <div className="p-4 border-b border-gray-100 dark:border-gray-700 flex justify-between items-center">
                    <h3 className="text-lg font-semibold text-gray-900 dark:text-white">编辑模板名称</h3>
                    <button onClick={() => setEditingTemplate(null)}>
                      <X className="w-5 h-5 text-gray-500" />
                    </button>
                  </div>
                  <div className="p-4 space-y-4">
                    <div>
                      <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">模板名称</label>
                      <input
                        type="text"
                        value={editingTemplate.name}
                        onChange={e => setEditingTemplate({...editingTemplate, name: e.target.value})}
                        className="w-full px-3 py-2 border rounded-lg dark:bg-gray-700 dark:border-gray-600 dark:text-white"
                      />
                    </div>
                    <button
                      onClick={() => {
                        if (editingTemplate.name) {
                          updateTemplate(editingTemplate.id, { name: editingTemplate.name })
                          setEditingTemplate(null)
                          soundManager.playSuccess()
                        }
                      }}
                      className="w-full py-2 bg-green-500 text-white rounded-xl font-medium hover:bg-green-600"
                    >
                      保存修改
                    </button>
                  </div>
                </motion.div>
              </div>
            )}
          </AnimatePresence>

          {/* Quick Tags Management */}
          <SectionHeader title="快速备注标签" />
          <div className="bg-white dark:bg-gray-800 rounded-2xl shadow-sm border border-gray-100 dark:border-gray-700 overflow-hidden mb-6 p-4">
             <div className="flex gap-2 mb-4">
               <input 
                 type="text" 
                 value={newTag}
                 onChange={e => setNewTag(e.target.value)}
                 placeholder="输入新标签..."
                 className="flex-1 border border-gray-200 rounded-xl px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-green-500"
                 onKeyDown={e => {
                   if (e.key === 'Enter') {
                     if (!newTag.trim()) return
                     const currentTags = profile?.tags || []
                     if (currentTags.includes(newTag.trim())) return
                     updateProfile({ tags: [...currentTags, newTag.trim()] })
                     setNewTag('')
                   }
                 }}
               />
               <button 
                 onClick={() => {
                   if (!newTag.trim()) return
                   const currentTags = profile?.tags || []
                   if (currentTags.includes(newTag.trim())) return
                   updateProfile({ tags: [...currentTags, newTag.trim()] })
                   setNewTag('')
                 }}
                 className="px-4 py-2 bg-green-500 text-white rounded-xl text-sm font-medium"
               >
                 添加
               </button>
             </div>
             
             <div className="flex flex-wrap gap-2">
               {(!profile?.tags || profile.tags.length === 0) && (
                 <div className="text-center text-gray-500 w-full py-2 text-sm">暂无预设标签</div>
               )}
               {profile?.tags?.map(tag => (
                 <div key={tag} className="flex items-center bg-gray-100 dark:bg-gray-700 px-3 py-1.5 rounded-full">
                   <span className="text-sm text-gray-700 dark:text-gray-200 mr-2">{tag}</span>
                   <button 
                     onClick={() => {
                       const currentTags = profile?.tags || []
                       updateProfile({ tags: currentTags.filter(t => t !== tag) })
                     }}
                     className="text-gray-400 hover:text-red-500"
                   >
                     <X className="w-3 h-3" />
                   </button>
                 </div>
               ))}
             </div>
          </div>

          {/* Budget Templates Management */}
          <SectionHeader title="预算模板管理" />
          <div className="bg-white dark:bg-gray-800 rounded-2xl shadow-sm border border-gray-100 dark:border-gray-700 overflow-hidden mb-6 p-4">
            {templates.length === 0 ? (
              <div className="text-center text-gray-500 py-4 text-sm">暂无保存的预算模板</div>
            ) : (
              <div className="space-y-3">
                {templates.map(template => (
                  <div key={template.id} className="flex items-center justify-between p-3 bg-gray-50 dark:bg-gray-700 rounded-xl">
                     <div>
                       <div className="font-medium text-gray-900 dark:text-white">{template.name}</div>
                       <div className="text-xs text-gray-500">总额: ¥{template.totalAmount.toFixed(2)} · {template.items.length} 项</div>
                     </div>
                     <div className="flex space-x-1">
                       <button 
                         onClick={() => {
                           const data = JSON.stringify(template, null, 2)
                           const blob = new Blob([data], { type: 'application/json' })
                           const url = URL.createObjectURL(blob)
                           const a = document.createElement('a')
                           a.href = url
                           a.download = `${template.name}_template.json`
                           document.body.appendChild(a)
                           a.click()
                           document.body.removeChild(a)
                           URL.revokeObjectURL(url)
                           soundManager.playSuccess()
                         }}
                         className="text-blue-500 p-1.5 hover:bg-blue-100 dark:hover:bg-blue-900/30 rounded-lg transition-colors"
                         title="导出模板"
                       >
                         <Download className="w-4 h-4" />
                       </button>
                       <button 
                         onClick={() => setEditingTemplate({ id: template.id, name: template.name })}
                         className="text-green-500 p-1.5 hover:bg-green-100 dark:hover:bg-green-900/30 rounded-lg transition-colors"
                         title="编辑名称"
                       >
                         <Edit2 className="w-4 h-4" />
                       </button>
                       <button 
                         onClick={() => {
                           if(confirm('确定要删除这个模板吗？')) {
                             deleteTemplate(template.id)
                             soundManager.playDelete()
                           }
                         }} 
                         className="text-red-500 p-1.5 hover:bg-red-100 dark:hover:bg-red-900/30 rounded-lg transition-colors"
                         title="删除模板"
                       >
                         <Trash2 className="w-4 h-4" />
                       </button>
                     </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      )}

      {/* Appearance Settings */}
      {(activeTab === 'appearance' || window.innerWidth < 768) && (
        <div className={activeTab !== 'appearance' && window.innerWidth >= 768 ? 'hidden' : ''}>
          <SectionHeader title="外观与体验" />
          <div className="bg-white dark:bg-gray-800 rounded-2xl shadow-sm border border-gray-100 dark:border-gray-700 overflow-hidden mb-6">
            {/* Theme Color */}
            <div className="p-4 border-b border-gray-100 dark:border-gray-700">
              <div className="flex items-center justify-between mb-3">
                <div className="flex items-center">
                  <div className="p-2 rounded-xl mr-3 bg-primary-100 text-primary-600">
                    <Palette className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="font-medium text-gray-900 dark:text-white">主题颜色</div>
                    <div className="text-xs text-gray-500">自定义应用主色调</div>
                  </div>
                </div>
              </div>
              <div className="flex flex-wrap gap-3 justify-start pl-12">
                {(Object.keys(themeColors) as ThemeColor[]).map((color) => (
                  <ColorButton
                    key={color}
                    color={color}
                    isSelected={themeColor === color}
                    onClick={() => setThemeColor(color)}
                  />
                ))}
              </div>
            </div>

            {/* Theme Intensity */}
            <SettingItem 
              icon={Droplet}
              iconBg="bg-primary-100"
              iconColor="text-primary-600"
              title="色彩强度"
              desc={themeIntensity === 'bold' ? '鲜艳模式' : '柔和模式'}
              action={
                <button 
                  onClick={() => setThemeIntensity(themeIntensity === 'bold' ? 'subtle' : 'bold')}
                  className="text-xs font-medium bg-gray-100 px-3 py-1.5 rounded-lg hover:bg-gray-200 transition-colors text-gray-600"
                >
                  {themeIntensity === 'bold' ? '切换至柔和' : '切换至鲜艳'}
                </button>
              }
            />

            {/* Dark Mode */}
            <div className="p-4 border-b border-gray-100 dark:border-gray-700">
               <div className="flex items-center justify-between mb-3">
                  <div className="flex items-center">
                    <div className="p-2 rounded-xl mr-3 bg-primary-100 text-primary-600">
                      {isDarkMode ? <Moon className="w-5 h-5" /> : <Sun className="w-5 h-5" />}
                    </div>
                    <div>
                      <div className="font-medium text-gray-900 dark:text-white">深色模式</div>
                      <div className="text-xs text-gray-500">调整界面亮度以适应环境</div>
                    </div>
                  </div>
               </div>
               
               <div className="pl-12 space-y-4">
                  <div className="flex bg-gray-100 dark:bg-gray-900 rounded-xl p-1">
                    {(['light', 'dark', 'system', 'time'] as const).map((mode) => (
                      <button
                        key={mode}
                        onClick={() => setThemeMode(mode)}
                        className={`flex-1 py-2 text-xs font-medium rounded-lg transition-all ${
                          themeMode === mode 
                            ? 'bg-white dark:bg-gray-700 text-gray-900 dark:text-white shadow-sm' 
                            : 'text-gray-500 hover:text-gray-700 dark:hover:text-gray-300'
                        }`}
                      >
                        {mode === 'light' && '浅色'}
                        {mode === 'dark' && '深色'}
                        {mode === 'system' && '跟随系统'}
                        {mode === 'time' && '定时开启'}
                      </button>
                    ))}
                  </div>

                  {themeMode === 'time' && (
                    <motion.div 
                      initial={{ opacity: 0, height: 0 }}
                      animate={{ opacity: 1, height: 'auto' }}
                      className="flex items-center gap-4 text-sm"
                    >
                      <div className="flex items-center gap-2">
                        <span className="text-gray-500">开启</span>
                        <input 
                          type="time" 
                          value={darkStartTime}
                          onChange={(e) => setDarkTimeRange(e.target.value, darkEndTime)}
                          className="bg-gray-50 dark:bg-gray-900 border border-gray-200 dark:border-gray-700 rounded-lg px-2 py-1 text-gray-900 dark:text-white focus:ring-2 focus:ring-primary-500 outline-none"
                        />
                      </div>
                      <span className="text-gray-400">→</span>
                      <div className="flex items-center gap-2">
                        <span className="text-gray-500">关闭</span>
                        <input 
                          type="time" 
                          value={darkEndTime}
                          onChange={(e) => setDarkTimeRange(darkStartTime, e.target.value)}
                          className="bg-gray-50 dark:bg-gray-900 border border-gray-200 dark:border-gray-700 rounded-lg px-2 py-1 text-gray-900 dark:text-white focus:ring-2 focus:ring-primary-500 outline-none"
                        />
                      </div>
                    </motion.div>
                  )}
               </div>
            </div>

            {/* Layout Density */}
            <SettingItem 
              icon={Monitor}
              iconBg="bg-blue-100"
              iconColor="text-blue-600"
              title="布局密度"
              desc={layoutDensity === 'compact' ? '紧凑视图' : '舒适视图'}
              action={
                <button 
                  onClick={() => setLayoutDensity(layoutDensity === 'standard' ? 'compact' : 'standard')}
                  className="text-xs font-medium bg-gray-100 px-3 py-1.5 rounded-lg hover:bg-gray-200 transition-colors text-gray-600"
                >
                  切换
                </button>
              }
            />
          </div>
        </div>
      )}

      {/* Data Settings */}
      {(activeTab === 'data' || window.innerWidth < 768) && (
        <div className={activeTab !== 'data' && window.innerWidth >= 768 ? 'hidden' : ''}>
          <SectionHeader title="数据管理" />
          <div className="bg-white rounded-2xl shadow-sm border border-gray-100 overflow-hidden mb-6">
            <SettingItem 
              icon={Download}
              iconBg="bg-blue-100"
              iconColor="text-blue-600"
              title="备份数据"
              desc="导出 JSON 格式备份文件"
              onClick={() => {
                window.scrollTo({ top: 0, behavior: 'smooth' })
                const root = document.scrollingElement || document.documentElement
                if (root) root.scrollTo({ top: 0, behavior: 'smooth' })
                document.body.scrollTop = 0
                document.documentElement.scrollTop = 0
                const contentContainer = document.getElementById('settings-content')
                if (contentContainer) contentContainer.scrollTo({ top: 0, behavior: 'smooth' })
                setTimeout(() => {
                  const contentContainer2 = document.getElementById('settings-content')
                  if (contentContainer2) contentContainer2.scrollTo({ top: 0, behavior: 'smooth' })
                }, 50)
                setShowExportModal(true)
              }}
            />

            <label className="cursor-pointer">
              <SettingItem 
                icon={Upload}
                iconBg="bg-green-100"
                iconColor="text-green-600"
                title="恢复数据"
                desc="从备份文件恢复记录"
            />
            <input type="file" accept=".json" onChange={handleImport} className="hidden" />
            </label>

            <SettingItem 
              icon={PieChart}
              iconBg="bg-orange-100"
              iconColor="text-orange-600"
              title="校正预算消耗"
              desc="根据支出记录重新计算预算"
              onClick={handleRecalculateBudget}
            />

            <SettingItem 
              icon={Trash2}
              iconBg="bg-red-100"
              iconColor="text-red-600"
              title="清空数据"
              desc="删除所有记账记录 (不可恢复)"
              onClick={handleClearData}
              isDanger={true}
            />
          </div>

          {(importSuccess || importError) && (
            <motion.div 
              initial={{ opacity: 0, y: -10 }}
              animate={{ opacity: 1, y: 0 }}
              className={`mb-6 p-4 rounded-xl text-sm flex items-start ${importSuccess ? 'bg-green-50 text-green-700' : 'bg-red-50 text-red-700'}`}
            >
              {importSuccess ? <Check className="w-5 h-5 mr-2 flex-shrink-0" /> : <AlertTriangle className="w-5 h-5 mr-2 flex-shrink-0" />}
              {importSuccess || importError}
            </motion.div>
          )}
        </div>
      )}

      {/* Debug Settings */}
      {(activeTab === 'debug' || window.innerWidth < 768) && (
        <div className={activeTab !== 'debug' && window.innerWidth >= 768 ? 'hidden' : ''}>
          <SectionHeader title="错误日志与调试" />
          <div className="bg-white dark:bg-gray-800 rounded-2xl shadow-sm border border-gray-100 dark:border-gray-700 overflow-hidden mb-6">
             <div className="p-4">
                <div className="flex justify-between items-center mb-4">
                  <h3 className="font-bold text-gray-900 dark:text-white">系统日志</h3>
                  <button 
                    onClick={() => { clearLogs(); soundManager.playDelete(); }}
                    className="text-xs text-red-500 hover:bg-red-50 px-2 py-1 rounded"
                  >
                    清空日志
                  </button>
                </div>
                <div className="bg-gray-900 text-gray-200 p-4 rounded-xl h-64 overflow-y-auto text-xs font-mono custom-scrollbar">
                  {logs.length === 0 ? (
                    <div className="text-gray-500 text-center mt-20">暂无日志</div>
                  ) : (
                    logs.map(log => (
                      <div key={log.id} className="mb-2 border-b border-gray-800 pb-2 last:border-0">
                        <div className="flex items-center space-x-2 mb-1">
                          <span className={`uppercase font-bold ${
                            log.level === 'error' ? 'text-red-400' : 
                            log.level === 'warn' ? 'text-yellow-400' : 'text-blue-400'
                          }`}>[{log.level}]</span>
                          <span className="text-gray-500">{new Date(log.timestamp).toLocaleString()}</span>
                        </div>
                        <div className="break-words">{log.message}</div>
                        {log.details && (
                          <pre className="mt-1 text-gray-500 overflow-x-auto">{JSON.stringify(log.details, null, 2)}</pre>
                        )}
                      </div>
                    ))
                  )}
                </div>
             </div>
             
             {/* 
             <SettingItem
                icon={AlertTriangle}
                title="模拟错误"
                desc="仅用于测试日志记录功能"
                onClick={() => {
                  try {
                    throw new Error("这是一个测试错误")
                  } catch (e: any) {
                    useLoggerStore.getState().addLog('error', e.message, { stack: e.stack })
                    alert('已记录测试错误')
                  }
                }}
             /> 
             */}
          </div>
        </div>
      )}

      {/* About Settings */}
      {(activeTab === 'about' || window.innerWidth < 768) && (
        <div className={activeTab !== 'about' && window.innerWidth >= 768 ? 'hidden' : ''}>
          <SectionHeader title="关于" />
          <div className="bg-white dark:bg-gray-800 rounded-2xl shadow-sm border border-gray-100 dark:border-gray-700 overflow-hidden mb-8">
            <div onClick={handleVersionClick}>
              <SettingItem 
                icon={Shield}
                iconBg="bg-gray-100 dark:bg-gray-700"
                iconColor="text-gray-600 dark:text-gray-300"
                title="关于应用"
                desc="Version 1.1.0 (Build 20241205)"
              />
            </div>
            <SettingItem 
              icon={AlertTriangle}
              iconBg="bg-yellow-100 dark:bg-yellow-900/30"
              iconColor="text-yellow-600 dark:text-yellow-400"
              title="反馈与建议"
              desc="发现Bug？请联系：quentincrane@163.com"
              onClick={() => {
                 // Copy email to clipboard
                 const email = 'quentincrane@163.com'
                 navigator.clipboard.writeText(email).then(() => {
                   alert(`邮箱 ${email} 已复制到剪贴板`)
                   window.location.href = `mailto:${email}`
                 }).catch(() => {
                   window.location.href = `mailto:${email}`
                 })
              }}
            />
          </div>
          <div className="text-center text-xs text-gray-400 pb-8">
            Made with ❤️ by CyanCrane
          </div>
        </div>
      )}
    </div>
  )

  return (
    <PageTransition>
      <div className="pb-24 pt-6 max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-[calc(100vh-6rem)]">
        <div className="flex flex-col md:flex-row md:space-x-8 h-full">
          
          {/* Desktop Sidebar */}
                <div className="hidden md:block w-64 flex-shrink-0">
                  <h1 className="text-2xl font-bold text-gray-900 dark:text-white mb-6 flex items-center px-2">
                    <SettingsIcon className="w-7 h-7 mr-3 text-green-600" />
                    设置
                  </h1>
                  
                  {/* Profile Card in Sidebar */}
                  <div className="mb-6">
                     <ProfileSettings />
                  </div>

                  <nav className="space-y-1">
                    {navigationItems.map((item) => {
                      const Icon = item.icon
                      return (
                        <button
                          key={item.id}
                          onClick={() => setActiveTab(item.id)}
                          className={`w-full flex items-center px-4 py-3 text-sm font-medium rounded-xl transition-all duration-200 ${
                            activeTab === item.id
                              ? 'bg-green-50 dark:bg-green-900/30 text-green-700 dark:text-green-400 shadow-sm'
                              : 'text-gray-600 dark:text-gray-400 hover:bg-gray-50 dark:hover:bg-gray-800 hover:text-gray-900 dark:hover:text-white'
                          }`}
                        >
                          <Icon className={`mr-3 h-5 w-5 ${activeTab === item.id ? 'text-green-600' : 'text-gray-400'}`} />
                          {item.label}
                        </button>
                      )
                    })}
                  </nav>
                </div>

                {/* Mobile Header */}
                <div className="md:hidden mb-6">
                  <h1 className="text-2xl font-bold text-gray-900 dark:text-white flex items-center">
                    <SettingsIcon className="w-7 h-7 mr-3 text-green-600" />
                    设置
                  </h1>
                </div>

                {/* Content Area */}
                <div id="settings-content" className="flex-1 md:bg-gray-50 dark:md:bg-gray-900 md:rounded-3xl md:p-8 md:overflow-y-auto md:shadow-inner scrollbar-hide">
            {renderContent()}
          </div>
        </div>

        <ExportModal 
          isOpen={showExportModal} 
          onClose={() => setShowExportModal(false)} 
          data={prepareExportData()} 
        />
      </div>
    </PageTransition>
  )
}
