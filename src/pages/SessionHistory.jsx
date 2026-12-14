import { useMemo, useState } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { ChevronDown, ChevronRight, Download, History, ListFilter, MapPin, Play, RotateCcw, Search, Trophy, X } from 'lucide-react'
import { useApp } from '../context/AppContext'
import { EmptyState, PageHeader, SimBadge, cx } from '../components/ui'
import { fmtDate, fmtDuration, fmtTime, scoreTone, sessionStats } from '../utils/analysis'
import { exportAllSessionsCSV } from '../utils/export'

const RANGES = [
  { value: 'all', label: 'All time' },
  { value: '7', label: 'Last 7 days' },
  { value: '30', label: 'Last 30 days' },
  { value: '90', label: 'Last 90 days' },
]
const SORTS = {
  newest: { label: 'Newest first', fn: (a, b) => new Date(b.date) - new Date(a.date) },
  oldest: { label: 'Oldest first', fn: (a, b) => new Date(a.date) - new Date(b.date) },
  speed: { label: 'Fastest average', fn: (a, b) => b.st.avgSpeed - a.st.avgSpeed },
  consistency: { label: 'Most consistent', fn: (a, b) => b.st.consistency - a.st.consistency },
  balls: { label: 'Most deliveries', fn: (a, b) => b.st.count - a.st.count },
}

function Select({ value, onChange, children, label }) {
  return (
    <div className="relative">
      <select value={value} onChange={(e) => onChange(e.target.value)} className="input appearance-none py-2 pr-9 text-sm" aria-label={label}>
        {children}
      </select>
      <ChevronDown size={16} className="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 text-subtle" />
    </div>
  )
}

