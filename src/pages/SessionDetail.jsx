import { useMemo, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { ArrowLeft, Calendar, ChevronRight, Clock, Crosshair, Download, FileText, Gauge, Layers, MapPin, Printer, Target, Trash2, Trophy, Wind } from 'lucide-react'
import { Bar, BarChart, CartesianGrid, Cell, ReferenceLine, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { useApp } from '../context/AppContext'
import { Card, ChartTooltip, EmptyState, Modal, PageHeader, SimBadge, StatCard, cx } from '../components/ui'
import PitchMap from '../components/viz/PitchMap'
import LineLengthGrid from '../components/viz/LineLengthGrid'
import { fmtDate, fmtDuration, fmtTime, scoreTone, sessionStats } from '../utils/analysis'
import { exportSessionCSV, exportSessionReport } from '../utils/export'

export default function SessionDetail() {
  const { sessionId } = useParams()
  const { sessions, deleteSession, toast, colors, profile } = useApp()
  const navigate = useNavigate()
  const [confirm, setConfirm] = useState(false)
  const [metric, setMetric] = useState('speed')
  const session = sessions.find((s) => s.id === sessionId)
  const st = useMemo(() => (session ? sessionStats(session) : null), [session])

  if (!session) {
    return (
      <div className="card">
        <EmptyState icon={Calendar} title="Session not found" text="It may have been deleted." action={<Link to="/history" className="btn-primary">Back to history</Link>} />
      </div>
    )
  }

  const chartData = session.deliveries.map((d) => ({ n: d.number, speed: d.speed, quality: d.scores.quality, threat: d.scores.threat }))
  const metricCfg = { speed: ['speed', 'Speed', ' km/h'], quality: ['quality', 'Quality', ''], threat: ['threat', 'Threat', ''] }[metric]
  const avg = metric === 'speed' ? st.avgSpeed : metric === 'quality' ? st.avgQuality : st.avgThreat
  const tone = (q) => (q >= 75 ? colors.accent : q >= 55 ? colors.warn : colors.danger)

  return (
    <div className="print-area">
      <Link to="/history" className="no-print mb-4 inline-flex items-center gap-1.5 text-sm text-muted hover:text-accent"><ArrowLeft size={16} /> All sessions</Link>
      <PageHeader
        eyebrow={`${session.type} · ${session.focus}`}
        title={fmtDate(session.date, { weekday: 'long', day: 'numeric', month: 'long' })}
        subtitle={<span className="flex flex-wrap items-center gap-x-4 gap-y-1"><span className="flex items-center gap-1.5"><Clock size={14} />{fmtTime(session.date)} · {fmtDuration(session.durationSec)}</span><span className="flex items-center gap-1.5"><MapPin size={14} />{session.venue}</span></span>}
        actions={
          <div className="no-print flex flex-wrap gap-2">
            <SimBadge />
            <button className="btn-secondary" onClick={() => { exportSessionReport(session, profile); toast('Session report downloaded.') }}><FileText size={16} /> Report</button>
            <button className="btn-secondary" onClick={() => { exportSessionCSV(session); toast('Delivery data downloaded (CSV).') }}><Download size={16} /> CSV</button>
            <button className="btn-secondary px-3" onClick={() => window.print()} aria-label="Print"><Printer size={16} /></button>
            <button className="btn-danger px-3" onClick={() => setConfirm(true)} aria-label="Delete session"><Trash2 size={16} /></button>
          </div>
        }
      />

      <div className="grid grid-cols-2 gap-3 sm:gap-4 md:grid-cols-3 xl:grid-cols-6">
        <StatCard label="Deliveries" value={st.count} icon={Target} hint={`${Math.floor(st.count / 6)}.${st.count % 6} overs`} />
        <StatCard label="Avg speed" value={st.avgSpeed} unit="km/h" icon={Gauge} tone="info" />
        <StatCard label="Top speed" value={st.maxSpeed} unit="km/h" icon={Trophy} tone="warn" />
        <StatCard label="Avg swing" value={st.avgSwing} unit="°" icon={Wind} />
        <StatCard label="On target" value={st.onTarget} unit="%" icon={Crosshair} />
        <StatCard label="Consistency" value={st.consistency} unit="/100" icon={Layers} tone={scoreTone(st.consistency) === 'accent' ? 'accent' : 'warn'} />
      </div>

      <div className="mt-6 grid gap-6 xl:grid-cols-[2fr_1fr]">
        <Card
          title="Ball by ball"
          subtitle="Click a bar to open that delivery"
          icon={Gauge}
          action={
            <div className="no-print inline-flex rounded-xl border border-line bg-bg/60 p-1">
              {['speed', 'quality', 'threat'].map((m) => (
                <button key={m} onClick={() => setMetric(m)} className={cx('rounded-lg px-2.5 py-1 text-xs font-semibold capitalize transition', metric === m ? 'bg-accent text-accent-fg' : 'text-muted hover:text-fg')}>{m}</button>
              ))}
            </div>
          }
        >
          <ResponsiveContainer width="100%" height={300}>
            <BarChart data={chartData} margin={{ top: 10, right: 4, left: -18, bottom: 0 }}>
              <CartesianGrid stroke={colors.line} strokeDasharray="3 5" vertical={false} />
              <XAxis dataKey="n" stroke={colors.subtle} fontSize={11} tickLine={false} axisLine={false} interval={chartData.length > 18 ? 1 : 0} />
              <YAxis stroke={colors.subtle} fontSize={11} tickLine={false} axisLine={false} domain={metric === 'speed' ? ['dataMin - 6', 'dataMax + 2'] : [0, 100]} tickFormatter={(v) => Math.round(v)} />
              <Tooltip cursor={{ fill: colors.accentSoft }} content={<ChartTooltip unit={metricCfg[2]} labelFormatter={(l) => `Delivery #${l}`} />} />
              <ReferenceLine y={avg} stroke={colors.muted} strokeDasharray="4 4" label={{ value: `avg ${avg}`, fill: colors.muted, fontSize: 10, position: 'insideTopRight' }} />
              <Bar dataKey={metricCfg[0]} name={metricCfg[1]} radius={[6, 6, 0, 0]} onClick={(d) => navigate(`/results/${session.id}/${d.n}`)} className="cursor-pointer">
                {chartData.map((d) => <Cell key={d.n} fill={tone(d.quality)} fillOpacity={0.9} />)}
              </Bar>
            </BarChart>
          </ResponsiveContainer>
          <p className="mt-1 text-[11px] text-subtle">Bar colour shows delivery quality (green 75+, amber 55–74, red below 55).</p>
        </Card>
        <Card title="Pitch map" subtitle="Every delivery in this session" icon={MapPin}>
          <PitchMap deliveries={session.deliveries} height={340} onSelect={(d) => navigate(`/results/${session.id}/${d.number}`)} />
        </Card>
      </div>

      <div className="mt-6 grid gap-6 xl:grid-cols-[1fr_1fr]">
        <Card title="Line & length spread" icon={Crosshair}>
          <LineLengthGrid deliveries={session.deliveries} />
        </Card>
        <Card title="Best delivery" icon={Trophy}>
          <Link to={`/results/${session.id}/${st.best.number}`} className="group flex items-center gap-5 rounded-xl border border-accent/30 bg-gradient-to-br from-accent/15 to-transparent p-5 transition hover:border-accent/60">
            <div>
              <div className="eyebrow text-accent">Delivery #{st.best.number}</div>
              <div className="num mt-1 text-5xl">{st.best.speed}<span className="ml-1 text-base font-normal text-muted">km/h</span></div>
              <div className="text-sm text-muted">{st.best.length} · {st.best.line}</div>
            </div>
            <div className="ml-auto text-right">
              <div className="num text-4xl text-accent">{st.best.scores.quality}</div>
              <div className="text-[10px] uppercase text-subtle">Quality</div>
            </div>
            <ChevronRight className="text-subtle transition group-hover:translate-x-1 group-hover:text-accent" />
          </Link>
          <div className="mt-4 grid grid-cols-3 gap-2 text-center">
            {[['Avg quality', st.avgQuality], ['Avg threat', st.avgThreat], ['Hit stumps', session.deliveries.filter((d) => d.hitsStumps).length]].map(([l, v]) => (
              <div key={l} className="rounded-xl bg-bg/50 py-3"><div className="num text-2xl">{v}</div><div className="text-[10px] uppercase text-subtle">{l}</div></div>
            ))}
          </div>
        </Card>
      </div>

      <Card className="mt-6" title="All deliveries" icon={Target} bodyClass="p-0 sm:p-0">
        <div className="overflow-x-auto">
          <table className="w-full min-w-[640px] text-sm">
            <thead>
              <tr className="border-b border-line text-left text-xs uppercase tracking-wider text-subtle">
                {['#', 'Speed', 'Swing', 'Line', 'Length', 'Quality', 'Threat', 'Conf.', ''].map((h) => <th key={h} className="px-4 py-3 font-semibold">{h}</th>)}
              </tr>
            </thead>
            <tbody>
              {session.deliveries.map((d) => (
                <tr key={d.number} onClick={() => navigate(`/results/${session.id}/${d.number}`)} className="cursor-pointer border-b border-line/50 transition last:border-0 hover:bg-raised/60">
                  <td className="px-4 py-2.5 font-semibold text-subtle">{d.number}</td>
                  <td className="px-4"><span className="num text-base">{d.speed}</span> <span className="text-xs text-subtle">km/h</span></td>
                  <td className="px-4">{d.swing > 0 ? '+' : ''}{d.swing}°</td>
                  <td className="px-4">{d.line}</td>
                  <td className="px-4">{d.length}</td>
                  <td className="px-4"><span className={cx('num text-base', `text-${scoreTone(d.scores.quality)}`)}>{d.scores.quality}</span></td>
                  <td className="px-4"><span className="num text-base">{d.scores.threat}</span></td>
                  <td className="px-4 text-muted">{d.scores.confidence}%</td>
                  <td className="px-4 text-right"><ChevronRight size={16} className="inline text-subtle" /></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Card>

      <Modal
        open={confirm}
        onClose={() => setConfirm(false)}
        title="Delete session?"
        size="sm"
        footer={
          <>
            <button className="btn-ghost" onClick={() => setConfirm(false)}>Cancel</button>
            <button className="btn-danger" onClick={() => { deleteSession(session.id); toast('Session deleted.', 'info'); navigate('/history') }}><Trash2 size={16} /> Delete</button>
          </>
        }
      >
        <p className="text-sm text-muted">This removes the session and its {st.count} deliveries from this browser. This can’t be undone.</p>
      </Modal>
    </div>
  )
}
