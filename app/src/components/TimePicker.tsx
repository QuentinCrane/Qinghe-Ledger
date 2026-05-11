import React, { useState, useRef, useEffect } from 'react'
import { createPortal } from 'react-dom'
import { motion, AnimatePresence } from 'framer-motion'
import { Clock, ChevronDown, ToggleLeft, ToggleRight } from 'lucide-react'
import { useThemeStore } from '../stores/theme'

interface TimePickerProps {
  value: string
  onChange: (time: string) => void
  label?: string
  className?: string
  use12Hours?: boolean
  showSeconds?: boolean
  minuteStep?: number
}

const TimePicker: React.FC<TimePickerProps> = ({ value, onChange, label = '时间', className = '', use12Hours = false, showSeconds = false, minuteStep = 1 }) => {
  const [isOpen, setIsOpen] = useState(false)
  const containerRef = useRef<HTMLDivElement>(null)
  const [position, setPosition] = useState({ top: 0, left: 0, width: 0 })
  const [isMobile, setIsMobile] = useState(
    !!(window as any).Capacitor || /Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent)
  )
  const { themeColor } = useThemeStore()

  // Parse current value (HH:mm[:ss])
  const parts = value ? value.split(':').map(Number) : [0, 0]
  const [hours, setHours] = useState(parts[0] || 0)
  const [minutes, setMinutes] = useState(parts[1] || 0)
  const [seconds, setSeconds] = useState(parts[2] || 0)
  const [isAM, setIsAM] = useState(true)

  useEffect(() => {
    const update = () => setIsMobile(
      !!(window as any).Capacitor || /Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent)
    )
    window.addEventListener('resize', update)
    update()
    return () => window.removeEventListener('resize', update)
  }, [])

  useEffect(() => {
    if (value) {
      const [h, m, s] = value.split(':').map(Number)
      if (!isNaN(h)) setHours(h)
      if (!isNaN(m)) setMinutes(m)
      if (!isNaN(s)) setSeconds(s)
    }
  }, [value])

  const handleOpen = () => {
    if (containerRef.current) {
      const rect = containerRef.current.getBoundingClientRect()
      setPosition({
        top: rect.bottom + 8,
        left: rect.left,
        width: rect.width
      })
    }
    setIsOpen(true)
  }

  const to24Hour = (h: number) => {
    if (!use12Hours) return h
    const base = h % 12
    return isAM ? base : (base + 12) % 24
  }

  const handleTimeChange = (newH: number, newM: number, newS?: number) => {
    const h24 = to24Hour(newH)
    setHours(h24)
    setMinutes(newM)
    if (showSeconds && typeof newS === 'number') setSeconds(newS)
    const formatted = `${h24.toString().padStart(2, '0')}:${newM.toString().padStart(2, '0')}${showSeconds ? `:${(newS ?? seconds).toString().padStart(2, '0')}` : ''}`
    onChange(formatted)
  }

  const hourOptions = Array.from({ length: use12Hours ? 12 : 24 }, (_, i) => use12Hours ? (i + 1) : i)
  const minuteOptions = Array.from({ length: 60 / minuteStep }, (_, i) => i * minuteStep)
  const secondOptions = Array.from({ length: 60 }, (_, i) => i)

  const renderTimeContent = () => (
    <>
      <div className="flex items-center justify-between mb-3">
        <div className="flex items-center gap-2 text-xs text-gray-500">
          <span className="font-bold">格式</span>
          <button type="button" onClick={() => setIsAM(true)} className={`px-2 py-1 rounded-lg ${use12Hours ? (isAM ? 'bg-primary-600 text-white' : 'bg-gray-100 dark:bg-gray-700 text-gray-700 dark:text-gray-200') : 'cursor-not-allowed opacity-50'}`}>AM</button>
          <button type="button" onClick={() => setIsAM(false)} className={`px-2 py-1 rounded-lg ${use12Hours ? (!isAM ? 'bg-primary-600 text-white' : 'bg-gray-100 dark:bg-gray-700 text-gray-700 dark:text-gray-200') : 'cursor-not-allowed opacity-50'}`}>PM</button>
        </div>
        <button type="button" onClick={() => {
          const now = new Date()
          const h = use12Hours ? ((now.getHours() % 12) || 12) : now.getHours()
          setIsAM(now.getHours() < 12)
          handleTimeChange(h, now.getMinutes(), showSeconds ? now.getSeconds() : undefined)
        }} className="px-3 py-1.5 rounded-lg bg-gray-100 dark:bg-gray-700 text-gray-700 dark:text-gray-200 text-xs">现在</button>
      </div>

      <div className="flex justify-center space-x-4 h-48">
        {/* Hours Column */}
        <div className="flex-1 flex flex-col items-center">
          <span className="text-xs font-bold text-gray-400 mb-2 uppercase tracking-wider">时</span>
          <div className="w-full h-full overflow-y-auto scrollbar-hide snap-y snap-mandatory rounded-lg bg-gray-50 dark:bg-gray-900">
            {hourOptions.map((h) => (
              <button
                key={h}
                type="button"
                onClick={() => handleTimeChange(h, minutes, seconds)}
                className={`w-full py-2 text-center snap-center transition-colors ${
                  (use12Hours ? ((hours % 12) || 12) === h : h === hours)
                    ? 'bg-primary-600 text-white font-bold' 
                    : 'text-gray-600 dark:text-gray-400 hover:bg-gray-200 dark:hover:bg-gray-800'
                }`}
              >
                {h.toString().padStart(2, '0')}
              </button>
            ))}
          </div>
        </div>

        {/* Separator */}
        <div className="flex items-center text-gray-300 font-bold text-xl pb-6">:</div>

        {/* Minutes Column */}
        <div className="flex-1 flex flex-col items-center">
          <span className="text-xs font-bold text-gray-400 mb-2 uppercase tracking-wider">分</span>
          <div className="w-full h-full overflow-y-auto scrollbar-hide snap-y snap-mandatory rounded-lg bg-gray-50 dark:bg-gray-900">
            {minuteOptions.map((m) => (
              <button
                key={m}
                type="button"
                onClick={() => handleTimeChange(use12Hours ? ((hours % 12) || 12) : hours, m, seconds)}
                className={`w-full py-2 text-center snap-center transition-colors ${
                  m === minutes 
                    ? 'bg-primary-600 text-white font-bold' 
                    : 'text-gray-600 dark:text-gray-400 hover:bg-gray-200 dark:hover:bg-gray-800'
                }`}
              >
                {m.toString().padStart(2, '0')}
              </button>
            ))}
          </div>
        </div>

        {showSeconds && (
          <>
            <div className="flex items-center text-gray-300 font-bold text-xl pb-6">:</div>
            <div className="flex-1 flex flex-col items-center">
              <span className="text-xs font-bold text-gray-400 mb-2 uppercase tracking-wider">秒</span>
              <div className="w-full h-full overflow-y-auto scrollbar-hide snap-y snap-mandatory rounded-lg bg-gray-50 dark:bg-gray-900">
                {secondOptions.map((s) => (
                  <button
                    key={s}
                    type="button"
                    onClick={() => handleTimeChange(use12Hours ? ((hours % 12) || 12) : hours, minutes, s)}
                    className={`w-full py-2 text-center snap-center transition-colors ${
                      s === seconds 
                        ? 'bg-primary-600 text-white font-bold' 
                        : 'text-gray-600 dark:text-gray-400 hover:bg-gray-200 dark:hover:bg-gray-800'
                    }`}
                  >
                    {s.toString().padStart(2, '0')}
                  </button>
                ))}
              </div>
            </div>
          </>
        )}
      </div>
      
      <div className="mt-4 pt-3 border-t border-gray-100 dark:border-gray-700">
          <button 
              type="button"
              onClick={() => setIsOpen(false)}
              className="w-full py-2 bg-gray-100 dark:bg-gray-700 hover:bg-gray-200 dark:hover:bg-gray-600 text-gray-700 dark:text-gray-200 font-medium rounded-lg transition-colors text-sm"
          >
              确认
          </button>
      </div>
    </>
  )

  return (
    <div className={`relative ${className}`} ref={containerRef}>
      {label && <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">{label}</label>}
      <button
        type="button"
        onClick={handleOpen}
        className="w-full flex items-center justify-between px-4 py-3 bg-white dark:bg-gray-800 border border-gray-200 dark:border-gray-700 rounded-xl focus:outline-none focus:ring-2 focus:ring-primary-500 focus:border-transparent transition-all hover:bg-gray-50 dark:hover:bg-gray-700"
      >
        <div className="flex items-center text-gray-700 dark:text-gray-200">
          <Clock className="w-5 h-5 mr-3 text-gray-400" />
          <span className="text-lg font-medium tracking-wide">
            {hours.toString().padStart(2, '0')}:{minutes.toString().padStart(2, '0')}{showSeconds ? `:${seconds.toString().padStart(2, '0')}` : ''}
          </span>
        </div>
        <ChevronDown className={`w-5 h-5 text-gray-400 transition-transform ${isOpen ? 'transform rotate-180' : ''}`} />
      </button>

      {createPortal(
        <AnimatePresence>
          {isOpen && (
            <>
              <div 
                className={`fixed inset-0 z-[10000] ${isMobile ? 'bg-black/40 backdrop-blur-sm' : 'bg-transparent'}`}
                onClick={() => setIsOpen(false)}
              />
              {isMobile ? (
                <motion.div
                  initial={{ y: '100%' }}
                  animate={{ y: 0 }}
                  exit={{ y: '100%' }}
                  transition={{ type: 'spring', damping: 25, stiffness: 300 }}
                  className="fixed bottom-0 left-0 right-0 z-[10001] bg-white dark:bg-gray-800 rounded-t-[2rem] shadow-2xl overflow-hidden"
                >
                  <div className="w-12 h-1.5 bg-gray-300 dark:bg-gray-600 rounded-full mx-auto mt-3 mb-2" />
                  <div className="p-6 pb-10">
                    {renderTimeContent()}
                  </div>
                </motion.div>
              ) : (
                <motion.div
                  initial={{ opacity: 0, y: -10, scale: 0.95 }}
                  animate={{ opacity: 1, y: 0, scale: 1 }}
                  exit={{ opacity: 0, y: -10, scale: 0.95 }}
                  transition={{ duration: 0.15 }}
                  style={{
                    position: 'fixed',
                    top: position.top,
                    left: position.left,
                    width: position.width,
                    zIndex: 10001
                  }}
                  className="bg-white dark:bg-gray-800 rounded-2xl shadow-2xl border border-gray-100 dark:border-gray-700 overflow-hidden p-4"
                >
                  {renderTimeContent()}
                </motion.div>
              )}
            </>
          )}
        </AnimatePresence>,
        document.body
      )}
    </div>
  )
}

export default TimePicker
