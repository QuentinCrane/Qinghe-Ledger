import { useEffect } from 'react'
import { useNavigate } from 'react-router-dom'

export default function Register() {
  const navigate = useNavigate()

  useEffect(() => {
    // Redirect to login page as email registration is disabled
    navigate('/login', { replace: true })
  }, [navigate])

  return null
}
