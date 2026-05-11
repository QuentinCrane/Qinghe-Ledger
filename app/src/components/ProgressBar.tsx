import { motion } from 'framer-motion'

interface ProgressBarProps {
  value: number
  max: number
  color?: string
  height?: number
  showLabel?: boolean
  animated?: boolean
}

export default function ProgressBar({ 
  value, 
  max, 
  color = '#10B981', 
  height = 8,
  showLabel = false,
  animated = true
}: ProgressBarProps) {
  const rawPercentage = (value / max) * 100
  const visualPercentage = Math.min(rawPercentage, 100)
  const displayPercentage = rawPercentage.toFixed(0)

  return (
    <div className="w-full">
      {showLabel && (
        <div className="flex justify-between text-xs mb-1">
          <span className="font-medium text-gray-700">{displayPercentage}%</span>
          <span className="text-gray-500">{value}/{max}</span>
        </div>
      )}
      <div className="w-full bg-gray-100 rounded-full overflow-hidden" style={{ height }}>
        <motion.div
          className="h-full rounded-full relative overflow-hidden"
          style={{ backgroundColor: color }}
          initial={{ width: 0 }}
          animate={{ width: `${visualPercentage}%` }}
          transition={{ duration: 1, ease: "easeOut" }}
        >
          {/* Striped Animation Overlay */}
          {animated && (
            <motion.div
              className="absolute inset-0 opacity-30"
              style={{
                backgroundImage: 'linear-gradient(45deg,rgba(255,255,255,.15) 25%,transparent 25%,transparent 50%,rgba(255,255,255,.15) 50%,rgba(255,255,255,.15) 75%,transparent 75%,transparent)',
                backgroundSize: '1rem 1rem'
              }}
              animate={{
                backgroundPosition: ['0 0', '1rem 0']
              }}
              transition={{
                repeat: Infinity,
                duration: 1,
                ease: "linear"
              }}
            />
          )}
        </motion.div>
      </div>
    </div>
  )
}
