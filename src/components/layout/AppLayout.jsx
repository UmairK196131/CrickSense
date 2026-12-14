import { useEffect, useState } from 'react'
import { Link, NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom'
import { Ellipsis, LogOut, Play, X } from 'lucide-react'
import { useApp } from '../../context/AppContext'
import { Avatar, Logo, Modal, cx } from '../ui'
import { NAV } from './nav'

function useLogout() {
  const { logout, toast } = useApp()
  const navigate = useNavigate()
  return () => {
    logout()
    toast('You have been logged out.', 'info')
    navigate('/login')
  }
}

function Sidebar({ onLogout }) {
  const { profile } = useApp()
  return (
    <aside className="no-print fixed inset-y-0 left-0 z-40 hidden w-64 flex-col border-r border-line/70 bg-surface/80 backdrop-blur-xl lg:flex">
      <div className="px-6 pb-6 pt-7">
        <Link to="/dashboard"><Logo /></Link>
        <p className="mt-1.5 pl-8 text-[11px] text-subtle">Bowling performance analysis</p>
      </div>
      <div className="px-4">
        <Link to="/live" className="btn-primary w-full">
          <Play size={16} fill="currentColor" /> Start New Analysis
        </Link>
      </div>
      <nav className="mt-6 flex-1 space-y-1 overflow-y-auto px-3" aria-label="Main">
        {NAV.map(({ to, label, icon: Icon }) => (
          <NavLink
            key={to}
            to={to}
            className={({ isActive }) =>
              cx(
                'group relative flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-medium transition',
                isActive ? 'bg-accent/10 text-fg' : 'text-muted hover:bg-raised hover:text-fg',
              )
            }
          >
            {({ isActive }) => (
              <>
                <span className={cx('absolute left-0 top-2 bottom-2 w-1 rounded-r-full bg-accent transition-opacity', isActive ? 'opacity-100' : 'opacity-0')} />
                <Icon size={18} className={isActive ? 'text-accent' : 'text-subtle group-hover:text-fg'} />
                {label}
              </>
            )}
          </NavLink>
        ))}
      </nav>
      <div className="m-3 flex items-center gap-3 rounded-xl border border-line bg-raised/60 p-3">
        <Link to="/profile" className="flex min-w-0 flex-1 items-center gap-3">
          <Avatar profile={profile} size={36} />
          <div className="min-w-0">
            <div className="truncate text-sm font-semibold">{profile?.name}</div>
            <div className="truncate text-xs text-subtle">{profile?.arm} {profile?.style?.toLowerCase()}</div>
          </div>
        </Link>
        <button onClick={onLogout} className="rounded-lg p-2 text-subtle transition hover:bg-danger/10 hover:text-danger" title="Log out" aria-label="Log out">
          <LogOut size={16} />
        </button>
      </div>
    </aside>
  )
}

function MobileTopbar() {
  const { profile } = useApp()
  return (
    <header className="no-print sticky top-0 z-30 flex items-center justify-between border-b border-line/60 bg-bg/80 px-4 py-3 backdrop-blur-xl lg:hidden">
      <Link to="/dashboard"><Logo size="sm" /></Link>
      <Link to="/profile" aria-label="Profile"><Avatar profile={profile} size={32} /></Link>
    </header>
  )
}

const MOBILE_MAIN = ['/dashboard', '/live', '/history', '/reports']

function MobileNav({ onLogout }) {
  const [more, setMore] = useState(false)
  const loc = useLocation()
  useEffect(() => setMore(false), [loc.pathname])
  const main = NAV.filter((n) => MOBILE_MAIN.includes(n.to))
  const extra = NAV.filter((n) => !MOBILE_MAIN.includes(n.to))
  const extraActive = extra.some((n) => loc.pathname.startsWith(n.to))
  return (
    <>
      <nav className="no-print fixed inset-x-0 bottom-0 z-40 border-t border-line/70 bg-surface/90 pb-[env(safe-area-inset-bottom)] backdrop-blur-xl lg:hidden" aria-label="Main">
        <div className="mx-auto grid max-w-lg grid-cols-5">
          {main.map(({ to, label, short, icon: Icon }) =>
            to === '/live' ? (
              <NavLink key={to} to={to} className="flex flex-col items-center justify-center py-1.5">
                {({ isActive }) => (
                  <>
                    <span className={cx('-mt-6 grid h-14 w-14 place-items-center rounded-2xl border-4 border-bg bg-accent text-accent-fg shadow-[0_8px_24px_-6px_rgb(var(--accent)/.7)] transition', isActive && 'scale-105')}>
                      <Icon size={22} />
                    </span>
                    <span className={cx('mt-0.5 text-[10px] font-semibold', isActive ? 'text-accent' : 'text-muted')}>{short}</span>
                  </>
                )}
              </NavLink>
            ) : (
              <NavLink key={to} to={to} className={({ isActive }) => cx('flex flex-col items-center gap-1 py-2.5 text-[10px] font-semibold transition', isActive ? 'text-accent' : 'text-muted')}>
                <Icon size={20} />
                {short || label}
              </NavLink>
            ),
          )}
          <button onClick={() => setMore(true)} className={cx('flex flex-col items-center gap-1 py-2.5 text-[10px] font-semibold', extraActive ? 'text-accent' : 'text-muted')}>
            <Ellipsis size={20} /> More
          </button>
        </div>
      </nav>
      {more && (
        <div className="fixed inset-0 z-50 lg:hidden">
          <div className="absolute inset-0 bg-black/60 backdrop-blur-sm animate-fade-in" onClick={() => setMore(false)} />
          <div className="absolute inset-x-0 bottom-0 rounded-t-3xl border-t border-line bg-surface p-5 pb-[calc(env(safe-area-inset-bottom)+1.25rem)] animate-slide-up">
            <div className="mb-4 flex items-center justify-between">
              <h3 className="text-xl font-semibold uppercase">More</h3>
              <button onClick={() => setMore(false)} className="btn-ghost p-2" aria-label="Close"><X size={18} /></button>
            </div>
            <div className="grid grid-cols-3 gap-3">
              {extra.map(({ to, label, short, icon: Icon }) => (
                <NavLink key={to} to={to} className={({ isActive }) => cx('flex flex-col items-center gap-2 rounded-2xl border p-4 text-xs font-semibold', isActive ? 'border-accent/50 bg-accent/10 text-accent' : 'border-line bg-raised text-muted')}>
                  <Icon size={22} />
                  {short || label}
                </NavLink>
              ))}
            </div>
            <button onClick={onLogout} className="btn-danger mt-4 w-full"><LogOut size={16} /> Log out</button>
          </div>
        </div>
      )}
    </>
  )
}

export default function AppLayout() {
  const doLogout = useLogout()
  const [confirm, setConfirm] = useState(false)
  const loc = useLocation()
  useEffect(() => {
    window.scrollTo({ top: 0 })
  }, [loc.pathname])
  return (
    <div className="min-h-dvh">
      <Sidebar onLogout={() => setConfirm(true)} />
      <MobileTopbar />
      <main className="pb-28 lg:pb-10 lg:pl-64">
        <div className="mx-auto max-w-7xl px-4 pt-5 sm:px-6 lg:px-10 lg:pt-9">
          <Outlet />
        </div>
      </main>
      <MobileNav onLogout={() => setConfirm(true)} />
      <Modal
        open={confirm}
        onClose={() => setConfirm(false)}
        title="Log out?"
        size="sm"
        footer={
          <>
            <button className="btn-ghost" onClick={() => setConfirm(false)}>Cancel</button>
            <button className="btn-danger" onClick={() => { setConfirm(false); doLogout() }}><LogOut size={16} /> Log out</button>
          </>
        }
      >
        <p className="text-sm text-muted">Your sessions are saved in this browser and will be here when you log back in.</p>
      </Modal>
    </div>
  )
}
