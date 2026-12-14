import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react'
import { applyTheme, themeColors } from '../data/themes'
import { generateDemoSessions } from '../utils/analysis'

// ---------------------------------------------------------------------------
// Prototype state store. Persists to localStorage only (no backend).
// Passwords are stored in plain text in the browser purely for the demo
// login flow — a real build must use a proper authentication service.
// ---------------------------------------------------------------------------

const STORAGE_KEY = 'cricksense.v1'
export const DEMO_EMAIL = 'demo@cricksense.app'
export const DEMO_PASSWORD = 'demo1234'

const DEFAULT_SETTINGS = {
  theme: 'dark',
  accent: 'cricket',
  units: 'kmh',
  notifications: { sessionSummary: true, weeklyReport: true, personalBest: true, tips: false },
  reduceMotion: false,
  autoDetect: true,
}

const defaultProfile = (name, email, extra = {}) => ({
  name,
  email,
  age: 21,
  style: 'Fast',
  arm: 'Right-arm',
  team: 'University XI',
  avatar: null,
  joined: new Date().toISOString(),
  ...extra,
})

function seedStore() {
  const profile = defaultProfile('Ali Raza', DEMO_EMAIL, { age: 22, team: 'University XI – FYP Demo' })
  return {
    users: { [DEMO_EMAIL]: { password: DEMO_PASSWORD } },
    data: { [DEMO_EMAIL]: { profile, sessions: generateDemoSessions(profile), settings: DEFAULT_SETTINGS } },
    session: null,
  }
}

function load() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY)
    if (raw) {
      const parsed = JSON.parse(raw)
      if (parsed?.users && parsed?.data) return parsed
    }
  } catch {
    /* storage unavailable – fall through */
  }
  return seedStore()
}

const AppContext = createContext(null)

export function AppProvider({ children }) {
  const [store, setStore] = useState(load)
  const [toasts, setToasts] = useState([])
  const toastId = useRef(0)

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(store))
    } catch {
      /* ignore quota / private mode */
    }
  }, [store])

  const email = store.session
  const userData = email ? store.data[email] : null
  const settings = userData?.settings || DEFAULT_SETTINGS

  useEffect(() => {
    applyTheme(settings.theme, settings.accent)
    document.documentElement.classList.toggle('reduce-motion', !!settings.reduceMotion)
  }, [settings.theme, settings.accent, settings.reduceMotion])

  const colors = useMemo(() => themeColors(settings.theme, settings.accent), [settings.theme, settings.accent])

  const toast = useCallback((message, type = 'success') => {
    const id = ++toastId.current
    setToasts((t) => [...t, { id, message, type }])
    setTimeout(() => setToasts((t) => t.filter((x) => x.id !== id)), 3600)
  }, [])
  const dismissToast = useCallback((id) => setToasts((t) => t.filter((x) => x.id !== id)), [])

  const updateUser = useCallback(
    (fn) =>
      setStore((s) => {
        if (!s.session) return s
        return { ...s, data: { ...s.data, [s.session]: fn(s.data[s.session]) } }
      }),
    [],
  )

  const api = useMemo(
    () => ({
      login(rawEmail, password) {
        const e = rawEmail.trim().toLowerCase()
        const u = store.users[e]
        if (!u) return { ok: false, error: 'No account found with this email.' }
        if (u.password !== password) return { ok: false, error: 'Incorrect password. Please try again.' }
        setStore((s) => ({ ...s, session: e }))
        return { ok: true }
      },
      signup({ name, email: rawEmail, password, style, arm, loadSample }) {
        const e = rawEmail.trim().toLowerCase()
        if (store.users[e]) return { ok: false, error: 'An account with this email already exists.' }
        const profile = defaultProfile(name.trim(), e, { style, arm })
        const sessions = loadSample ? generateDemoSessions(profile, 10, e.length * 97 + 11) : []
        setStore((s) => ({
          users: { ...s.users, [e]: { password } },
          data: { ...s.data, [e]: { profile, sessions, settings: DEFAULT_SETTINGS } },
          session: e,
        }))
        return { ok: true }
      },
      accountExists: (e) => !!store.users[e.trim().toLowerCase()],
      logout() {
        setStore((s) => ({ ...s, session: null }))
      },
      updateProfile(patch) {
        updateUser((u) => ({ ...u, profile: { ...u.profile, ...patch } }))
      },
      changePassword(current, next) {
        if (store.users[email]?.password !== current) return { ok: false, error: 'Current password is incorrect.' }
        setStore((s) => ({ ...s, users: { ...s.users, [email]: { ...s.users[email], password: next } } }))
        return { ok: true }
      },
      updateSettings(patch) {
        updateUser((u) => ({ ...u, settings: { ...u.settings, ...patch } }))
      },
      addSession(session) {
        updateUser((u) => ({ ...u, sessions: [session, ...u.sessions] }))
      },
      deleteSession(id) {
        updateUser((u) => ({ ...u, sessions: u.sessions.filter((s) => s.id !== id) }))
      },
      restoreDemoData() {
        updateUser((u) => ({ ...u, sessions: generateDemoSessions(u.profile) }))
      },
      clearSessions() {
        updateUser((u) => ({ ...u, sessions: [] }))
      },
    }),
    [store.users, email, updateUser],
  )

  const value = {
    isAuthed: !!email,
    profile: userData?.profile,
    sessions: userData?.sessions || [],
    settings,
    colors,
    toast,
    toasts,
    dismissToast,
    ...api,
  }
  return <AppContext.Provider value={value}>{children}</AppContext.Provider>
}

export const useApp = () => useContext(AppContext)
