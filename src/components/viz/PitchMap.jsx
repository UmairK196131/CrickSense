import { useState } from 'react'
import { useApp } from '../../context/AppContext'
import { LENGTHS } from '../../utils/analysis'

// Top-down pitch map viewed from behind the bowler (Hawk-Eye style).
// For a right-handed batter the off side appears on the LEFT.
const W = 300
const TOP = 46 // y of batter's stumps
const SX = 108 // px per metre laterally (stretched for readability)
const SY = 26 // px per metre along the pitch
const MAX_D = 14
const H = TOP + MAX_D * SY + 16

const px = (x) => W / 2 - x * SX
const py = (d) => TOP + d * SY

export default function PitchMap({ deliveries = [], highlight, onSelect, height = 420, showLegend = true, showZones = true }) {
  const { colors } = useApp()
  const [hover, setHover] = useState(null)
  const stripHalf = 1.25 * SX
  const dotColor = (q) => (q >= 75 ? colors.accent : q >= 55 ? colors.warn : colors.danger)
  const hovered = deliveries.find((d) => d.number === hover)

  return (
    <div className="relative">
      <svg viewBox={`0 0 ${W} ${H}`} style={{ maxHeight: height }} className="mx-auto block h-auto w-full" role="img" aria-label="Pitch map showing where deliveries landed">
        <defs>
          <linearGradient id="pm-fade" x1="0" x2="0" y1="0" y2="1">
            <stop offset="0" stopColor={colors.strip} stopOpacity="0.95" />
            <stop offset="1" stopColor={colors.strip} stopOpacity="0.55" />
          </linearGradient>
        </defs>
        <rect x="0" y="0" width={W} height={H} rx="14" fill={colors.turf} />
        {[...Array(6)].map((_, i) => (
          <rect key={i} x={(W / 6) * i} y="0" width={W / 12} height={H} fill={colors.turfDark} opacity=".5" />
        ))}
        <rect x={W / 2 - stripHalf} y={8} width={stripHalf * 2} height={H - 8} fill="url(#pm-fade)" />

        {showZones &&
          LENGTHS.map((l, i) => {
            const y1 = py(l.min)
            const y2 = py(Math.min(l.max, MAX_D))
            const isGood = l.key === 'good'
            return (
              <g key={l.key}>
                <rect x={W / 2 - stripHalf} y={y1} width={stripHalf * 2} height={y2 - y1} fill={isGood ? colors.accent : '#000'} opacity={isGood ? 0.16 : i % 2 ? 0.08 : 0.02} />
                <line x1={W / 2 - stripHalf} x2={W / 2 + stripHalf} y1={y1} y2={y1} stroke={colors.stripLine} strokeOpacity=".22" strokeDasharray="3 4" />
                <text x={W / 2 + stripHalf - 6} y={(y1 + y2) / 2 + 3} textAnchor="end" fontSize="9" fontWeight="700" fill={colors.stripLine} opacity=".75" style={{ textTransform: 'uppercase', letterSpacing: '.08em' }}>
                  {l.key === 'back' ? 'Back of len.' : l.label}
                </text>
              </g>
            )
          })}

        {/* creases */}
        <line x1={W / 2 - stripHalf} x2={W / 2 + stripHalf} y1={py(1.22)} y2={py(1.22)} stroke={colors.stripLine} strokeWidth="1.6" />
        <line x1={W / 2 - 1.32 * SX * 0.95} x2={W / 2 + 1.32 * SX * 0.95} y1={TOP} y2={TOP} stroke={colors.stripLine} strokeWidth="1.6" />
        {/* stumps */}
        {[-1, 0, 1].map((k) => (
          <rect key={k} x={W / 2 + k * 0.1 * SX - 2} y={TOP - 14} width="4" height="16" rx="1.5" fill={colors.stripLine} />
        ))}
        <rect x={W / 2 - 0.13 * SX} y={TOP - 16} width={0.26 * SX} height="3" rx="1.5" fill={colors.warn} opacity=".9" />
        {/* stump-line corridor */}
        <rect x={W / 2 - 0.114 * SX} y={TOP} width={0.228 * SX} height={MAX_D * SY} fill={colors.stripLine} opacity=".05" />
        <text x={14} y={28} fontSize="10" fontWeight="700" fill={colors.stripLine} opacity=".7">OFF</text>
        <text x={W - 14} y={28} fontSize="10" fontWeight="700" textAnchor="end" fill={colors.stripLine} opacity=".7">LEG</text>
        <text x={W / 2} y={H - 4} fontSize="8.5" textAnchor="middle" fill={colors.stripLine} opacity=".55">▲ Bowler’s end (view from behind bowler · RHB)</text>

        {/* deliveries */}
        {deliveries.map((d) => {
          const isHi = highlight === d.number
          const dim = highlight != null && !isHi
          const cx = px(Math.max(-1.3, Math.min(1.3, d.pitch.x)))
          const cy = py(Math.min(d.pitch.d, MAX_D - 0.2))
          return (
            <g
              key={d.number}
              onMouseEnter={() => setHover(d.number)}
              onMouseLeave={() => setHover(null)}
              onClick={() => onSelect?.(d)}
              style={{ cursor: onSelect ? 'pointer' : 'default' }}
            >
              {isHi && <circle cx={cx} cy={cy} r="13" fill="none" stroke={colors.accent} strokeWidth="2" className="origin-center" opacity=".6"><animate attributeName="r" values="8;16;8" dur="2s" repeatCount="indefinite" /><animate attributeName="opacity" values=".8;0;.8" dur="2s" repeatCount="indefinite" /></circle>}
              <circle cx={cx} cy={cy} r={isHi ? 7.5 : 5.2} fill={dotColor(d.scores.quality)} stroke={isHi ? '#fff' : '#0008'} strokeWidth={isHi ? 2 : 1} opacity={dim ? 0.35 : 0.95} />
              {(isHi || hover === d.number) && (
                <text x={cx} y={cy + 3} textAnchor="middle" fontSize="7" fontWeight="800" fill="#0b0d0c">{d.number}</text>
              )}
              <circle cx={cx} cy={cy} r="11" fill="transparent" />
            </g>
          )
        })}
      </svg>
      {hovered && (
        <div className="pointer-events-none absolute left-3 top-3 rounded-lg border border-line bg-surface/95 px-2.5 py-1.5 text-[11px] shadow-lg backdrop-blur">
          <div className="font-semibold">Ball {hovered.number} · {hovered.speed} km/h</div>
          <div className="text-muted">{hovered.length} · {hovered.line}</div>
        </div>
      )}
      {showLegend && (
        <div className="mt-3 flex flex-wrap items-center justify-center gap-3 text-[11px] text-muted">
          <Legend color={colors.accent} label="Quality 75+" />
          <Legend color={colors.warn} label="55–74" />
          <Legend color={colors.danger} label="Below 55" />
        </div>
      )}
    </div>
  )
}

const Legend = ({ color, label }) => (
  <span className="flex items-center gap-1.5">
    <span className="h-2.5 w-2.5 rounded-full" style={{ background: color }} />
    {label}
  </span>
)
