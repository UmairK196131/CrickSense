import { useMemo, useState } from 'react'
import { Link } from 'react-router-dom'
import { Award, ChartLine, ChevronDown, Download, Flame, Gauge, Layers, Printer, Sparkles, Target, TrendingDown, TrendingUp, Trophy, Wind } from 'lucide-react'
import {
  Bar, BarChart, CartesianGrid, Legend, Line, LineChart, PolarAngleAxis, PolarGrid, PolarRadiusAxis, Radar, RadarChart, ResponsiveContainer, Tooltip, XAxis, YAxis, Area, ComposedChart,
} from 'recharts'
import { useApp } from '../context/AppContext'
import { Card, ChartTooltip, EmptyState, PageHeader, Segmented, SimBadge, SimNotice, cx } from '../components/ui'
import { fmtDate, sessionStats } from '../utils/analysis'
import { exportAllSessionsCSV, exportSessionReport } from '../utils/export'

const mean = (a) => (a.length ? a.reduce((s, v) => s + v, 0) / a.length : 0)

export default function Reports() {
  const { sessions, colors, toast, profile } = useApp()
  const [range, setRange] = useState('all')
  const scoped = useMemo(() => (range === 'all' ? sessions : sessions.slice(0, Number(range))), [sessions, range])
  const data = useMemo(
    () =>
      [...scoped].reverse().map((s) => {
        const st = sessionStats(s)
        return { id: s.id, date: fmtDate(s.date, { day: 'numeric', month: 'short' }), ...st }
      }),
    [scoped],
  )

  const [a, setA] = useState(sessions[Math.min(sessions.length - 1, 4)]?.id)
  const [b, setB] = useState(sessions[0]?.id)

  if (sessions.length < 2) {
    return (
      <div>
        <PageHeader eyebrow="Insights" title="Performance reports" />
        <div className="card">
          <EmptyState icon={ChartLine} title="Not enough data yet" text="Complete at least two sessions to see trends and comparisons." action={<Link to="/live" className="btn-primary">Record a session</Link>} />
        </div>
      </div>
    )
  }

  const half = Math.max(1, Math.floor(data.length / 2))
  const early = data.slice(0, half)
  const recent = data.slice(-half)
  const delta = (k) => Math.round((mean(recent.map((d) => d[k])) - mean(early.map((d) => d[k]))) * 10) / 10
  const all = scoped.flatMap((s) => s.deliveries.map((d) => ({ ...d, sid: s.id, date: s.date })))
  const pick = (fn) => all.reduce((best, d) => (fn(d) > fn(best) ? d : best), all[0])
  const bests = [
    { icon: Gauge, label: 'Fastest delivery', d: pick((d) => d.speed), value: (d) => `${d.speed} km/h` },
    { icon: Sparkles, label: 'Highest quality', d: pick((d) => d.scores.quality), value: (d) => `${d.scores.quality}/100` },
    { icon: Flame, label: 'Highest wicket threat', d: pick((d) => d.scores.threat), value: (d) => `${d.scores.threat}/100` },
    { icon: Wind, label: 'Most swing', d: pick((d) => Math.abs(d.swing)), value: (d) => `${Math.abs(d.swing)}°` },
  ]

  const norm = (v, lo, hi) => Math.round(Math.max(0, Math.min(100, ((v - lo) / (hi - lo)) * 100)))
  const baseSpeed = { Fast: 120, Medium: 100, Spin: 72 }[profile.style] || 110
  const radar = (set) => ({
    Pace: norm(mean(set.map((d) => d.avgSpeed)), baseSpeed, baseSpeed + 25),
    Quality: Math.round(mean(set.map((d) => d.avgQuality))),
    Threat: Math.round(mean(set.map((d) => d.avgThreat))),
    Consistency: Math.round(mean(set.map((d) => d.consistency))),
    Accuracy: Math.round(mean(set.map((d) => d.onTarget))),
  })
  const rE = radar(early)
  const rR = radar(recent)
  const radarData = Object.keys(rE).map((k) => ({ metric: k, Early: rE[k], Recent: rR[k] }))

  const sa = sessions.find((s) => s.id === a)
  const sb = sessions.find((s) => s.id === b)
  const A = sa ? sessionStats(sa) : null
  const B = sb ? sessionStats(sb) : null
  const cmpRows = A && B ? [
    ['Avg speed', 'avgSpeed', ' km/h'], ['Top speed', 'maxSpeed', ' km/h'], ['Avg quality', 'avgQuality', ''], ['Avg threat', 'avgThreat', ''], ['Consistency', 'consistency', ''], ['On target', 'onTarget', '%'],
  ] : []
  const cmpChart = cmpRows.filter((r) => !r[1].includes('Speed')).map(([l, k]) => ({ metric: l, A: A[k], B: B[k] }))

  const axisProps = { stroke: colors.subtle, fontSize: 11, tickLine: false, axisLine: false }

  return (
    <div className="print-area">
      <PageHeader
        eyebrow="Insights"
        title="Performance reports"
        subtitle={`${profile.name} · ${profile.arm} ${profile.style.toLowerCase()} · ${scoped.length} sessions analysed`}
        actions={
          <div className="no-print flex flex-wrap gap-2">
            <Segmented size="sm" options={[{ value: '5', label: 'Last 5' }, { value: '10', label: 'Last 10' }, { value: 'all', label: 'All' }]} value={range} onChange={setRange} />
            <button className="btn-secondary" onClick={() => { exportSessionReport(sessions[0], profile); toast('Sample session report downloaded.') }}><Download size={16} /> Sample report</button>
            <button className="btn-secondary" onClick={() => { exportAllSessionsCSV(scoped); toast('Summary CSV downloaded.') }}><Download size={16} /> CSV</button>
            <button className="btn-secondary px-3" onClick={() => window.print()} aria-label="Print report"><Printer size={16} /></button>
          </div>
        }
      />
      <SimNotice>Trends are calculated from simulated sample sessions to demonstrate the reporting experience.</SimNotice>

      {/* progress overview */}
      <div className="grid gap-6 xl:grid-cols-[1fr_1.3fr]">
        <Card title="Overall progress" subtitle={`Earlier ${half} vs latest ${half} sessions`} icon={Award}>
          <ResponsiveContainer width="100%" height={280}>
            <RadarChart data={radarData} outerRadius="72%">
              <PolarGrid stroke={colors.line} />
              <PolarAngleAxis dataKey="metric" tick={{ fill: colors.muted, fontSize: 11 }} />
              <PolarRadiusAxis domain={[0, 100]} tick={false} axisLine={false} />
              <Radar name="Earlier" dataKey="Early" stroke={colors.subtle} fill={colors.subtle} fillOpacity={0.15} />
              <Radar name="Recent" dataKey="Recent" stroke={colors.accent} fill={colors.accent} fillOpacity={0.3} />
              <Legend wrapperStyle={{ fontSize: 12 }} />
              <Tooltip content={<ChartTooltip />} />
            </RadarChart>
          </ResponsiveContainer>
        </Card>
        <div className="grid grid-cols-2 gap-3 sm:gap-4">
          {[
            [Gauge, 'Average speed', delta('avgSpeed'), ' km/h'],
            [Sparkles, 'Delivery quality', delta('avgQuality'), ' pts'],
            [Flame, 'Wicket threat', delta('avgThreat'), ' pts'],
            [Layers, 'Consistency', delta('consistency'), ' pts'],
          ].map(([Icon, l, v, u], i) => (
            <div key={l} className="card p-5 animate-fade-up" style={{ animationDelay: `${i * 50}ms` }}>
              <div className="flex items-center justify-between text-xs text-muted"><span>{l}</span><Icon size={16} className="text-accent" /></div>
              <div className={cx('num mt-3 flex items-center gap-1.5 text-4xl', v >= 0 ? 'text-accent' : 'text-danger')}>
                {v >= 0 ? <TrendingUp size={26} /> : <TrendingDown size={26} />}{v > 0 ? '+' : ''}{v}<span className="text-base font-normal text-muted">{u}</span>
              </div>
              <div className="mt-1 text-xs text-subtle">Change from earlier to recent sessions</div>
            </div>
          ))}
        </div>
      </div>

      {/* trends */}
      <div className="mt-6 grid gap-6 xl:grid-cols-2">
        <Card title="Bowling speed trend" subtitle="Average and top speed per session" icon={Gauge}>
          <ResponsiveContainer width="100%" height={260}>
            <ComposedChart data={data} margin={{ top: 10, right: 6, left: -18, bottom: 0 }}>
              <defs>
                <linearGradient id="rep-speed" x1="0" x2="0" y1="0" y2="1">
                  <stop offset="0" stopColor={colors.accent} stopOpacity=".3" /><stop offset="1" stopColor={colors.accent} stopOpacity="0" />
                </linearGradient>
              </defs>
              <CartesianGrid stroke={colors.line} strokeDasharray="3 5" vertical={false} />
              <XAxis dataKey="date" {...axisProps} />
              <YAxis {...axisProps} domain={['dataMin - 4', 'dataMax + 2']} tickFormatter={(v) => Math.round(v)} />
              <Tooltip content={<ChartTooltip unit=" km/h" />} />
              <Legend wrapperStyle={{ fontSize: 12 }} />
              <Area type="monotone" dataKey="avgSpeed" name="Average" stroke={colors.accent} strokeWidth={2.5} fill="url(#rep-speed)" dot={{ r: 3, fill: colors.accent, strokeWidth: 0 }} />
              <Line type="monotone" dataKey="maxSpeed" name="Top speed" stroke={colors.warn} strokeWidth={2} strokeDasharray="5 4" dot={{ r: 3, fill: colors.warn, strokeWidth: 0 }} />
            </ComposedChart>
          </ResponsiveContainer>
        </Card>
        <Card title="Quality & wicket threat" subtitle="Average score per session" icon={Sparkles}>
          <ResponsiveContainer width="100%" height={260}>
            <LineChart data={data} margin={{ top: 10, right: 6, left: -18, bottom: 0 }}>
              <CartesianGrid stroke={colors.line} strokeDasharray="3 5" vertical={false} />
              <XAxis dataKey="date" {...axisProps} />
              <YAxis {...axisProps} domain={[30, 100]} />
              <Tooltip content={<ChartTooltip />} />
              <Legend wrapperStyle={{ fontSize: 12 }} />
              <Line type="monotone" dataKey="avgQuality" name="Delivery Quality" stroke={colors.accent} strokeWidth={2.5} dot={{ r: 3 }} />
              <Line type="monotone" dataKey="avgThreat" name="Wicket Threat" stroke={colors.danger} strokeWidth={2.5} dot={{ r: 3 }} />
            </LineChart>
          </ResponsiveContainer>
        </Card>
      </div>

      <Card className="mt-6" title="Bowling consistency" subtitle="Consistency score and % of deliveries on target" icon={Layers}>
        <ResponsiveContainer width="100%" height={260}>
          <ComposedChart data={data} margin={{ top: 10, right: 6, left: -18, bottom: 0 }}>
            <CartesianGrid stroke={colors.line} strokeDasharray="3 5" vertical={false} />
            <XAxis dataKey="date" {...axisProps} />
            <YAxis {...axisProps} domain={[0, 100]} />
            <Tooltip content={<ChartTooltip />} cursor={{ fill: colors.accentSoft }} />
            <Legend wrapperStyle={{ fontSize: 12 }} />
            <Bar dataKey="consistency" name="Consistency" fill={colors.accent} radius={[6, 6, 0, 0]} maxBarSize={36} />
            <Line type="monotone" dataKey="onTarget" name="On target %" unit="%" stroke={colors.info} strokeWidth={2.5} dot={{ r: 3 }} />
          </ComposedChart>
        </ResponsiveContainer>
      </Card>

      {/* comparison */}
      <Card className="mt-6" title="Session comparison" subtitle="Pick any two sessions" icon={ChartLine}>
        <div className="mb-5 grid gap-3 sm:grid-cols-2">
          {[[a, setA, 'A', colors.subtle], [b, setB, 'B', colors.accent]].map(([v, set, l, c]) => (
            <label key={l} className="flex items-center gap-3">
              <span className="grid h-9 w-9 shrink-0 place-items-center rounded-lg font-display text-lg font-bold" style={{ background: c, color: '#06140b' }}>{l}</span>
              <div className="relative flex-1">
                <select value={v} onChange={(e) => set(e.target.value)} className="input appearance-none py-2 pr-9 text-sm">
                  {sessions.map((s) => <option key={s.id} value={s.id}>{fmtDate(s.date)} · {s.type} · {s.deliveries.length} balls</option>)}
                </select>
                <ChevronDown size={16} className="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 text-subtle" />
              </div>
            </label>
          ))}
        </div>
        {A && B && (
          <div className="grid gap-6 lg:grid-cols-[1.4fr_1fr]">
            <ResponsiveContainer width="100%" height={250}>
              <BarChart data={cmpChart} margin={{ top: 10, right: 6, left: -18, bottom: 0 }}>
                <CartesianGrid stroke={colors.line} strokeDasharray="3 5" vertical={false} />
                <XAxis dataKey="metric" {...axisProps} />
                <YAxis {...axisProps} domain={[0, 100]} />
                <Tooltip content={<ChartTooltip />} cursor={{ fill: colors.accentSoft }} />
                <Bar dataKey="A" name="Session A" fill={colors.subtle} radius={[6, 6, 0, 0]} maxBarSize={30} />
                <Bar dataKey="B" name="Session B" fill={colors.accent} radius={[6, 6, 0, 0]} maxBarSize={30} />
              </BarChart>
            </ResponsiveContainer>
            <table className="w-full text-sm">
              <thead><tr className="text-left text-xs uppercase tracking-wider text-subtle"><th className="pb-2">Metric</th><th className="pb-2 text-right">A</th><th className="pb-2 text-right">B</th><th className="pb-2 text-right">Δ</th></tr></thead>
              <tbody>
                {cmpRows.map(([l, k, u]) => {
                  const d = Math.round((B[k] - A[k]) * 10) / 10
                  return (
                    <tr key={k} className="border-t border-line/60">
                      <td className="py-2.5 text-muted">{l}</td>
                      <td className="num py-2.5 text-right">{A[k]}{u}</td>
                      <td className="num py-2.5 text-right">{B[k]}{u}</td>
                      <td className={cx('num py-2.5 text-right', d > 0 ? 'text-accent' : d < 0 ? 'text-danger' : 'text-muted')}>{d > 0 ? '+' : ''}{d}</td>
                    </tr>
                  )
                })}
              </tbody>
            </table>
          </div>
        )}
      </Card>

      {/* best deliveries */}
      <h2 className="mb-4 mt-8 flex items-center gap-2 text-2xl font-semibold uppercase"><Trophy size={20} className="text-warn" /> Best delivery statistics</h2>
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {bests.map(({ icon: Icon, label, d, value }) => (
          <Link key={label} to={`/results/${d.sid}/${d.number}`} className="card card-hover group p-5">
            <div className="flex items-center justify-between">
              <span className="grid h-9 w-9 place-items-center rounded-lg bg-warn/10 text-warn"><Icon size={18} /></span>
              <SimBadge text="Sim" />
            </div>
            <div className="mt-3 text-xs text-muted">{label}</div>
            <div className="num text-3xl">{value(d)}</div>
            <div className="mt-1 text-xs text-subtle">Ball #{d.number} · {fmtDate(d.date)} · {d.length}</div>
            <div className="mt-3 text-xs font-semibold text-accent opacity-0 transition group-hover:opacity-100">Open delivery →</div>
          </Link>
        ))}
      </div>
      <p className="mt-6 flex items-center gap-1.5 text-xs text-subtle"><Target size={12} /> Tip: use the print button to save this report as a PDF.</p>
    </div>
  )
}
