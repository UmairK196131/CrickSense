import { useState } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { ArrowRight, Mail, User } from 'lucide-react'
import { useApp } from '../../context/AppContext'
import { Field, Segmented, cx } from '../../components/ui'
import AuthLayout from './AuthLayout'
import PasswordInput from './PasswordInput'
import { isEmail, passwordIssues, passwordStrength } from './validators'

const STRENGTH = ['Too weak', 'Weak', 'Fair', 'Good', 'Strong']

export default function Signup() {
  const { signup, toast } = useApp()
  const navigate = useNavigate()
  const [form, setForm] = useState({ name: '', email: '', password: '', confirm: '', style: 'Fast', arm: 'Right-arm', loadSample: true, terms: false })
  const [errors, setErrors] = useState({})
  const [loading, setLoading] = useState(false)
  const set = (k) => (e) => {
    const v = e?.target ? (e.target.type === 'checkbox' ? e.target.checked : e.target.value) : e
    setForm((f) => ({ ...f, [k]: v }))
    setErrors((er) => ({ ...er, [k]: undefined, form: undefined }))
  }

  const submit = (e) => {
    e.preventDefault()
    const errs = {}
    if (form.name.trim().length < 2) errs.name = 'Please enter your full name.'
    if (!isEmail(form.email)) errs.email = 'Enter a valid email address.'
    const pi = passwordIssues(form.password)
    if (pi.length) errs.password = `Password needs ${pi.join(', ')}.`
    if (form.confirm !== form.password || !form.confirm) errs.confirm = 'Passwords do not match.'
    if (!form.terms) errs.terms = 'Please accept to continue.'
    setErrors(errs)
    if (Object.keys(errs).length) return
    setLoading(true)
    setTimeout(() => {
      const res = signup(form)
      setLoading(false)
      if (!res.ok) return setErrors({ email: res.error })
      toast(`Account created. Welcome, ${form.name.split(' ')[0]}!`)
      navigate('/dashboard', { replace: true })
    }, 500)
  }

  const strength = passwordStrength(form.password)
  return (
    <AuthLayout
      title="Create account"
      subtitle="Set up your bowler profile in under a minute."
      footer={<>Already have an account? <Link to="/login" className="font-semibold text-accent hover:underline">Log in</Link></>}
    >
      <form onSubmit={submit} noValidate className="space-y-4">
        <Field label="Full name" error={errors.name}>
          <div className="relative">
            <User size={16} className="pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2 text-subtle" />
            <input value={form.name} onChange={set('name')} autoComplete="name" className={cx('input pl-10', errors.name && 'input-error')} placeholder="e.g. Ahmed Khan" />
          </div>
        </Field>
        <Field label="Email" error={errors.email}>
          <div className="relative">
            <Mail size={16} className="pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2 text-subtle" />
            <input type="email" value={form.email} onChange={set('email')} autoComplete="email" className={cx('input pl-10', errors.email && 'input-error')} placeholder="you@university.edu" />
          </div>
        </Field>
        <div className="grid gap-4 sm:grid-cols-2">
          <Field label="Password" error={errors.password}>
            <PasswordInput value={form.password} onChange={set('password')} autoComplete="new-password" placeholder="8+ characters" error={errors.password} />
          </Field>
          <Field label="Confirm password" error={errors.confirm}>
            <PasswordInput value={form.confirm} onChange={set('confirm')} autoComplete="new-password" placeholder="Repeat password" error={errors.confirm} />
          </Field>
        </div>
        {form.password && (
          <div className="flex items-center gap-3">
            <div className="grid flex-1 grid-cols-4 gap-1">
              {[0, 1, 2, 3].map((i) => (
                <span key={i} className={cx('h-1.5 rounded-full transition', i < strength ? (strength >= 3 ? 'bg-accent' : strength === 2 ? 'bg-warn' : 'bg-danger') : 'bg-line')} />
              ))}
            </div>
            <span className="w-16 text-right text-xs text-muted">{STRENGTH[strength]}</span>
          </div>
        )}
        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <span className="label">Bowling style</span>
            <Segmented options={['Fast', 'Medium', 'Spin']} value={form.style} onChange={set('style')} size="sm" />
          </div>
          <div>
            <span className="label">Bowling arm</span>
            <Segmented options={[{ value: 'Right-arm', label: 'Right' }, { value: 'Left-arm', label: 'Left' }]} value={form.arm} onChange={set('arm')} size="sm" />
          </div>
        </div>
        <label className="flex items-start gap-3 rounded-xl border border-line bg-raised/50 p-3 text-sm">
          <input type="checkbox" checked={form.loadSample} onChange={set('loadSample')} className="mt-0.5 h-4 w-4 accent-[rgb(var(--accent))]" />
          <span>
            <span className="font-semibold">Load sample sessions</span>
            <span className="block text-xs text-muted">Adds simulated demo sessions so charts and reports have data. You can clear them later in Settings.</span>
          </span>
        </label>
        <div>
          <label className="flex items-start gap-3 text-sm text-muted">
            <input type="checkbox" checked={form.terms} onChange={set('terms')} className="mt-0.5 h-4 w-4 accent-[rgb(var(--accent))]" />
            I understand this is a prototype and my data is stored only in this browser.
          </label>
          {errors.terms && <span className="mt-1 block text-xs font-medium text-danger">{errors.terms}</span>}
        </div>
        <button type="submit" className="btn-primary w-full py-3" disabled={loading}>
          {loading ? 'Creating account…' : <>Create account <ArrowRight size={16} /></>}
        </button>
      </form>
    </AuthLayout>
  )
}
