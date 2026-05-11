import { create } from 'zustand'
import { persist } from 'zustand/middleware'

interface LocalProfile {
  username: string
  avatar?: string
  setupCompleted: boolean
  tags?: string[]
}

interface UserState {
  profile: LocalProfile | null
  setProfile: (profile: LocalProfile) => void
  updateProfile: (updates: Partial<LocalProfile>) => void
  clearProfile: () => void
}

export const useUserStore = create<UserState>()(
  persist(
    (set) => ({
      profile: null,
      setProfile: (profile) => set({ profile }),
      updateProfile: (updates) => set((state) => ({
        profile: state.profile ? { ...state.profile, ...updates } : null
      })),
      clearProfile: () => set({ profile: null })
    }),
    {
      name: 'user-profile-storage'
    }
  )
)
