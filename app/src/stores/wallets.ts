import { create } from 'zustand'
import { persist } from 'zustand/middleware'

export interface Wallet {
  id: string
  user_id: string
  name: string
  type: 'daily' | 'savings' | 'credit' | 'other'
  balance: number
  color?: string
  created_at: string
}

interface WalletState {
  wallets: Wallet[]
  currentWallet: Wallet | null
  setWallets: (wallets: Wallet[]) => void
  addWallet: (wallet: Wallet) => void
  updateWallet: (id: string, updates: Partial<Wallet>) => void
  deleteWallet: (id: string) => void
  setCurrentWallet: (wallet: Wallet | null) => void
}

export const useWalletStore = create<WalletState>()(
  persist(
    (set) => ({
      wallets: [],
      currentWallet: null,
      setWallets: (wallets) => set({ wallets }),
      addWallet: (wallet) => set((state) => ({ wallets: [...state.wallets, wallet] })),
      updateWallet: (id, updates) => set((state) => ({
        wallets: state.wallets.map(wallet => 
          wallet.id === id ? { ...wallet, ...updates } : wallet
        ),
        currentWallet: state.currentWallet?.id === id 
          ? { ...state.currentWallet, ...updates } 
          : state.currentWallet
      })),
      deleteWallet: (id) => set((state) => ({
        wallets: state.wallets.filter(wallet => wallet.id !== id),
        currentWallet: state.currentWallet?.id === id ? null : state.currentWallet
      })),
      setCurrentWallet: (wallet) => set({ currentWallet: wallet })
    }),
    {
      name: 'wallet-storage',
    }
  )
)