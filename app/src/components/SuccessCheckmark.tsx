import { motion } from 'framer-motion'
import { Check } from 'lucide-react'

interface SuccessCheckmarkProps {
  size?: number
  color?: string
}

export default function SuccessCheckmark({ size = 100, color = '#10B981' }: SuccessCheckmarkProps) {
  const circleVariants = {
    hidden: { pathLength: 0, opacity: 0 },
    visible: {
      pathLength: 1,
      opacity: 1,
      transition: {
        duration: 0.5
      }
    }
  }

  const checkVariants = {
    hidden: { pathLength: 0, opacity: 0 },
    visible: {
      pathLength: 1,
      opacity: 1,
      transition: {
        delay: 0.3,
        duration: 0.4
      }
    }
  }

  return (
    <div className="flex items-center justify-center">
      <motion.svg
        width={size}
        height={size}
        viewBox="0 0 100 100"
        initial="hidden"
        animate="visible"
      >
        <motion.circle
          cx="50"
          cy="50"
          r="45"
          stroke={color}
          strokeWidth="5"
          fill="none"
          variants={circleVariants}
        />
        <motion.path
          d="M25 50 L45 70 L75 35"
          stroke={color}
          strokeWidth="5"
          fill="none"
          strokeLinecap="round"
          strokeLinejoin="round"
          variants={checkVariants}
        />
      </motion.svg>
    </div>
  )
}
