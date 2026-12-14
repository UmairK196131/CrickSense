import { useState } from 'react'
import { Link } from 'react-router-dom'
import { ArrowLeft, Mail, MailCheck } from 'lucide-react'
import { Field, cx } from '../../components/ui'
import AuthLayout from './AuthLayout'
import { isEmail } from './validators'

export default function ForgotPassword() {
  const [email, setEmail] = useState('')
  const [error, setError] = useState('')
  const [sent, setSent] = useState(false)
  const [loading, setLoading] = useState(false)

  const submit = (e) => {
    e.preventDefault()
    if (!isEmail(email)) return setError('Enter the email address you signed up with.')
    setLoading(true)
    setTimeout(() => {
      setLoading(false)
      setSent(true)
    }, 600)
  }

  return (
    <AuthLayout
      title={sent ? 'Check your inbox' : 'Reset password'}
      subtitle={sent ? undefined : 'Enter your email and we’ll send you a link to reset your password.'}
      footer={<Link to="/login" className="inline-flex items-center gap-1.5 font-semibold text-accent hover:underline"><ArrowLeft size={14} /> Back to log in</Link>}
    >
      {sent ? (
        <div className="card p-6 text-center animate-fade-up">
          <span className="mx-auto grid h-14 w-14 place-items-center rounded-2xl bg-accent/10 text-accent"><MailCheck size={26} /></span>
          <p className="mt-4 text-sm">If an account exists for <span className="font-semibold">{email}</span>, a reset link would be sent to it.</p>
          <p className="mt-3 rounded-lg bg-warn/10 px-3 py-2 text-xs text-warn">Prototype: no email is actually sent because there is no backend yet.</p>
          <button onClick={() => setSent(false)} className="btn-ghost mt-4">Use a different email</button>
        </div>
      ) : (
        <form onSubmit={submit} noValidate className="space-y-4">
          <Field label="Email" error={error}>
            <div className="relative">
              <Mail size={16} className="pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2 text-subtle" />
              <input type="email" value={email} onChange={(e) => { setEmail(e.target.value); setError('') }} className={cx('input pl-10', error && 'input-error')} placeholder="you@university.edu" />
            </div>
          </Field>
          <button className="btn-primary w-full py-3" disabled={loading}>{loading ? 'Sending…' : 'Send reset link'}</button>
        </form>
      )}
    </AuthLayout>
  )
}
