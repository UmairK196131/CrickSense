import { useEffect, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { Bell, Camera, Check, Database, Info, KeyRound, LogOut, Palette, RotateCcw, ShieldCheck, Trash2, User } from 'lucide-react'
import { useApp } from '../context/AppContext'
import { ACCENTS, THEMES } from '../data/themes'
import { Avatar, Card, Field, Modal, PageHeader, Toggle, cx } from '../components/ui'
import { EditProfileModal } from './Profile'
import PasswordInput from './auth/PasswordInput'
import { passwordIssues } from './auth/validators'

const SECTIONS = [
  ['account', 'Account', User],
  ['security', 'Password', KeyRound],
  ['notifications', 'Notifications', Bell],
  ['appearance', 'Appearance', Palette],
  ['camera', 'Camera', Camera],
  ['data', 'Data', Database],
]

export default function Settings() {
  const { profile, settings, updateSettings, toast, logout, sessions, restoreDemoData, clearSessions } = useApp()
  const navigate = useNavigate()
  const [editOpen, setEditOpen] = useState(false)
  const [confirm, setConfirm] = useState(null) // 'logout' | 'clear' | 'restore'

  const scrollTo = (id) => document.getElementById(`set-${id}`)?.scrollIntoView({ behavior: 'smooth', block: 'start' })

  const doConfirm = () => {
    if (confirm === 'logout') {
      logout()
      toast('You have been logged out.', 'info')
      navigate('/login')
    } else if (confirm === 'clear') {
      clearSessions()
      toast('All sessions cleared.', 'info')
    } else if (confirm === 'restore') {
      restoreDemoData()
      toast('Sample sessions restored.')
    }
    setConfirm(null)
  }

  return (
    <div>
      <PageHeader eyebrow="Preferences" title="Settings" />
      <div className="grid gap-6 lg:grid-cols-[220px_1fr]">
        <nav className="no-print -mx-4 flex gap-2 overflow-x-auto px-4 lg:sticky lg:top-8 lg:mx-0 lg:flex-col lg:self-start lg:overflow-visible lg:px-0">
          {SECTIONS.map(([id, label, Icon]) => (
            <button key={id} onClick={() => scrollTo(id)} className="flex shrink-0 items-center gap-2.5 rounded-xl border border-line bg-surface px-3 py-2 text-sm font-medium text-muted transition hover:border-accent/40 hover:text-fg lg:border-transparent lg:bg-transparent">
              <Icon size={16} /> {label}
            </button>
          ))}
        </nav>

        <div className="space-y-6">
          <section id="set-account" className="scroll-mt-24">
            <Card title="Account" icon={User}>
              <div className="flex flex-col gap-4 sm:flex-row sm:items-center">
                <Avatar profile={profile} size={56} />
                <div className="flex-1">
                  <div className="font-semibold">{profile.name}</div>
                  <div className="text-sm text-muted">{profile.email} · {profile.arm} {profile.style.toLowerCase()}</div>
                </div>
                <div className="flex gap-2">
                  <button className="btn-secondary" onClick={() => setEditOpen(true)}>Edit profile</button>
                  <button className="btn-danger" onClick={() => setConfirm('logout')}><LogOut size={16} /> Log out</button>
                </div>
              </div>
            </Card>
          </section>

          <section id="set-security" className="scroll-mt-24"><ChangePassword /></section>

          <section id="set-notifications" className="scroll-mt-24">
            <Card title="Notifications" subtitle="Saved in this browser — no notifications are sent by the prototype" icon={Bell} bodyClass="px-5 pb-3 pt-1 divide-y divide-line/60">
              {[
                ['sessionSummary', 'Session summary', 'Show a summary when a bowling session ends.'],
                ['personalBest', 'Personal best alerts', 'Celebrate a new top speed or best quality score.'],
                ['weeklyReport', 'Weekly progress report', 'A short recap of your week’s bowling.'],
                ['tips', 'Coaching tips', 'Occasional drills based on your recent deliveries.'],
              ].map(([k, l, d]) => (
                <Toggle key={k} checked={settings.notifications[k]} onChange={(v) => { updateSettings({ notifications: { ...settings.notifications, [k]: v } }); toast(`${l} ${v ? 'enabled' : 'disabled'}.`, 'info') }} label={l} description={d} />
              ))}
            </Card>
          </section>

          <section id="set-appearance" className="scroll-mt-24">
            <Card title="Appearance" icon={Palette}>
              <span className="label">Theme</span>
              <div className="grid gap-3 sm:grid-cols-3">
                {Object.entries(THEMES).map(([k, t]) => {
                  const rgb = (v) => `rgb(${v.replaceAll(' ', ',')})`
                  return (
                    <button key={k} onClick={() => updateSettings({ theme: k })} className={cx('relative overflow-hidden rounded-xl border-2 p-3 text-left transition', settings.theme === k ? 'border-accent' : 'border-line hover:border-accent/40')}>
                      <div className="mb-3 flex h-16 gap-1.5 rounded-lg p-2" style={{ background: rgb(t.bg) }}>
                        <div className="w-1/4 rounded" style={{ background: rgb(t.surface) }} />
                        <div className="flex flex-1 flex-col gap-1.5">
                          <div className="h-3 w-2/3 rounded" style={{ background: rgb(t.raised) }} />
                          <div className="flex-1 rounded" style={{ background: rgb(t.surface), borderLeft: '3px solid rgb(34,197,94)' }} />
                        </div>
                      </div>
                      <div className="text-sm font-semibold">{t.label}</div>
                      <div className="text-xs text-muted">{t.description}</div>
                      {settings.theme === k && <span className="absolute right-2 top-2 grid h-5 w-5 place-items-center rounded-full bg-accent text-accent-fg"><Check size={12} /></span>}
                    </button>
                  )
                })}
              </div>
              <span className="label mt-6">Accent colour</span>
              <div className="flex flex-wrap gap-3">
                {Object.entries(ACCENTS).map(([k, a]) => (
                  <button key={k} onClick={() => updateSettings({ accent: k })} className={cx('flex items-center gap-2 rounded-xl border-2 py-2 pl-2 pr-4 text-sm font-semibold transition', settings.accent === k ? 'border-accent' : 'border-line hover:border-accent/40')}>
                    <span className="h-6 w-6 rounded-lg" style={{ background: `rgb(${a.accent.replaceAll(' ', ',')})` }} />
                    {a.label}
                  </button>
                ))}
              </div>
              <div className="mt-4 border-t border-line/60">
                <Toggle checked={settings.reduceMotion} onChange={(v) => updateSettings({ reduceMotion: v })} label="Reduce motion" description="Turn off most animations and transitions." />
              </div>
            </Card>
          </section>

          <section id="set-camera" className="scroll-mt-24"><CameraInfo /></section>

          <section id="set-data" className="scroll-mt-24">
            <Card title="Data & storage" icon={Database}>
              <p className="text-sm text-muted">This prototype stores {sessions.length} sessions in your browser’s local storage. Nothing is uploaded to a server.</p>
              <div className="mt-4 flex flex-wrap gap-2">
                <button className="btn-secondary" onClick={() => setConfirm('restore')}><RotateCcw size={16} /> Restore sample sessions</button>
                <button className="btn-danger" onClick={() => setConfirm('clear')} disabled={!sessions.length}><Trash2 size={16} /> Clear all sessions</button>
              </div>
            </Card>
          </section>

          <div className="flex items-start gap-3 rounded-xl border border-line bg-surface/60 p-4 text-xs text-muted">
            <Info size={16} className="mt-0.5 shrink-0 text-subtle" />
            <p>CrickSense v1.0 · Frontend prototype for a Final Year Project. Detection, tracking and analysis values are simulated until the YOLO + ByteTrack backend is connected.</p>
          </div>
        </div>
      </div>

      <EditProfileModal open={editOpen} onClose={() => setEditOpen(false)} />
      <Modal
        open={!!confirm}
        onClose={() => setConfirm(null)}
        size="sm"
        title={{ logout: 'Log out?', clear: 'Clear all sessions?', restore: 'Restore sample sessions?' }[confirm] || ''}
        footer={<><button className="btn-ghost" onClick={() => setConfirm(null)}>Cancel</button><button className={confirm === 'restore' ? 'btn-primary' : 'btn-danger'} onClick={doConfirm}>Confirm</button></>}
      >
        <p className="text-sm text-muted">
          {confirm === 'logout' && 'Your data stays saved in this browser.'}
          {confirm === 'clear' && 'This permanently removes every recorded session from this browser.'}
          {confirm === 'restore' && 'This replaces your current sessions with the simulated sample sessions.'}
        </p>
      </Modal>
    </div>
  )
}

function ChangePassword() {
  const { changePassword, toast } = useApp()
  const [f, setF] = useState({ current: '', next: '', confirm: '' })
  const [errors, setErrors] = useState({})
  const set = (k) => (e) => { setF((x) => ({ ...x, [k]: e.target.value })); setErrors((er) => ({ ...er, [k]: undefined })) }
  const submit = (e) => {
    e.preventDefault()
    const errs = {}
    if (!f.current) errs.current = 'Enter your current password.'
    const pi = passwordIssues(f.next)
    if (pi.length) errs.next = `Needs ${pi.join(', ')}.`
    else if (f.next === f.current) errs.next = 'New password must be different.'
    if (f.confirm !== f.next) errs.confirm = 'Passwords do not match.'
    setErrors(errs)
    if (Object.keys(errs).length) return
    const res = changePassword(f.current, f.next)
    if (!res.ok) return setErrors({ current: res.error })
    setF({ current: '', next: '', confirm: '' })
    toast('Password changed.')
  }
  return (
    <Card title="Change password" icon={KeyRound} subtitle="Stored locally for the prototype login only">
      <form onSubmit={submit} noValidate className="grid gap-4 md:grid-cols-3">
        <Field label="Current password" error={errors.current}><PasswordInput value={f.current} onChange={set('current')} autoComplete="current-password" error={errors.current} /></Field>
        <Field label="New password" error={errors.next}><PasswordInput value={f.next} onChange={set('next')} autoComplete="new-password" error={errors.next} /></Field>
        <Field label="Confirm new password" error={errors.confirm}><PasswordInput value={f.confirm} onChange={set('confirm')} autoComplete="new-password" error={errors.confirm} /></Field>
        <div className="md:col-span-3"><button className="btn-primary"><ShieldCheck size={16} /> Update password</button></div>
      </form>
    </Card>
  )
}

function CameraInfo() {
  const { toast } = useApp()
  const [perm, setPerm] = useState('unknown')
  const supported = typeof navigator !== 'undefined' && !!navigator.mediaDevices?.getUserMedia
  useEffect(() => {
    let status
    navigator.permissions?.query({ name: 'camera' }).then((s) => {
      status = s
      setPerm(s.state)
      s.onchange = () => setPerm(s.state)
    }).catch(() => setPerm('unknown'))
    return () => { if (status) status.onchange = null }
  }, [])
  const test = async () => {
    try {
      const s = await navigator.mediaDevices.getUserMedia({ video: true })
      s.getTracks().forEach((t) => t.stop())
      setPerm('granted')
      toast('Camera access works.')
    } catch (e) {
      setPerm(e?.name === 'NotAllowedError' ? 'denied' : 'unavailable')
      toast(e?.name === 'NotAllowedError' ? 'Camera permission was denied.' : 'No camera is available.', 'error')
    }
  }
  const label = { granted: ['Allowed', 'text-accent bg-accent/10'], denied: ['Blocked', 'text-danger bg-danger/10'], prompt: ['Will ask', 'text-warn bg-warn/10'], unavailable: ['No camera', 'text-danger bg-danger/10'], unknown: ['Unknown', 'text-muted bg-raised'] }[perm] || ['Unknown', 'text-muted bg-raised']
  return (
    <Card title="Camera permissions" icon={Camera}>
      <div className="flex flex-wrap items-center gap-3">
        <span className="text-sm text-muted">Browser camera access:</span>
        <span className={cx('rounded-full px-2.5 py-1 text-xs font-semibold', label[1])}>{supported ? label[0] : 'Not supported'}</span>
        <button className="btn-secondary ml-auto px-3 py-1.5 text-xs" onClick={test} disabled={!supported}>Test camera</button>
      </div>
      <ul className="mt-4 space-y-2 text-sm text-muted">
        <li>• CrickSense uses the camera only for the live preview on the Live Analysis screen. Video is not recorded or uploaded in this prototype.</li>
        <li>• If access is blocked, open your browser’s site settings (the icon next to the address bar) and allow the camera, then reload.</li>
        <li>• Camera access needs a secure connection (https or localhost).</li>
        <li>• On phones, the rear camera is selected by default when available.</li>
      </ul>
    </Card>
  )
}
