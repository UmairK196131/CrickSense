import { useState } from 'react'
import { Eye, EyeOff, Lock } from 'lucide-react'
import { cx } from '../../components/ui'

export default function PasswordInput({ error, className = '', ...props }) {
  const [show, setShow] = useState(false)
  return (
    <div className="relative">
      <Lock size={16} className="pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2 text-subtle" />
      <input {...props} type={show ? 'text' : 'password'} className={cx('input pl-10 pr-11', error && 'input-error', className)} />
      <button type="button" onClick={() => setShow((s) => !s)} className="absolute right-2 top-1/2 -translate-y-1/2 rounded-lg p-1.5 text-subtle hover:text-fg" aria-label={show ? 'Hide password' : 'Show password'}>
        {show ? <EyeOff size={16} /> : <Eye size={16} />}
      </button>
    </div>
  )
}