export default function SessionHistory() {
  const { sessions, toast } = useApp()
  const navigate = useNavigate()
  const [q, setQ] = useState('')
  const [type, setType] = useState('all')
  const [range, setRange] = useState('all')
  const [sort, setSort] = useState('newest')
  const [minSpeed, setMinSpeed] = useState(0)
  const [showFilters, setShowFilters] = useState(false)

  const types = useMemo(() => [...new Set(sessions.map((s) => s.type))], [sessions])
  const enriched = useMemo(() => sessions.map((s) => ({ ...s, st: sessionStats(s) })), [sessions])
  const filtered = useMemo(() => {
    const now = Date.now()
    const term = q.trim().toLowerCase()
    return enriched
      .filter((s) => (type === 'all' ? true : s.type === type))
      .filter((s) => (range === 'all' ? true : now - new Date(s.date) <= Number(range) * 864e5))
      .filter((s) => s.st.avgSpeed >= minSpeed)
      .filter((s) => !term || [s.venue, s.type, s.focus, fmtDate(s.date)].join(' ').toLowerCase().includes(term))
      .sort(SORTS[sort].fn)
  }, [enriched, q, type, range, sort, minSpeed])

  const activeFilters = (type !== 'all') + (range !== 'all') + (minSpeed > 0) + (q ? 1 : 0)
  const reset = () => { setQ(''); setType('all'); setRange('all'); setMinSpeed(0); setSort('newest') }
  const speeds = enriched.map((s) => s.st.avgSpeed)
  const minAvailable = speeds.length ? Math.floor(Math.min(...speeds)) : 0
  const maxAvailable = speeds.length ? Math.ceil(Math.max(...speeds)) : 0

  if (!sessions.length) {
    return (
      <div>
        <PageHeader eyebrow="Archive" title="Session history" />
        <div className="card">
          <EmptyState icon={History} title="No sessions recorded" text="Every bowling session you finish in Live Analysis is stored here." action={<Link to="/live" className="btn-primary"><Play size={16} /> Start a session</Link>} />
        </div>
      </div>
    )
  }

  return (
    <div>
      <PageHeader
        eyebrow="Archive"
        title="Session history"
        subtitle={`${sessions.length} sessions · ${enriched.reduce((a, s) => a + s.st.count, 0)} deliveries`}
        actions={
          <>
            <SimBadge />
            <button className="btn-secondary" onClick={() => { exportAllSessionsCSV(filtered); toast('Sessions summary downloaded (CSV).') }}>
              <Download size={16} /> Export CSV
            </button>
          </>
        }
      />

      {/* search & filters */}
      <div className="card mb-5 p-3 sm:p-4">
        <div className="flex flex-col gap-3 lg:flex-row lg:items-center">
          <div className="relative flex-1">
            <Search size={16} className="pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2 text-subtle" />
            <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Search venue, focus, type or date…" className="input pl-10" />
            {q && <button onClick={() => setQ('')} className="absolute right-2 top-1/2 -translate-y-1/2 rounded-lg p-1.5 text-subtle hover:text-fg" aria-label="Clear search"><X size={14} /></button>}
          </div>
          <div className="flex gap-2">
            <button onClick={() => setShowFilters((s) => !s)} className={cx('btn-secondary lg:hidden', activeFilters && 'border-accent/50')}>
              <ListFilter size={16} /> Filters {activeFilters > 0 && <span className="rounded-full bg-accent px-1.5 text-[10px] text-accent-fg">{activeFilters}</span>}
            </button>
            <div className="flex-1 lg:hidden">
              <Select value={sort} onChange={setSort} label="Sort">{Object.entries(SORTS).map(([v, s]) => <option key={v} value={v}>{s.label}</option>)}</Select>
            </div>
          </div>
          <div className={cx('grid gap-2 sm:grid-cols-2 lg:flex lg:items-center', !showFilters && 'hidden lg:flex')}>
            <Select value={type} onChange={setType} label="Session type">
              <option value="all">All types</option>
              {types.map((t) => <option key={t}>{t}</option>)}
            </Select>
            <Select value={range} onChange={setRange} label="Date range">{RANGES.map((r) => <option key={r.value} value={r.value}>{r.label}</option>)}</Select>
            <div className="hidden lg:block">
              <Select value={sort} onChange={setSort} label="Sort">{Object.entries(SORTS).map(([v, s]) => <option key={v} value={v}>{s.label}</option>)}</Select>
            </div>
            <label className="flex items-center gap-2 rounded-xl border border-line bg-bg/60 px-3 py-2 text-xs text-muted sm:col-span-2 lg:col-span-1">
              Avg ≥ <span className="num w-8 text-sm text-fg">{minSpeed || minAvailable}</span>
              <input type="range" min={minAvailable} max={maxAvailable} value={minSpeed || minAvailable} onChange={(e) => setMinSpeed(Number(e.target.value) === minAvailable ? 0 : Number(e.target.value))} className="w-28" aria-label="Minimum average speed" />
            </label>
            {activeFilters > 0 && <button onClick={reset} className="btn-ghost text-xs"><RotateCcw size={14} /> Reset</button>}
          </div>
        </div>
      </div>

      <div className="mb-3 text-sm text-muted">Showing <span className="font-semibold text-fg">{filtered.length}</span> of {sessions.length} sessions</div>

      {!filtered.length ? (
        <div className="card">
          <EmptyState icon={Search} title="No matching sessions" text="Try a different search term or widen your filters." action={<button onClick={reset} className="btn-secondary"><RotateCcw size={16} /> Clear filters</button>} />
        </div>
      ) : (
        <>
          {/* desktop table */}
          <div className="card hidden overflow-hidden md:block">
            <table className="w-full text-sm">
              <thead>
                <tr className="border-b border-line text-left text-xs uppercase tracking-wider text-subtle">
                  <th className="px-5 py-3 font-semibold">Session</th>
                  <th className="px-3 py-3 text-right font-semibold">Balls</th>
                  <th className="px-3 py-3 text-right font-semibold">Avg speed</th>
                  <th className="px-3 py-3 font-semibold">Best delivery</th>
                  <th className="px-3 py-3 font-semibold">Consistency</th>
                  <th className="px-5 py-3" />
                </tr>
              </thead>
              <tbody>
                {filtered.map((s) => (
                  <tr key={s.id} onClick={() => navigate(`/history/${s.id}`)} className="group cursor-pointer border-b border-line/50 transition last:border-0 hover:bg-raised/60">
                    <td className="px-5 py-3.5">
                      <div className="font-semibold">{fmtDate(s.date, { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' })} <span className="font-normal text-subtle">· {fmtTime(s.date)}</span></div>
                      <div className="mt-0.5 flex items-center gap-1.5 text-xs text-subtle"><span className="chip px-2 py-0">{s.type}</span><MapPin size={11} />{s.venue}</div>
                    </td>
                    <td className="num px-3 text-right text-lg">{s.st.count}</td>
                    <td className="px-3 text-right"><span className="num text-lg">{s.st.avgSpeed}</span> <span className="text-xs text-subtle">km/h</span></td>
                    <td className="px-3">
                      <span className="inline-flex items-center gap-1.5"><Trophy size={14} className="text-warn" /> #{s.st.best.number} · <span className="font-semibold">{s.st.best.speed}</span> km/h · Q{s.st.best.scores.quality}</span>
                    </td>
                    <td className="px-3">
                      <div className="flex items-center gap-2">
                        <div className="h-1.5 w-20 overflow-hidden rounded-full bg-line"><div className={cx('h-full rounded-full', `bg-${scoreTone(s.st.consistency)}`)} style={{ width: `${s.st.consistency}%` }} /></div>
                        <span className="num">{s.st.consistency}</span>
                      </div>
                    </td>
                    <td className="px-5 text-right">
                      <Link to={`/history/${s.id}`} onClick={(e) => e.stopPropagation()} className="btn-secondary px-3 py-1.5 text-xs group-hover:border-accent/50">View details <ChevronRight size={14} /></Link>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          {/* mobile cards */}
          <div className="grid gap-3 md:hidden">
            {filtered.map((s) => (
              <div key={s.id} className="card p-4 animate-fade-up">
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <div className="font-semibold">{fmtDate(s.date, { weekday: 'short', day: 'numeric', month: 'short' })} · {fmtTime(s.date)}</div>
                    <div className="mt-0.5 text-xs text-subtle">{s.type} · {s.venue}</div>
                  </div>
                  <span className="chip">{fmtDuration(s.durationSec)}</span>
                </div>
                <div className="mt-3 grid grid-cols-4 gap-2 text-center">
                  {[['Balls', s.st.count], ['Avg', s.st.avgSpeed], ['Best', s.st.best.speed], ['Consist.', s.st.consistency]].map(([l, v]) => (
                    <div key={l} className="rounded-lg bg-bg/50 py-2"><div className="num text-lg">{v}</div><div className="text-[10px] uppercase text-subtle">{l}</div></div>
                  ))}
                </div>
                <Link to={`/history/${s.id}`} className="btn-secondary mt-3 w-full">View details <ChevronRight size={14} /></Link>
              </div>
            ))}
          </div>
        </>
      )}
    </div>
  )
}
