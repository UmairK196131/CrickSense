import { Area, CartesianGrid, ComposedChart, Line, ReferenceArea, ReferenceDot, ReferenceLine, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { useApp } from '../../context/AppContext'
import { PITCH_LENGTH, STUMP_HALF, STUMP_HEIGHT, trajectory } from '../../utils/analysis'
import { ChartTooltip } from '../ui'

const axis = (colors) => ({ stroke: colors.subtle, fontSize: 11, tickLine: false, axisLine: { stroke: colors.line } })

// Side-on view: ball height (m) against distance down the pitch (m)
export function SideTrajectory({ delivery, height = 230 }) {
  const { colors } = useApp()
  const pts = trajectory(delivery).map((p) => ({ ...p, hcm: p.h }))
  const bounceY = PITCH_LENGTH - delivery.pitch.d
  return (
    <ResponsiveContainer width="100%" height={height}>
      <ComposedChart data={pts} margin={{ top: 10, right: 12, bottom: 18, left: -8 }}>
        <defs>
          <linearGradient id="traj-side" x1="0" x2="0" y1="0" y2="1">
            <stop offset="0" stopColor={colors.accent} stopOpacity=".35" />
            <stop offset="1" stopColor={colors.accent} stopOpacity="0" />
          </linearGradient>
        </defs>
        <CartesianGrid stroke={colors.line} strokeDasharray="3 5" vertical={false} />
        <XAxis dataKey="y" type="number" domain={[0, 20.5]} ticks={[0, 4, 8, 12, 16, 20.12]} tickFormatter={(v) => `${Math.round(v)}m`} {...axis(colors)} label={{ value: 'Distance from bowler’s stumps', position: 'insideBottom', offset: -10, fill: colors.subtle, fontSize: 11 }} />
        <YAxis type="number" domain={[0, 2.5]} tickFormatter={(v) => `${v}m`} {...axis(colors)} width={44} />
        <ReferenceArea x1={PITCH_LENGTH - 0.12} x2={PITCH_LENGTH + 0.12} y1={0} y2={STUMP_HEIGHT} fill={colors.warn} fillOpacity={0.55} stroke={colors.warn} />
        <ReferenceLine x={bounceY} stroke={colors.subtle} strokeDasharray="4 4" label={{ value: 'Bounce', position: 'top', fill: colors.muted, fontSize: 10 }} />
        <Tooltip content={<ChartTooltip labelFormatter={(l) => `${Number(l).toFixed(1)} m down the pitch`} />} />
        <Area dataKey="h" name="Height" unit=" m" type="monotone" stroke="none" fill="url(#traj-side)" isAnimationActive />
        <Line dataKey="h" name="Height" unit=" m" type="monotone" stroke={colors.accent} strokeWidth={3} dot={false} activeDot={{ r: 5 }} />
        <ReferenceDot x={bounceY} y={0} r={6} fill={colors.accent} stroke="#fff" strokeWidth={2} />
      </ComposedChart>
    </ResponsiveContainer>
  )
}

// Bird's-eye view: lateral position (cm) against distance
export function TopTrajectory({ delivery, height = 230 }) {
  const { colors } = useApp()
  const pts = trajectory(delivery).map((p) => ({ ...p, xcm: Math.round(p.x * 100) }))
  const bounceY = PITCH_LENGTH - delivery.pitch.d
  return (
    <ResponsiveContainer width="100%" height={height}>
      <ComposedChart data={pts} margin={{ top: 10, right: 12, bottom: 18, left: -8 }}>
        <CartesianGrid stroke={colors.line} strokeDasharray="3 5" vertical={false} />
        <XAxis dataKey="y" type="number" domain={[0, 20.5]} ticks={[0, 4, 8, 12, 16, 20.12]} tickFormatter={(v) => `${Math.round(v)}m`} {...axis(colors)} label={{ value: 'Distance from bowler’s stumps', position: 'insideBottom', offset: -10, fill: colors.subtle, fontSize: 11 }} />
        <YAxis type="number" domain={[-60, 60]} ticks={[-60, -30, 0, 30, 60]} tickFormatter={(v) => (v > 0 ? `${v} off` : v < 0 ? `${-v} leg` : '0')} {...axis(colors)} width={52} />
        <ReferenceArea y1={-STUMP_HALF * 100} y2={STUMP_HALF * 100} fill={colors.warn} fillOpacity={0.08} />
        <ReferenceArea x1={PITCH_LENGTH - 0.15} x2={PITCH_LENGTH + 0.15} y1={-STUMP_HALF * 100} y2={STUMP_HALF * 100} fill={colors.warn} fillOpacity={0.6} />
        <ReferenceLine x={bounceY} stroke={colors.subtle} strokeDasharray="4 4" />
        <ReferenceLine y={0} stroke={colors.line} />
        <Tooltip content={<ChartTooltip unit=" cm" labelFormatter={(l) => `${Number(l).toFixed(1)} m down the pitch`} />} />
        <Line dataKey="xcm" name="Lateral" type="monotone" stroke={colors.info} strokeWidth={3} dot={false} activeDot={{ r: 5 }} />
        <ReferenceDot x={bounceY} y={Math.round(delivery.pitch.x * 100)} r={6} fill={colors.info} stroke="#fff" strokeWidth={2} />
      </ComposedChart>
    </ResponsiveContainer>
  )
}
