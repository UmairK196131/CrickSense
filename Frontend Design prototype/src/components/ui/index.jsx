import { useEffect, useState } from 'react'
import { FlaskConical, X } from 'lucide-react'

export const cx = (...c) => c.filter(Boolean).join(' ')

// ---------- Wordmark ----------
export function Logo({ size = 'md', className = '' }) {
  const s = { sm: 'text-xl', md: 'text-2xl', lg: 'text-5xl sm:text-6xl' }[size]
  const ball = { sm: 18, md: 22, lg: 48 }[size]
  return (
    <div className={cx('flex items-center gap-2 select-none', className)}>
      <BallMark size={ball} />
      <span className={cx('font-display font-bold uppercase leading-none tracking-[0.04em]', s)}>
        Crick<span className="text-accent">Sense</span>
      </span>
    </div>
  )
}

export function BallMark({ size = 22, spin = false }) {
  return (
    <svg width={size} height={size} viewBox="0 0 32 32" className={spin ? 'animate-seam' : ''} aria-hidden>
      <circle cx="16" cy="16" r="14" fill="rgb(var(--accent))" />
      <path d="M8.5 6.5c5 4.5 5 14.5 0 19M23.5 6.5c-5 4.5-5 14.5 0 19" stroke="rgb(var(--bg))" strokeWidth="1.8" fill="none" />
      <path d="M10.6 9.6l-1.8.6M11.6 13l-2 .2M11.6 17l-2-.2M10.6 20.6l-1.8-.6M21.4 9.6l1.8.6M20.4 13l2 .2M20.4 17l2-.2M21.4 20.6l1.8-.6" stroke="rgb(var(--bg))" strokeWidth="1.1" />
    </svg>
  )
}

// ---------- Layout bits ----------
export function PageHeader({ eyebrow, title, subtitle, actions }) {
  return (
    <div className="mb-6 flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between animate-fade-up">
      <div className="min-w-0">
        {eyebrow && <div className="eyebrow mb-1.5">{eyebrow}</div>}
        <h1 className="text-3xl font-bold uppercase leading-none sm:text-4xl">{title}</h1>
        {subtitle && <p className="mt-2 max-w-2xl text-sm text-muted">{subtitle}</p>}
      </div>
      {actions && <div className="flex flex-wrap items-center gap-2">{actions}</div>}
    </div>
  )
}

export function Card({ title, subtitle, action, children, className = '', bodyClass = '', icon: Icon }) {
  return (
    <section className={cx('card animate-fade-up', className)}>
      {(title || action) && (
        <header className="flex flex-wrap items-start justify-between gap-3 px-5 pt-5">
          <div className="flex min-w-0 items-center gap-2.5">
            {Icon && (
              <span className="grid h-8 w-8 shrink-0 place-items-center rounded-lg bg-accent/10 text-accent">
                <Icon size={16} />
              </span>
            )}
            <div className="min-w-0">
              <h3 className="text-lg font-semibold uppercase leading-tight">{title}</h3>
              {subtitle && <p className="text-xs text-muted">{subtitle}</p>}
            </div>
          </div>
          {action}
        </header>
      )}
      <div className={cx('p-5', bodyClass)}>{children}</div>
    </section>
  )
}

export function StatCard({ label, value, unit, icon: Icon, hint, trend, tone = 'accent', delay = 0 }) {
  const toneCls = { accent: 'text-accent bg-accent/10', warn: 'text-warn bg-warn/10', info: 'text-info bg-info/10', danger: 'text-danger bg-danger/10' }[tone]
  return (
    <div className="card card-hover group relative overflow-hidden p-4 sm:p-5 animate-fade-up" style={{ animationDelay: `${delay}ms` }}>
      <div className="pointer-events-none absolute -right-8 -top-8 h-24 w-24 rounded-full bg-accent/5 blur-2xl transition group-hover:bg-accent/15" />
      <div className="flex items-start justify-between gap-2">
        <span className="text-xs font-medium text-muted">{label}</span>
        {Icon && (
          <span className={cx('grid h-8 w-8 place-items-center rounded-lg', toneCls)}>
            <Icon size={16} />
          </span>
        )}
      </div>
      <div className="mt-2 flex items-baseline gap-1.5">
        <span className="num text-3xl leading-none sm:text-4xl">{value}</span>
        {unit && <span className="text-sm text-muted">{unit}</span>}
      </div>
      {(hint || trend != null) && (
        <div className="mt-2 flex items-center gap-2 text-xs text-subtle">
          {trend != null && (
            <span className={cx('rounded-md px-1.5 py-0.5 font-semibold', trend >= 0 ? 'bg-accent/10 text-accent' : 'bg-danger/10 text-danger')}>
              {trend >= 0 ? '▲' : '▼'} {Math.abs(trend)}
            </span>
          )}
          {hint}
        </div>
      )}
    </div>
  )
}

