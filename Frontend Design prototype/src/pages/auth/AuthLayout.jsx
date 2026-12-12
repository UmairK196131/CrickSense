import { Gauge, Target, TrendingUp } from 'lucide-react'
import { Link } from 'react-router-dom'
import { Logo } from '../../components/ui'

export default function AuthLayout({ title, subtitle, children, footer }) {
  return (
    <div className="grid min-h-dvh lg:grid-cols-[1.1fr_1fr]">
      {/* visual panel */}
      <div className="turf-stripes relative hidden overflow-hidden border-r border-line/60 bg-surface lg:flex lg:flex-col lg:justify-between lg:p-12">
        <div className="absolute -left-40 top-1/3 h-[500px] w-[500px] rounded-full bg-accent/10 blur-3xl" />
        <Link to="/" className="relative"><Logo /></Link>
        <div className="relative">
          <PitchArt />
          <h2 className="mt-10 max-w-md text-5xl font-bold uppercase leading-[0.95]">
            Analyze every delivery.<br /><span className="text-accent">Improve every spell.</span>
          </h2>
          <p className="mt-4 max-w-md text-muted">Record your bowling with a smartphone and review speed, line, length and swing for every ball — built for university and club bowlers.</p>
          <div className="mt-8 grid max-w-md grid-cols-3 gap-3">
            {[
              [Gauge, 'Speed', 'km/h per ball'],
              [Target, 'Line & length', 'Pitch maps'],
              [TrendingUp, 'Progress', 'Session trends'],
            ].map(([Icon, t, s]) => (
              <div key={t} className="rounded-xl border border-line bg-bg/50 p-3">
                <Icon size={18} className="text-accent" />
                <div className="mt-2 text-sm font-semibold">{t}</div>
                <div className="text-xs text-subtle">{s}</div>
              </div>
            ))}
          </div>
        </div>
        <p className="relative text-xs text-subtle">Final Year Project · Frontend prototype</p>
      </div>

      {/* form panel */}
      <div className="flex flex-col px-5 py-8 sm:px-10">
        <div className="lg:hidden"><Logo /></div>
        <div className="mx-auto flex w-full max-w-md flex-1 flex-col justify-center py-10 animate-fade-up">
          <h1 className="text-4xl font-bold uppercase">{title}</h1>
          {subtitle && <p className="mt-2 text-sm text-muted">{subtitle}</p>}
          <div className="mt-8">{children}</div>
          {footer && <div className="mt-8 text-center text-sm text-muted">{footer}</div>}
        </div>
      </div>
    </div>
  )
}

function PitchArt() {
  return (
    <svg viewBox="0 0 420 180" className="w-full max-w-md" aria-hidden>
      <defs>
        <linearGradient id="pa-g" x1="0" x2="1">
          <stop offset="0" stopColor="rgb(var(--accent))" stopOpacity="0" />
          <stop offset="1" stopColor="rgb(var(--accent))" stopOpacity="1" />
        </linearGradient>
      </defs>
      <path d="M20 170 L400 170" stroke="rgb(var(--line))" strokeWidth="2" />
      <path d="M40 60 Q 200 20 280 168 Q 330 120 390 100" fill="none" stroke="url(#pa-g)" strokeWidth="3" strokeLinecap="round" />
      <circle cx="280" cy="168" r="6" fill="rgb(var(--accent))" />
      <circle cx="280" cy="168" r="14" fill="none" stroke="rgb(var(--accent))" strokeOpacity=".4" />
      {[388, 396, 404].map((x) => <rect key={x} x={x} y="112" width="4" height="58" rx="2" fill="rgb(var(--fg))" opacity=".8" />)}
      <text x="244" y="150" fill="rgb(var(--muted))" fontSize="11" fontFamily="JetBrains Mono">6.8m · Good length</text>
      <text x="40" y="44" fill="rgb(var(--muted))" fontSize="11" fontFamily="JetBrains Mono">134.2 km/h</text>
    </svg>
  )
}
