import { useEffect } from 'react'
import { useThemeStore, themeColors } from '../stores/theme'

export default function ThemeController() {
  const { themeMode, themeColor, themeIntensity, layoutDensity, privacyMode, darkStartTime, darkEndTime } = useThemeStore()

  useEffect(() => {
    const root = document.documentElement

    const applyThemeClass = (name: 'light' | 'dark') => {
      root.classList.remove('light', 'dark')
      root.classList.add(name)
    }

    if (themeMode === 'system') {
      const systemDark = window.matchMedia('(prefers-color-scheme: dark)')
      applyThemeClass(systemDark.matches ? 'dark' : 'light')
      const listener = (e: MediaQueryListEvent) => applyThemeClass(e.matches ? 'dark' : 'light')
      systemDark.addEventListener('change', listener)
      return () => systemDark.removeEventListener('change', listener)
    } else if (themeMode === 'time') {
      const checkTime = () => {
        const now = new Date()
        const currentMinutes = now.getHours() * 60 + now.getMinutes()
        
        const [startH, startM] = darkStartTime.split(':').map(Number)
        const [endH, endM] = darkEndTime.split(':').map(Number)
        
        const startMinutes = startH * 60 + startM
        const endMinutes = endH * 60 + endM
        
        let isDark = false
        if (startMinutes < endMinutes) {
          // e.g. 09:00 to 17:00 (Day mode? No, usually start is dark start. e.g. 18:00 to 06:00)
          // Wait, user sets "Dark Mode Start" and "End".
          // If start < end (e.g. 00:00 to 06:00), then inside is dark.
          isDark = currentMinutes >= startMinutes && currentMinutes < endMinutes
        } else {
          // e.g. 18:00 to 06:00. Crosses midnight.
          isDark = currentMinutes >= startMinutes || currentMinutes < endMinutes
        }
        
        applyThemeClass(isDark ? 'dark' : 'light')
      }
      
      checkTime()
      const interval = setInterval(checkTime, 60000) // Check every minute
      return () => clearInterval(interval)
    } else {
      applyThemeClass(themeMode)
    }
  }, [themeMode, darkStartTime, darkEndTime])

  useEffect(() => {
    const root = document.documentElement
    const palette = themeColors[themeColor]
    if (palette) {
      Object.entries(palette).forEach(([k, v]) => {
        root.style.setProperty(`--primary-${k}`, v)
      })
    }
    root.setAttribute('data-intensity', themeIntensity)
    root.setAttribute('data-layout', layoutDensity)
    root.setAttribute('data-privacy', privacyMode ? 'true' : 'false')
  }, [themeColor, themeIntensity, layoutDensity, privacyMode])

  return null
}