// Circular score gauge
export function ScoreRing({ value, label, size = 112, stroke = 9, sub, color }) {
  const r = (size - stroke) / 2
  const c = 2 * Math.PI * r
  const [shown, setShown] = useState(0)
  useEffect(() => {
    const id = requestAnimationFrame(() => setShown(value))
    return () => cancelAnimationFrame(id)
  }, [value])
  const tone = color || (value >= 75 ? 'rgb(var(--accent))' : value >= 55 ? 'rgb(var(--warn))' : 'rgb(var(--danger))')
  return (
    <div className="flex flex-col items-center text-center">
      <div className="relative" style={{ width: size, height: size }}>
        <svg width={size} height={size} className="-rotate-90">
          <circle cx={size / 2} cy={size / 2} r={r} stroke="rgb(var(--line))" strokeWidth={stroke} fill="none" />
          <circle
            cx={size / 2}
            cy={size / 2}
            r={r}
            stroke={tone}
            strokeWidth={stroke}
            strokeLinecap="round"
            fill="none"
            strokeDasharray={c}
            strokeDashoffset={c * (1 - shown / 100)}
            style={{ transition: 'stroke-dashoffset 1s cubic-bezier(.2,.7,.2,1)' }}
          />
        </svg>
        <div className="absolute inset-0 grid place-items-center">
          <div>
            <div className="num leading-none" style={{ fontSize: size * 0.3 }}>{value}</div>
            {sub && <div className="text-[10px] uppercase tracking-wider text-subtle">{sub}</div>}
          </div>
        </div>
      </div>
      {label && <div className="mt-2 text-sm font-semibold">{label}</div>}
    </div>
  )
}

export function Bar({ value, max = 100, tone = 'accent', className = '' }) {
  const bg = { accent: 'bg-accent', warn: 'bg-warn', danger: 'bg-danger', info: 'bg-info' }[tone]
  return (
    <div className={cx('h-1.5 w-full overflow-hidden rounded-full bg-line/70', className)}>
      <div className={cx('h-full rounded-full transition-all duration-700', bg)} style={{ width: `${Math.min(100, (value / max) * 100)}%` }} />
    </div>
  )
}

export function SimBadge({ className = '', text = 'Simulated data' }) {
  return (
    <span
      title="Values are generated by the frontend prototype for demonstration. No AI model is connected."
      className={cx('inline-flex items-center gap-1 rounded-full border border-warn/30 bg-warn/10 px-2 py-0.5 text-[11px] font-semibold text-warn', className)}
    >
      <FlaskConical size={12} /> {text}
    </span>
  )
}

export function SimNotice({ children }) {
  return (
    <div className="mb-5 flex items-start gap-3 rounded-xl border border-warn/25 bg-warn/[0.07] px-4 py-3 text-sm animate-fade-in">
      <FlaskConical size={18} className="mt-0.5 shrink-0 text-warn" />
      <p className="text-muted">
        <span className="font-semibold text-warn">Prototype mode · </span>
        {children || 'All analysis values on this screen are simulated sample data. The YOLO detection and ByteTrack tracking models are not connected to this frontend yet.'}
      </p>
    </div>
  )
}

export function EmptyState({ icon: Icon, title, text, action }) {
  return (
    <div className="flex flex-col items-center justify-center px-6 py-14 text-center animate-fade-in">
      {Icon && (
        <div className="relative mb-4">
          <div className="absolute inset-0 rounded-full bg-accent/20 blur-xl" />
          <span className="relative grid h-14 w-14 place-items-center rounded-2xl border border-line bg-raised text-accent">
            <Icon size={24} />
          </span>
        </div>
      )}
      <h3 className="text-xl font-semibold uppercase">{title}</h3>
      {text && <p className="mt-1 max-w-sm text-sm text-muted">{text}</p>}
      {action && <div className="mt-5">{action}</div>}
    </div>
  )
}

