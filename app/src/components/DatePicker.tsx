import React, { useState, useRef, useEffect } from 'react'
import { createPortal } from 'react-dom'
import { motion, AnimatePresence } from 'framer-motion'
import { Calendar as CalendarIcon, ChevronLeft, ChevronRight, ChevronDown } from 'lucide-react'
import { format, addMonths, subMonths, startOfMonth, endOfMonth, eachDayOfInterval, isSameDay, isToday, getDay, setYear, setMonth } from 'date-fns'
import { zhCN } from 'date-fns/locale'

interface DatePickerProps {
  value: string
  onChange: (date: string) => void
  label?: string
  className?: string
}

const DatePicker: React.FC<DatePickerProps> = ({ value, onChange, label = '日期', className = '' }) => {
  const [isOpen, setIsOpen] = useState(false)
  const containerRef = useRef<HTMLDivElement>(null)
  const [position, setPosition] = useState({ top: 0, left: 0, width: 0 })
  const [isMobile, setIsMobile] = useState(
    !!(window as any).Capacitor || /Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent)
  )
  
  const [currentMonth, setCurrentMonth] = useState(new Date())
  const [selectedDate, setSelectedDate] = useState(value ? new Date(value) : new Date())
  const [viewMode, setViewMode] = useState<'days' | 'months' | 'years'>('days')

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
      const date = new Date(value)
      setSelectedDate(date)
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

  const handleDateClick = (date: Date) => {
    setSelectedDate(date)
    onChange(format(date, 'yyyy-MM-dd'))
    setIsOpen(false)
  }

  const nextMonth = () => setCurrentMonth(addMonths(currentMonth, 1))
  const prevMonth = () => setCurrentMonth(subMonths(currentMonth, 1))

  const days = eachDayOfInterval({
    start: startOfMonth(currentMonth),
    end: endOfMonth(currentMonth),
  })

  // Calculate padding days for the start of the month
  const startDay = getDay(startOfMonth(currentMonth))
  const paddingDays = Array.from({ length: startDay }, (_, i) => i)

  const weekDays = ['日', '一', '二', '三', '四', '五', '六']
  const months = Array.from({ length: 12 }, (_, i) => i)
  const years = Array.from({ length: 12 }, (_, i) => currentMonth.getFullYear() - 5 + i)

  const renderCalendarContent = () => (
    <>
      {/* Header */}
      <div className="flex items-center justify-between mb-4">
        <button onClick={prevMonth} className="p-2 hover:bg-gray-100 dark:hover:bg-gray-700 rounded-full text-gray-600 dark:text-gray-300 transition-colors">
          <ChevronLeft className="w-5 h-5" />
        </button>
        
        <div className="flex space-x-1">
          <button 
              onClick={() => setViewMode(viewMode === 'years' ? 'days' : 'years')}
              className="text-base font-bold text-gray-900 dark:text-white hover:bg-gray-100 dark:hover:bg-gray-700 px-3 py-1.5 rounded-lg transition-colors"
          >
              {format(currentMonth, 'yyyy年')}
          </button>
          <button 
              onClick={() => setViewMode(viewMode === 'months' ? 'days' : 'months')}
              className="text-base font-bold text-gray-900 dark:text-white hover:bg-gray-100 dark:hover:bg-gray-700 px-3 py-1.5 rounded-lg transition-colors"
          >
              {format(currentMonth, 'MM月')}
          </button>
        </div>

        <button onClick={nextMonth} className="p-2 hover:bg-gray-100 dark:hover:bg-gray-700 rounded-full text-gray-600 dark:text-gray-300 transition-colors">
          <ChevronRight className="w-5 h-5" />
        </button>
      </div>

      {/* Days View */}
      {viewMode === 'days' && (
          <div className="animate-in fade-in zoom-in-95 duration-200">
              <div className="grid grid-cols-7 gap-1 mb-2">
                  {weekDays.map(d => (
                      <div key={d} className="text-center text-xs text-gray-400 dark:text-gray-500 font-medium py-1">
                          {d}
                      </div>
                  ))}
              </div>
              <div className="grid grid-cols-7 gap-1">
                  {paddingDays.map(d => <div key={`pad-${d}`} />)}
                  {days.map(day => {
                      const isSelected = isSameDay(day, selectedDate)
                      const isTodayDate = isToday(day)
                      return (
                          <button
                              key={day.toISOString()}
                              onClick={() => handleDateClick(day)}
                              className={`
                                  relative h-10 w-10 sm:h-9 sm:w-9 rounded-full flex items-center justify-center text-sm transition-all mx-auto
                                  ${isSelected 
                                      ? 'bg-green-500 text-white font-bold shadow-md shadow-green-200 dark:shadow-none' 
                                      : isTodayDate 
                                          ? 'bg-green-50 dark:bg-green-900/30 text-green-600 dark:text-green-400 font-bold'
                                          : 'text-gray-700 dark:text-gray-200 hover:bg-gray-100 dark:hover:bg-gray-700'}
                              `}
                          >
                              {format(day, 'd')}
                              {isTodayDate && !isSelected && (
                                  <div className="absolute bottom-1.5 w-1 h-1 bg-green-500 rounded-full"></div>
                              )}
                          </button>
                      )
                  })}
              </div>
          </div>
      )}

      {/* Months View */}
      {viewMode === 'months' && (
          <div className="grid grid-cols-3 gap-3 animate-in fade-in zoom-in-95 duration-200 h-[280px] overflow-y-auto">
              {months.map(m => (
                  <button
                      key={m}
                      onClick={() => {
                          setCurrentMonth(setMonth(currentMonth, m))
                          setViewMode('days')
                      }}
                      className={`py-4 rounded-xl text-sm font-medium transition-colors ${
                          m === currentMonth.getMonth()
                              ? 'bg-green-500 text-white shadow-md'
                              : 'text-gray-700 dark:text-gray-200 hover:bg-gray-100 dark:hover:bg-gray-700 bg-gray-50 dark:bg-gray-700/50'
                      }`}
                  >
                      {m + 1}月
                  </button>
              ))}
          </div>
      )}

      {/* Years View */}
      {viewMode === 'years' && (
          <div className="grid grid-cols-3 gap-3 animate-in fade-in zoom-in-95 duration-200 h-[280px] overflow-y-auto">
              {years.map(y => (
                  <button
                      key={y}
                      onClick={() => {
                          setCurrentMonth(setYear(currentMonth, y))
                          setViewMode('days')
                      }}
                      className={`py-4 rounded-xl text-sm font-medium transition-colors ${
                          y === currentMonth.getFullYear()
                              ? 'bg-green-500 text-white shadow-md'
                              : 'text-gray-700 dark:text-gray-200 hover:bg-gray-100 dark:hover:bg-gray-700 bg-gray-50 dark:bg-gray-700/50'
                      }`}
                  >
                      {y}
                  </button>
              ))}
          </div>
      )}
    </>
  )

  return (
    <div className={`relative ${className}`} ref={containerRef}>
      {label && <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-1">{label}</label>}
      <button
        type="button"
        onClick={handleOpen}
        className="w-full flex items-center justify-between px-4 py-3 bg-white dark:bg-gray-800 border border-gray-200 dark:border-gray-700 rounded-xl focus:outline-none focus:ring-2 focus:ring-green-500 focus:border-transparent transition-all hover:bg-gray-50 dark:hover:bg-gray-700"
      >
        <div className="flex items-center text-gray-700 dark:text-gray-200">
          <CalendarIcon className="w-5 h-5 mr-3 text-gray-400" />
          <span className="text-lg font-medium tracking-wide">
            {format(selectedDate, 'yyyy年MM月dd日', { locale: zhCN })}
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
                    {renderCalendarContent()}
                    <button 
                      onClick={() => setIsOpen(false)}
                      className="w-full mt-6 py-3 bg-gray-100 dark:bg-gray-700 text-gray-700 dark:text-gray-200 rounded-xl font-medium"
                    >
                      取消
                    </button>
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
                  className="bg-white dark:bg-gray-800 rounded-2xl shadow-xl border border-gray-100 dark:border-gray-700 overflow-hidden p-4"
                >
                  {renderCalendarContent()}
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

export default DatePicker
