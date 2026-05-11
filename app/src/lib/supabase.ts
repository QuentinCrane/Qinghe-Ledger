import { createClient } from '@supabase/supabase-js'

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL || ''
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY || ''

const isValidUrl = (url: string) => /^https?:\/\//.test(url)

export const isSupabaseConfigured = Boolean(supabaseUrl && supabaseAnonKey && isValidUrl(supabaseUrl))

let client: any = null
if (isSupabaseConfigured) {
  client = createClient(supabaseUrl, supabaseAnonKey)
} else {
  console.warn('后端未配置：请设置 VITE_SUPABASE_URL 和 VITE_SUPABASE_ANON_KEY')
  const errorObj = { message: '后端未配置，请设置 VITE_SUPABASE_URL/VITE_SUPABASE_ANON_KEY' }
  client = {
    auth: {
      async signInWithPassword() { return { data: null, error: errorObj } },
      async signUp() { return { data: null, error: errorObj } },

      async signOut() { return { error: null } },
      async getUser() { return { data: { user: null }, error: null } },
      async getSession() { return { data: { session: null }, error: null } },
      onAuthStateChange() { 
        return { 
          data: { subscription: { unsubscribe() {} } }
        }
      },
    },
    from() {
      return {
        async select() { return { data: [], error: null } },
        async insert() { return { data: null, error: errorObj } },
        async update() { return { data: null, error: errorObj } },
        async delete() { return { data: null, error: errorObj } },
      }
    },
  }
}

export const supabase = client
