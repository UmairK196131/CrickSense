import { useState } from 'react'
import { Link, useLocation, useNavigate } from 'react-router-dom'
import { ArrowRight, Mail, Sparkles } from 'lucide-react'
import { DEMO_EMAIL, DEMO_PASSWORD, useApp } from '../../context/AppContext'
import { Field, cx } from '../../components/ui'
import AuthLayout from './AuthLayout'
import PasswordInput from './PasswordInput'
import { isEmail } from './validators'

export default function Login() {
  const { login, toast } = useApp()
  const navigate = useNavigate()
  const loc = useLocation()
  const [form, setForm] = useState({ email: '', password: '' })
  const [errors, setErrors] = useState({})
  const [formError, setFormError] = useState('')
  const [loading, setLoading] = useState(false)

  const set = (k) => (e) => {
    setForm((f) => ({ ...f, [k]: e.target.value }))
    setErrors((er) => ({ ...er, [k]: undefined }))
    setFormError('')
  }

  const submit = (e, override) => {
    e?.preventDefault()
    const data = override || form
    const errs = {}
    if (!data.email.trim()) errs.email = 'Email is required.'
    else if (!isEmail(data.email)) errs.email = 'Enter a valid email address.'
    if (!data.password) errs.password = 'Password is required.'
    setErrors(errs)
    if (Object.keys(errs).length) return
    setLoading(true)
    setTimeout(() => {
      const res = login(data.email, data.password)
      setLoading(false)
      if (!res.ok) return setFormError(res.error)
      toast('Welcome back to CrickSense!')
      navigate(loc.state?.from || '/dashboard', { replace: true })
    }, 450)
  }

  const useDemo = () => {
    const d = { email: DEMO_EMAIL, password: DEMO_PASSWORD }
    setForm(d)
    submit(null, d)
  }

  return (
    <AuthLayout
      title="Log in"
      subtitle="Welcome back. Pick up where your last spell finished."
      footer={<>New to CrickSense? <Link to="/signup" className="font-semibold text-accent hover:underline">Create an account</Link></>}
    >
      <form onSubmit={submit} noValidate className="space-y-4">
        {formError && <div className="rounded-xl border border-danger/30 bg-danger/10 px-4 py-3 text-sm text-danger animate-fade-in">{formError}</div>}
        <Field label="Email" error={errors.email}>
          <div className="relative">
            <Mail size={16} className="pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2 text-subtle" />
            <input type="email" autoComplete="email" value={form.email} onChange={set('email')} className={cx('input pl-10', errors.email && 'input-error')} placeholder="you@university.edu" />
          </div>
        </Field>
        <Field label="Password" error={errors.password}>
          <PasswordInput value={form.password} onChange={set('password')} autoComplete="current-password" placeholder="Your password" error={errors.password} />
        </Field>
        <div className="flex items-center justify-between text-sm">
          <label className="flex items-center gap-2 text-muted">
            <input type="checkbox" defaultChecked className="h-4 w-4 accent-[rgb(var(--accent))]" /> Remember me
          </label>
          <Link to="/forgot-password" className="font-semibold text-accent hover:underline">Forgot password?</Link>
        </div>
        <button type="submit" className="btn-primary w-full py-3" disabled={loading}>
          {loading ? 'Signing in…' : <>Log in <ArrowRight size={16} /></>}
        </button>
      </form>
      <div className="my-6 flex items-center gap-3 text-xs text-subtle"><span className="h-px flex-1 bg-line" />or<span className="h-px flex-1 bg-line" /></div>
      <button onClick={useDemo} className="btn-secondary w-full py-3" disabled={loading}>
        <Sparkles size={16} className="text-accent" /> Explore with demo account
      </button>
      <p className="mt-3 text-center text-xs text-subtle">Demo: {DEMO_EMAIL} · {DEMO_PASSWORD}</p>
    </AuthLayout>
  )
}
