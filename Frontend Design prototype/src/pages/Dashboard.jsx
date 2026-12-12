import { useMemo, useState } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { Activity, ArrowUpRight, Calendar, ChevronRight, Gauge, Layers, MapPin, Play, Target, Trophy, Zap } from 'lucide-react'
import { Area, AreaChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { useApp } from '../context/AppContext'
import { Avatar, Bar, Card, ChartTooltip, EmptyState, Segmented, SimBadge, StatCard, cx } from '../components/ui'
import PitchMap from '../components/viz/PitchMap'
import { fmtDate, fmtTime, overallStats, scoreTone, sessionStats } from '../utils/analysis'

const greeting = () => {
  const h = new Date().getHours()
  return h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening'
}

const METRICS = {
  speed: { label: 'Speed', key: 'avgSpeed', unit: ' km/h', name: 'Avg speed' },
  quality: { label: 'Quality', key: 'avgQuality', unit: '', name: 'Avg quality' },
  consistency: { label: 'Consistency', key: 'consistency', unit: '', name: 'Consistency' },
}

export default function Dashboard() {
  const { profile, sessions, colors } = useApp()
  const navigate = useNavigate()
  const [metric, setMetric] = useState('speed')
  const stats = useMemo(() => overallStats(sessions), [sessions])
  const series = useMemo(
    () =>
      sessions
        .slice(0, 12)
        .reverse()
        .map((s) => ({ date: fmtDate(s.date, { day: 'numeric', month: 'short' }), ...sessionStats(s) })),
    [sessions],
  )
  const latest = sessions[0]
  const latestStats = latest ? sessionStats(latest) : null
  const prev = sessions[1] ? sessionStats(sessions[1]) : null
  const first = profile?.name?.split(' ')[0]

  return (
    <div className="space-y-6">
      {/* Hero */}
      <section className="card turf-stripes relative overflow-hidden p-5 sm:p-7 animate-fade-up">
        <div className="pointer-events-none absolute -right-20 -top-24 h-72 w-72 rounded-full bg-accent/15 blur-3xl" />
        <div className="relative flex flex-col gap-6 md:flex-row md:items-center md:justify-between">
          <div className="flex items-center gap-4">
            <Avatar profile={profile} size={64} className="hidden sm:grid" />
            <div>
              <div className="eyebrow">{new Date().toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' })}</div>
              <h1 className="mt-1 text-3xl font-bold uppercase leading-none sm:text-5xl">
                {greeting()}, <span className="text-accent">{first}</span>
              </h1>
              <div className="mt-3 flex flex-wrap gap-2">
                <span className="chip"><Zap size={12} className="text-accent" /> {profile?.arm} {profile?.style}</span>
                {profile?.team && <span className="chip">{profile.team}</span>}
                <span className="chip">PB {stats.maxSpeed || '—'} km/h</span>
              </div>
            </div>
          </div>
          <div className="flex flex-col gap-2 sm:flex-row md:flex-col lg:flex-row">
            <button onClick={() => navigate('/live')} className="btn-primary px-6 py-3.5 text-base">
              <Play size={18} fill="currentColor" /> Start New Analysis
            </button>
            {latest && (
              <Link to={`/history/${latest.id}`} className="btn-secondary py-3.5">
                Last session <ArrowUpRight size={16} />
              </Link>
            )}
          </div>
        </div>
      </section>

      {!sessions.length ? (
        <div className="card">
          <EmptyState
            icon={Activity}
            title="No sessions yet"
            text="Record your first bowling session to start building your performance profile."
            action={<button onClick={() => navigate('/live')} className="btn-primary"><Play size={16} /> Start first session</button>}
          />
        </div>
      ) : (
        <>
          <div className="flex items-center justify-between">
            <h2 className="text-xl font-semibold uppercase text-muted">Career overview</h2>
            <SimBadge />
          </div>
          <div className="grid grid-cols-2 gap-3 sm:gap-4 md:grid-cols-3 xl:grid-cols-5">
            <StatCard label="Deliveries analysed" value={stats.deliveries} icon={Target} hint={`${Math.floor(stats.deliveries / 6)} overs`} delay={0} />
            <StatCard label="Bowling sessions" value={stats.sessions} icon={Calendar} tone="info" hint="All time" delay={50} />
            <StatCard label="Average speed" value={stats.avgSpeed} unit="km/h" icon={Gauge} hint="All deliveries" delay={100} trend={latestStats && prev ? Math.round((latestStats.avgSpeed - prev.avgSpeed) * 10) / 10 : null} />
            <StatCard label="Best speed" value={stats.maxSpeed} unit="km/h" icon={Trophy} tone="warn" hint="Personal best" delay={150} />
            <div className="col-span-2 md:col-span-1">
              <StatCard label="Consistency score" value={stats.consistency} unit="/100" icon={Layers} hint="Line · length · pace" delay={200} trend={latestStats && prev ? latestStats.consistency - prev.consistency : null} />
            </div>
          </div>

          <div className="grid gap-6 xl:grid-cols-3">
            <Card
              className="xl:col-span-2"
              title="Performance overview"
              subtitle={`Last ${series.length} sessions`}
              icon={Activity}
              action={<Segmented size="sm" options={Object.entries(METRICS).map(([v, m]) => ({ value: v, label: m.label }))} value={metric} onChange={setMetric} />}
            >
              <ResponsiveContainer width="100%" height={280}>
                <AreaChart data={series} margin={{ top: 10, right: 6, left: -18, bottom: 0 }}>
                  <defs>
                    <linearGradient id="dash-area" x1="0" x2="0" y1="0" y2="1">
                      <stop offset="0" stopColor={colors.accent} stopOpacity=".4" />
                      <stop offset="1" stopColor={colors.accent} stopOpacity="0" />
                    </linearGradient>
                  </defs>
                  <CartesianGrid stroke={colors.line} strokeDasharray="3 5" vertical={false} />
                  <XAxis dataKey="date" stroke={colors.subtle} fontSize={11} tickLine={false} axisLine={false} />
                  <YAxis stroke={colors.subtle} fontSize={11} tickLine={false} axisLine={false} domain={['dataMin - 4', 'dataMax + 3']} tickFormatter={(v) => Math.round(v)} />
                  <Tooltip content={<ChartTooltip unit={METRICS[metric].unit} />} cursor={{ stroke: colors.accent, strokeOpacity: 0.3 }} />
                  <Area type="monotone" dataKey={METRICS[metric].key} name={METRICS[metric].name} stroke={colors.accent} strokeWidth={2.5} fill="url(#dash-area)" dot={{ r: 3, fill: colors.accent, strokeWidth: 0 }} activeDot={{ r: 6 }} />
                </AreaChart>
              </ResponsiveContainer>
            </Card>

            <Card title="Latest pitch map" subtitle={latest ? fmtDate(latest.date) : ''} icon={MapPin} action={<Link to={`/history/${latest.id}`} className="text-xs font-semibold text-accent hover:underline">Open</Link>}>
              <PitchMap deliveries={latest.deliveries} height={300} onSelect={(d) => navigate(`/results/${latest.id}/${d.number}`)} />
            </Card>
          </div>

          <div className="grid gap-6 xl:grid-cols-3">
            <Card className="xl:col-span-2" title="Recent sessions" icon={Calendar} action={<Link to="/history" className="flex items-center text-xs font-semibold text-accent hover:underline">View all <ChevronRight size={14} /></Link>} bodyClass="p-2 sm:p-3">
              <ul className="divide-y divide-line/60">
                {sessions.slice(0, 5).map((s) => {
                  const st = sessionStats(s)
                  return (
                    <li key={s.id}>
                      <Link to={`/history/${s.id}`} className="group flex items-center gap-4 rounded-xl px-3 py-3 transition hover:bg-raised">
                        <div className="grid h-12 w-12 shrink-0 place-items-center rounded-xl border border-line bg-bg/60 text-center leading-none">
                          <div>
                            <div className="num text-lg">{new Date(s.date).getDate()}</div>
                            <div className="text-[9px] uppercase text-subtle">{fmtDate(s.date, { month: 'short' })}</div>
                          </div>
                        </div>
                        <div className="min-w-0 flex-1">
                          <div className="truncate text-sm font-semibold">{s.type} · {s.focus}</div>
                          <div className="truncate text-xs text-subtle">{fmtTime(s.date)} · {s.venue}</div>
                        </div>
                        <div className="hidden text-right sm:block">
                          <div className="num text-lg">{st.count}</div>
                          <div className="text-[10px] uppercase text-subtle">balls</div>
                        </div>
                        <div className="hidden text-right sm:block">
                          <div className="num text-lg">{st.avgSpeed}</div>
                          <div className="text-[10px] uppercase text-subtle">avg km/h</div>
                        </div>
                        <div className="w-16 text-right">
                          <div className={cx('num text-lg', `text-${scoreTone(st.consistency)}`)}>{st.consistency}</div>
                          <div className="text-[10px] uppercase text-subtle">consist.</div>
                        </div>
                        <ChevronRight size={16} className="text-subtle transition group-hover:translate-x-0.5 group-hover:text-accent" />
                      </Link>
                    </li>
                  )
                })}
              </ul>
            </Card>

            <QuickAccess session={latest} stats={latestStats} />
          </div>
        </>
      )}
    </div>
  )
}

function QuickAccess({ session, stats }) {
  const b = stats.best
  return (
    <Card title="Quick access" subtitle="Best ball of your last session" icon={Trophy}>
      <Link to={`/results/${session.id}/${b.number}`} className="group block rounded-xl border border-accent/30 bg-gradient-to-br from-accent/15 to-transparent p-4 transition hover:border-accent/60">
        <div className="flex items-center justify-between">
          <span className="eyebrow text-accent">Delivery #{b.number}</span>
          <ArrowUpRight size={16} className="text-accent transition group-hover:-translate-y-0.5 group-hover:translate-x-0.5" />
        </div>
        <div className="mt-2 flex items-baseline gap-2">
          <span className="num text-5xl">{b.speed}</span>
          <span className="text-muted">km/h</span>
        </div>
        <div className="mt-1 text-sm text-muted">{b.length} · {b.line} · {Math.abs(b.swing)}° swing</div>
        <div className="mt-4 grid grid-cols-3 gap-2 text-center">
          {[
            ['Quality', b.scores.quality],
            ['Threat', b.scores.threat],
            ['Confid.', b.scores.confidence],
          ].map(([l, v]) => (
            <div key={l} className="rounded-lg bg-bg/50 py-2">
              <div className="num text-xl">{v}</div>
              <div className="text-[10px] uppercase text-subtle">{l}</div>
            </div>
          ))}
        </div>
      </Link>
      <div className="mt-5 space-y-3">
        {[
          ['On-target deliveries', stats.onTarget, '%'],
          ['Average quality', stats.avgQuality, ''],
          ['Average wicket threat', stats.avgThreat, ''],
        ].map(([l, v, u]) => (
          <div key={l}>
            <div className="mb-1 flex justify-between text-xs"><span className="text-muted">{l}</span><span className="font-semibold">{v}{u}</span></div>
            <Bar value={v} tone={scoreTone(v)} />
          </div>
        ))}
      </div>
      <Link to="/results" className="btn-secondary mt-5 w-full">Browse all delivery results</Link>
    </Card>
  )
}
