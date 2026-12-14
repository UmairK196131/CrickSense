import { useEffect } from 'react'
import { useNavigate } from 'react-router-dom'
import { useApp } from '../context/AppContext'
import { BallMark, Logo } from '../components/ui'

export default function Splash() {
  const { isAuthed } = useApp()
  const navigate = useNavigate()
  const go = () => navigate(isAuthed ? '/dashboard' : '/login', { replace: true })
  useEffect(() => {
    const t = setTimeout(go, 2600)
    return () => clearTimeout(t)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])
  return (
    <button onClick={go} className="turf-stripes relative flex min-h-dvh w-full flex-col items-center justify-center overflow-hidden bg-bg text-left" aria-label="Continue to CrickSense">
      <div className="absolute left-1/2 top-1/2 h-[520px] w-[520px] -translate-x-1/2 -translate-y-1/2 rounded-full bg-accent/10 blur-3xl" />
      {/* ball path */}
      <svg viewBox="0 0 600 200" className="absolute top-[22%] w-[min(90vw,720px)] opacity-70" aria-hidden>
        <path d="M10 180 Q 300 -60 430 150 Q 470 110 590 40" fill="none" stroke="rgb(var(--accent))" strokeWidth="2" strokeDasharray="6 8" strokeLinecap="round">
          <animate attributeName="stroke-dashoffset" from="200" to="0" dur="2s" repeatCount="indefinite" />
        </path>
        <circle r="7" fill="rgb(var(--accent))">
          <animateMotion dur="2.2s" repeatCount="indefinite" path="M10 180 Q 300 -60 430 150 Q 470 110 590 40" />
        </circle>
      </svg>
      <div className="relative flex flex-col items-center animate-fade-up">
        <div className="relative mb-6">
          <span className="absolute inset-0 rounded-full bg-accent/40 animate-pulse-ring" />
          <BallMark size={72} spin />
        </div>
        <Logo size="lg" className="[&>svg]:hidden" />
        <p className="mt-4 text-center font-display text-lg uppercase tracking-[0.25em] text-muted sm:text-xl">
          Analyze Every Delivery. <span className="text-accent">Improve Every Spell.</span>
        </p>
        <div className="mt-10 h-1 w-48 overflow-hidden rounded-full bg-line">
          <div className="h-full rounded-full bg-accent" style={{ animation: 'splashbar 2.5s ease forwards' }} />
        </div>
        <p className="mt-3 text-xs text-subtle">Tap anywhere to continue</p>
      </div>
      <style>{`@keyframes splashbar{from{width:0}to{width:100%}}`}</style>
    </button>
  )
}
