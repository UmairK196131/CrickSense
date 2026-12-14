import { useEffect, useMemo, useRef, useState } from 'react'
import { useLocation } from 'react-router-dom'
import { Calendar, Camera, Gauge, Layers, Mail, Pencil, Target, Trash2, Trophy, Upload, User, Users, Zap } from 'lucide-react'
import { useApp } from '../context/AppContext'
import { Avatar, Card, Field, Modal, PageHeader, Segmented, StatCard, cx } from '../components/ui'
import { fmtDate, overallStats } from '../utils/analysis'
import { isEmail } from './auth/validators'

function resizeImage(file, size = 256) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader()
    reader.onload = () => {
      const img = new Image()
      img.onload = () => {
        const c = document.createElement('canvas')
        c.width = c.height = size
        const s = Math.min(img.width, img.height)
        c.getContext('2d').drawImage(img, (img.width - s) / 2, (img.height - s) / 2, s, s, 0, 0, size, size)
        resolve(c.toDataURL('image/jpeg', 0.85))
      }
      img.onerror = reject
      img.src = reader.result
    }
    reader.onerror = reject
    reader.readAsDataURL(file)
  })
}

export function EditProfileModal({ open, onClose }) {
  const { profile, updateProfile, toast } = useApp()
  const [form, setForm] = useState(profile)
  const [errors, setErrors] = useState({})
  useEffect(() => { if (open) { setForm(profile); setErrors({}) } }, [open, profile])
  const set = (k) => (e) => { setForm((f) => ({ ...f, [k]: e?.target ? e.target.value : e })); setErrors((er) => ({ ...er, [k]: undefined })) }
  const save = (e) => {
    e?.preventDefault()
    const errs = {}
    if (!form.name || form.name.trim().length < 2) errs.name = 'Name must be at least 2 characters.'
    if (!isEmail(form.email || '')) errs.email = 'Enter a valid email.'
    const age = Number(form.age)
    if (!Number.isInteger(age) || age < 10 || age > 70) errs.age = 'Age must be between 10 and 70.'
    setErrors(errs)
    if (Object.keys(errs).length) return
    updateProfile({ ...form, name: form.name.trim(), age })
    toast('Profile updated.')
    onClose()
  }
  return (
    <Modal open={open} onClose={onClose} title="Edit profile" footer={<><button className="btn-ghost" onClick={onClose}>Cancel</button><button className="btn-primary" onClick={save}>Save changes</button></>}>
      <form onSubmit={save} noValidate className="space-y-4">
        <Field label="Full name" error={errors.name}><input className={cx('input', errors.name && 'input-error')} value={form.name} onChange={set('name')} /></Field>
        <div className="grid gap-4 sm:grid-cols-[1fr_120px]">
          <Field label="Email" error={errors.email} hint="Used for display only in this prototype."><input type="email" className={cx('input', errors.email && 'input-error')} value={form.email} onChange={set('email')} /></Field>
          <Field label="Age" error={errors.age}><input type="number" min="10" max="70" className={cx('input', errors.age && 'input-error')} value={form.age} onChange={set('age')} /></Field>
        </div>
        <Field label="Team / club"><input className="input" value={form.team || ''} onChange={set('team')} placeholder="e.g. University XI" /></Field>
        <div className="grid gap-4 sm:grid-cols-2">
          <div><span className="label">Bowling style</span><Segmented options={['Fast', 'Medium', 'Spin']} value={form.style} onChange={set('style')} size="sm" /></div>
          <div><span className="label">Bowling arm</span><Segmented options={[{ value: 'Right-arm', label: 'Right-arm' }, { value: 'Left-arm', label: 'Left-arm' }]} value={form.arm} onChange={set('arm')} size="sm" /></div>
        </div>
      </form>
    </Modal>
  )
}

