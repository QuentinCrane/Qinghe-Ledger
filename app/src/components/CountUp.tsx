import { useEffect, useState } from 'react'
import { motion, useSpring, useTransform } from 'framer-motion'

interface CountUpProps {
  value: number
  prefix?: string
  suffix?: string
  decimals?: number
  className?: string
  duration?: number
}

export default function CountUp({ 
  value, 
  prefix = '', 
  suffix = '', 
  decimals = 2,
  className = '',
  duration = 1.5
}: CountUpProps) {
  const spring = useSpring(0, { duration: duration * 1000, bounce: 0 })
  const display = useTransform(spring, (current) => 
    prefix + current.toFixed(decimals) + suffix
  )

  useEffect(() => {
    spring.set(value)
  }, [value, spring])

  return <motion.span className={className}>{display}</motion.span>
}
