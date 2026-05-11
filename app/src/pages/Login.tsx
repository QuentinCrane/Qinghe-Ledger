import { useState, useEffect } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { supabase } from '../lib/supabase'
import { useAuthStore } from '../stores/auth'
import { useUserStore } from '../stores/user'
import { User, Lock, Smartphone, AlertTriangle, CheckCircle } from 'lucide-react'
import { motion, AnimatePresence } from 'framer-motion'
import { soundManager } from '../utils/sound'

export default function Login() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')
  const { setUser } = useAuthStore()
  const { setProfile, profile } = useUserStore()
  const navigate = useNavigate()

  // Local Mode Setup State
  const [showLocalSetup, setShowLocalSetup] = useState(false)
  const [localName, setLocalName] = useState('')
  const [localAvatar, setLocalAvatar] = useState('🦁')

  const AVATARS = ['🦁', '🐼', '🐨', '🦊', '🐯', '🐶', '🐱', '🐹']

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault()
    setLoading(true)
    setError('')

    try {
      const { data, error } = await supabase.auth.signInWithPassword({
        email,
        password,
      })

      if (error) throw error

      setUser(data.user)
      navigate('/')
    } catch (error: any) {
      setError(error.message)
    } finally {
      setLoading(false)
    }
  }

  const handleLocalModeStart = () => {
    if (profile?.setupCompleted) {
      handleEnterLocalMode()
    } else {
      setShowLocalSetup(true)
    }
  }

  const handleEnterLocalMode = () => {
    const mockUser: any = { id: 'local-user', email: 'local@device.com' }
    localStorage.setItem('local_login_session', 'true')
    setUser(mockUser, 'local')
    
    if (!profile) {
       setProfile({
         username: localName || '本地用户',
         avatar: localAvatar,
         setupCompleted: true
       })
    }
    
    navigate('/')
  }

  const handleSaveLocalProfile = () => {
    if (!localName.trim()) {
      setError('请输入昵称')
      return
    }
    setProfile({
      username: localName,
      avatar: localAvatar,
      setupCompleted: true
    })
    soundManager.playSuccess()
    handleEnterLocalMode()
  }
  
  // Hidden Admin Shortcut Logic
  const [titleClickCount, setTitleClickCount] = useState(0)
  const handleTitleClick = () => {
    const newCount = titleClickCount + 1
    setTitleClickCount(newCount)
    if (newCount === 5) {
      navigate('/admin')
      setTitleClickCount(0)
    }
  }

  return (
    <div className="min-h-screen flex items-center justify-center bg-gray-50 py-12 px-4 sm:px-6 lg:px-8 relative overflow-hidden">
      {/* Background Decoration */}
      <div className="absolute top-[-10%] right-[-10%] w-[500px] h-[500px] bg-green-100/50 rounded-full blur-3xl pointer-events-none" />
      <div className="absolute bottom-[-10%] left-[-10%] w-[500px] h-[500px] bg-blue-100/50 rounded-full blur-3xl pointer-events-none" />


      <div className="max-w-md w-full space-y-8 relative z-10">
        <div>
          <h2 
            className="mt-6 text-center text-3xl font-extrabold text-gray-900 select-none cursor-default"
            onClick={handleTitleClick}
          >
            欢迎回来
          </h2>
          <p className="mt-2 text-center text-sm text-gray-600">
            请使用本地模式管理您的预算
          </p>
        </div>

        {/* Main Login Form */}
        <div className="mt-8 space-y-6">
          {error && (
            <div className="bg-red-50 border border-red-200 text-red-700 px-4 py-3 rounded-md text-sm flex items-center">
              <AlertTriangle className="w-4 h-4 mr-2" />
              {error}
            </div>
          )}
          
          <div>
            <button
              type="button"
              onClick={handleLocalModeStart}
              className="group relative w-full flex justify-center items-center py-4 px-4 border border-transparent shadow-lg text-base font-medium rounded-xl text-white bg-green-600 hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-green-500 transition-all transform hover:scale-[1.02]"
            >
              <Smartphone className="w-6 h-6 mr-3 text-green-100" />
              进入本地模式 (离线使用)
            </button>
            <p className="mt-4 text-center text-xs text-gray-500">
              数据仅存储在您的设备上，无需联网，安全隐私
            </p>
          </div>
        </div>
      </div>

      {/* Local Mode Setup Modal */}
      <AnimatePresence>
        {showLocalSetup && (
          <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
            <motion.div 
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              className="absolute inset-0 bg-black/40 backdrop-blur-sm"
              onClick={() => setShowLocalSetup(false)}
            />
            <motion.div 
              initial={{ scale: 0.95, opacity: 0, y: 20 }}
              animate={{ scale: 1, opacity: 1, y: 0 }}
              exit={{ scale: 0.95, opacity: 0, y: 20 }}
              className="bg-white rounded-2xl shadow-xl p-6 w-full max-w-sm relative z-10 overflow-hidden"
            >
               {/* Modal Header */}
               <div className="text-center mb-6">
                 <div className="w-16 h-16 bg-green-100 rounded-full flex items-center justify-center mx-auto mb-4">
                   <User className="w-8 h-8 text-green-600" />
                 </div>
                 <h3 className="text-xl font-bold text-gray-900">设置本地档案</h3>
                 <p className="text-sm text-gray-500 mt-1">即使是离线模式，也要有个性</p>
               </div>

               {/* Avatar Selection */}
               <div className="mb-6">
                 <label className="block text-xs font-medium text-gray-700 mb-2 text-center">选择头像</label>
                 <div className="flex justify-center gap-2 flex-wrap">
                   {AVATARS.map(av => (
                     <button
                       key={av}
                       onClick={() => setLocalAvatar(av)}
                       className={`w-10 h-10 rounded-full flex items-center justify-center text-xl transition-all ${
                         localAvatar === av ? 'bg-green-100 ring-2 ring-green-500 scale-110' : 'bg-gray-50 hover:bg-gray-100'
                       }`}
                     >
                       {av}
                     </button>
                   ))}
                 </div>
               </div>

               {/* Name Input */}
               <div className="mb-6">
                 <label className="block text-xs font-medium text-gray-700 mb-2">您的昵称</label>
                 <input
                   type="text"
                   value={localName}
                   onChange={e => setLocalName(e.target.value)}
                   className="block w-full border border-gray-200 rounded-xl shadow-sm py-3 px-4 focus:outline-none focus:ring-2 focus:ring-green-500 focus:border-transparent text-center bg-gray-50 focus:bg-white transition-all"
                   placeholder="给自己起个名字吧"
                 />
               </div>

               {/* Warning Banner */}
               <div className="bg-yellow-50 border border-yellow-100 rounded-xl p-3 mb-6 flex items-start">
                 <AlertTriangle className="w-5 h-5 text-yellow-600 mr-2 flex-shrink-0 mt-0.5" />
                 <p className="text-xs text-yellow-700 leading-relaxed">
                   <span className="font-bold">重要提示：</span>
                   本地模式数据仅存储在当前设备浏览器中。清除缓存或卸载应用可能导致数据丢失。请定期导出备份。
                 </p>
               </div>

               {/* Actions */}
               <div className="flex gap-3">
                 <button
                   onClick={() => setShowLocalSetup(false)}
                   className="flex-1 py-3 px-4 border border-gray-200 rounded-xl text-sm font-medium text-gray-600 hover:bg-gray-50 transition-colors"
                 >
                   返回
                 </button>
                 <button
                   onClick={handleSaveLocalProfile}
                  className="flex-1 py-3 px-4 bg-green-600 rounded-xl text-sm font-medium text-white hover:bg-green-700 shadow-lg shadow-green-200 transition-all"
                >
                  进入本地模式
                </button>
               </div>
            </motion.div>
          </div>
        )}
      </AnimatePresence>
    </div>
  )
}