export default function Profile() {
  const { profile, sessions, updateProfile, toast } = useApp()
  const loc = useLocation()
  const [edit, setEdit] = useState(!!loc.state?.edit)
  const fileRef = useRef(null)
  const stats = useMemo(() => overallStats(sessions), [sessions])

  const onFile = async (e) => {
    const file = e.target.files?.[0]
    e.target.value = ''
    if (!file) return
    if (!file.type.startsWith('image/')) return toast('Please choose an image file.', 'error')
    if (file.size > 8 * 1024 * 1024) return toast('Image is too large (max 8 MB).', 'error')
    try {
      updateProfile({ avatar: await resizeImage(file) })
      toast('Profile photo updated.')
    } catch {
      toast('Could not read that image.', 'error')
    }
  }

  return (
    <div>
      <PageHeader eyebrow="Account" title="Bowler profile" actions={<button className="btn-primary" onClick={() => setEdit(true)}><Pencil size={16} /> Edit profile</button>} />

      <section className="card turf-stripes relative overflow-hidden p-6 sm:p-8 animate-fade-up">
        <div className="pointer-events-none absolute -right-16 -top-16 h-64 w-64 rounded-full bg-accent/15 blur-3xl" />
        <div className="relative flex flex-col items-center gap-6 text-center sm:flex-row sm:text-left">
          <div className="group relative">
            <Avatar profile={profile} size={120} />
            <button onClick={() => fileRef.current?.click()} className="absolute bottom-1 right-1 grid h-9 w-9 place-items-center rounded-full border-2 border-surface bg-accent text-accent-fg shadow-lg transition hover:scale-105" aria-label="Change photo">
              <Camera size={16} />
            </button>
            <input ref={fileRef} type="file" accept="image/*" hidden onChange={onFile} />
          </div>
          <div className="min-w-0 flex-1">
            <h2 className="text-4xl font-bold uppercase leading-none sm:text-5xl">{profile.name}</h2>
            <p className="mt-2 flex items-center justify-center gap-1.5 text-sm text-muted sm:justify-start"><Mail size={14} /> {profile.email}</p>
            <div className="mt-4 flex flex-wrap justify-center gap-2 sm:justify-start">
              <span className="chip border-accent/40 bg-accent/10 text-accent"><Zap size={12} /> {profile.style} bowler</span>
              <span className="chip">{profile.arm}</span>
              <span className="chip">{profile.age} years</span>
              {profile.team && <span className="chip"><Users size={12} /> {profile.team}</span>}
            </div>
            <div className="mt-4 flex flex-wrap justify-center gap-2 sm:justify-start">
              <button onClick={() => fileRef.current?.click()} className="btn-secondary px-3 py-1.5 text-xs"><Upload size={14} /> Upload photo</button>
              {profile.avatar && <button onClick={() => { updateProfile({ avatar: null }); toast('Photo removed.', 'info') }} className="btn-ghost px-3 py-1.5 text-xs"><Trash2 size={14} /> Remove</button>}
            </div>
          </div>
        </div>
      </section>

      <div className="mt-6 grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-4">
        <StatCard label="Total sessions" value={stats.sessions} icon={Calendar} tone="info" />
        <StatCard label="Total deliveries" value={stats.deliveries} icon={Target} />
        <StatCard label="Personal best speed" value={stats.maxSpeed || '—'} unit={stats.maxSpeed ? 'km/h' : ''} icon={Trophy} tone="warn" />
        <StatCard label="Overall consistency" value={stats.consistency || '—'} unit={stats.consistency ? '/100' : ''} icon={Layers} />
      </div>

      <div className="mt-6 grid gap-6 lg:grid-cols-2">
        <Card title="Bowler details" icon={User} action={<button className="btn-ghost px-2 py-1 text-xs" onClick={() => setEdit(true)}><Pencil size={14} /> Edit</button>}>
          <dl className="divide-y divide-line/60 text-sm">
            {[
              ['Name', profile.name], ['Email', profile.email], ['Age', profile.age], ['Bowling style', profile.style], ['Bowling arm', profile.arm], ['Team / club', profile.team || '—'], ['Member since', fmtDate(profile.joined)],
            ].map(([k, v]) => (
              <div key={k} className="flex justify-between gap-4 py-3"><dt className="text-muted">{k}</dt><dd className="truncate text-right font-semibold">{v}</dd></div>
            ))}
          </dl>
        </Card>
        <Card title="Bowling snapshot" icon={Gauge} subtitle="Across all recorded sessions (simulated)">
          <div className="grid grid-cols-2 gap-3">
            {[
              ['Average speed', `${stats.avgSpeed || 0} km/h`],
              ['Average quality', stats.avgQuality || 0],
              ['Average wicket threat', stats.avgThreat || 0],
              ['On-target deliveries', `${stats.onTarget || 0}%`],
              ['Average swing', `${stats.avgSwing || 0}°`],
              ['Overs bowled', `${Math.floor(stats.deliveries / 6)}.${stats.deliveries % 6}`],
            ].map(([l, v]) => (
              <div key={l} className="rounded-xl border border-line bg-bg/40 p-4">
                <div className="text-xs text-muted">{l}</div>
                <div className="num mt-1 text-2xl">{v}</div>
              </div>
            ))}
          </div>
        </Card>
      </div>
      <EditProfileModal open={edit} onClose={() => setEdit(false)} />
    </div>
  )
}
