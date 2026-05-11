import { motion } from 'framer-motion'

interface CircularProgressProps {
  value: number
  max: number
  size?: number
  strokeWidth?: number
  color?: string
  trackColor?: string
  children?: React.ReactNode
  showValue?: boolean
  prefix?: string
  suffix?: string
  textClassName?: string
}

export default function CircularProgress({
  value,
  max,
  size = 120,
  strokeWidth = 10,
  color = '#10B981',
  trackColor = '#E5E7EB',
  children,
  showValue = false,
  prefix = '',
  suffix = '',
  textClassName = ''
}: CircularProgressProps) {
  const radius = (size - strokeWidth) / 2
  const circumference = radius * 2 * Math.PI
  
  // Safety checks for value and max to prevent NaN/Infinity
  const safeValue = Number.isFinite(value) ? value : 0
  const safeMax = Number.isFinite(max) && max > 0 ? max : 1
  
  const progress = Math.min(Math.max(safeValue / safeMax, 0), 1)
  const dashoffset = Number.isFinite(circumference) ? (circumference - progress * circumference) : 0

  return (
    <div className="relative flex items-center justify-center" style={{ width: size, height: size }}>
      <svg width={size} height={size} className="transform -rotate-90" style={{ overflow: 'visible' }}>
        {/* Track */}
        <circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          stroke={trackColor}
          strokeWidth={strokeWidth}
          fill="none"
        />
        {/* Progress */}
        <motion.circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          stroke={color}
          strokeWidth={strokeWidth}
          fill="none"
          strokeDasharray={circumference}
          initial={{ strokeDashoffset: circumference }}
          animate={{ strokeDashoffset: dashoffset }}
          transition={{ duration: 1.5, ease: "easeOut" }}
          strokeLinecap="round"
        />
      </svg>
      
      <div className="absolute inset-0 flex flex-col items-center justify-center">
        {showValue ? (
          <div className="text-center">
            <span className={`text-xl font-bold text-gray-900 ${textClassName}`}>{prefix}{value.toFixed(0)}{suffix}</span>
            {children && <div className="text-xs text-gray-500 mt-1">{children}</div>}
          </div>
        ) : (
          children
        )}
      </div>
    </div>
  )
}