export function Modal({ open, onClose, title, children, footer, size = 'md' }) {
  useEffect(() => {
    if (!open) return
    const onKey = (e) => e.key === 'Escape' && onClose?.()
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [open, onClose])
  if (!open) return null
  const w = { sm: 'max-w-sm', md: 'max-w-lg', lg: 'max-w-2xl' }[size]
  return (
    <div className="fixed inset-0 z-[60] flex items-end justify-center sm:items-center sm:p-4" role="dialog" aria-modal="true">
      <div className="absolute inset-0 bg-black/60 backdrop-blur-sm animate-fade-in" onClick={onClose} />
      <div className={cx('card relative max-h-[92dvh] w-full overflow-y-auto rounded-b-none sm:rounded-2xl animate-slide-up sm:animate-fade-up', w)}>
        <div className="sticky top-0 z-10 flex items-center justify-between border-b border-line bg-surface px-5 py-4">
          <h3 className="text-xl font-semibold uppercase">{title}</h3>
          <button className="btn-ghost -mr-2 p-2" onClick={onClose} aria-label="Close">
            <X size={18} />
          </button>
        </div>
        <div className="p-5">{children}</div>
        {footer && <div className="flex justify-end gap-2 border-t border-line px-5 py-4">{footer}</div>}
      </div>
    </div>
  )
}

export function Field({ label, error, hint, children, className = '' }) {
  return (
    <label className={cx('block', className)}>
      {label && <span className="label">{label}</span>}
      {children}
      {error ? <span className="mt-1.5 block text-xs font-medium text-danger">{error}</span> : hint ? <span className="mt-1.5 block text-xs text-subtle">{hint}</span> : null}
    </label>
  )
}

export function Toggle({ checked, onChange, label, description }) {
  return (
    <button type="button" role="switch" aria-checked={checked} onClick={() => onChange(!checked)} className="flex w-full items-center justify-between gap-4 py-3 text-left">
      <span>
        <span className="block text-sm font-semibold">{label}</span>
        {description && <span className="block text-xs text-muted">{description}</span>}
      </span>
      <span className={cx('relative h-6 w-11 shrink-0 rounded-full transition', checked ? 'bg-accent' : 'bg-line')}>
        <span className={cx('absolute top-0.5 h-5 w-5 rounded-full bg-white shadow transition-all', checked ? 'left-[22px]' : 'left-0.5')} />
      </span>
    </button>
  )
}

export function Segmented({ options, value, onChange, size = 'md' }) {
  return (
    <div className="inline-flex rounded-xl border border-line bg-bg/60 p-1">
      {options.map((o) => {
        const v = typeof o === 'string' ? o : o.value
        const l = typeof o === 'string' ? o : o.label
        return (
          <button
            key={v}
            type="button"
            onClick={() => onChange(v)}
            className={cx(
              'rounded-lg font-semibold transition',
              size === 'sm' ? 'px-2.5 py-1 text-xs' : 'px-3.5 py-1.5 text-sm',
              value === v ? 'bg-accent text-accent-fg shadow' : 'text-muted hover:text-fg',
            )}
          >
            {l}
          </button>
        )
      })}
    </div>
  )
}

export function Avatar({ profile, size = 40, className = '' }) {
  const initials = (profile?.name || '?')
    .split(' ')
    .map((p) => p[0])
    .slice(0, 2)
    .join('')
    .toUpperCase()
  return profile?.avatar ? (
    <img src={profile.avatar} alt={profile.name} className={cx('shrink-0 rounded-full object-cover ring-2 ring-accent/40', className)} style={{ width: size, height: size }} />
  ) : (
    <span
      className={cx('grid shrink-0 place-items-center rounded-full bg-gradient-to-br from-accent to-accent/50 font-display font-bold text-accent-fg ring-2 ring-accent/30', className)}
      style={{ width: size, height: size, fontSize: size * 0.4 }}
    >
      {initials}
    </span>
  )
}

export function ChartTooltip({ active, payload, label, unit = '', labelFormatter }) {
  if (!active || !payload?.length) return null
  return (
    <div className="rounded-xl border border-line bg-surface/95 px-3 py-2 text-xs shadow-xl backdrop-blur">
      <div className="mb-1 font-semibold text-fg">{labelFormatter ? labelFormatter(label, payload) : label}</div>
      {payload.map((p) => (
        <div key={p.dataKey} className="flex items-center gap-2 text-muted">
          <span className="h-2 w-2 rounded-full" style={{ background: p.color || p.stroke || p.fill }} />
          {p.name}: <span className="font-semibold text-fg">{typeof p.value === 'number' ? Math.round(p.value * 10) / 10 : p.value}{p.unit ?? unit}</span>
        </div>
      ))}
    </div>
  )
}
