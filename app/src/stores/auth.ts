import { create } from 'zustand'
import { User } from '@supabase/supabase-js'

interface AuthState {
  user: User | null
  isAuthenticated: boolean
  loginMode: 'local' | 'cloud' | null
  setUser: (user: User | null, mode?: 'local' | 'cloud') => void
  logout: () => void
}

export const useAuthStore = create<AuthState>((set) => ({
  user: null,
  isAuthenticated: false,
  loginMode: null,
  setUser: (user, mode) => set({ user, isAuthenticated: !!user, loginMode: mode || (user ? 'cloud' : null) }),
  logout: () => {
    localStorage.removeItem('local_login_session');
    set({ user: null, isAuthenticated: false, loginMode: null })
  }
}))