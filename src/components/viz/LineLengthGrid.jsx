import { LENGTHS, LINES } from '../../utils/analysis'
import { cx } from '../ui'

// Heat-grid of line (columns, off → leg) against length (rows, full → short)
export default function LineLengthGrid({ deliveries = [], highlight }) {
  const counts = {}
  deliveries.forEach((d) => {
    const k = `${d.lengthKey}|${d.lineKey}`
    counts[k] = (counts[k] || 0) + 1
  })
  const max = Math.max(1, ...Object.values(counts))
  const hiKey = highlight ? `${highlight.lengthKey}|${highlight.lineKey}` : null
  const ideal = (l, n) => ['good', 'full'].includes(l) && ['off', 'outside'].includes(n)
  return (
    <div className="overflow-x-auto">
      <table className="w-full min-w-[420px] border-separate border-spacing-1 text-xs">
        <thead>
          <tr>
            <th className="w-24" />
            {LINES.map((l) => (
              <th key={l.key} className="pb-1 text-center font-semibold text-subtle">{l.short}</th>
            ))}
          </tr>
        </thead>
        <tbody>
          {LENGTHS.map((len) => (
            <tr key={len.key}>
              <th className="pr-2 text-right font-semibold text-muted">{len.label}</th>
              {LINES.map((ln) => {
                const k = `${len.key}|${ln.key}`
                const c = counts[k] || 0
                const isHi = hiKey === k
                return (
                  <td
                    key={ln.key}
                    title={`${len.label} · ${ln.label}: ${c} deliver${c === 1 ? 'y' : 'ies'}`}
                    className={cx('relative h-10 rounded-lg text-center font-semibold transition', isHi ? 'ring-2 ring-fg' : '', ideal(len.key, ln.key) ? 'outline outline-1 outline-dashed outline-accent/50' : '')}
                    style={{ background: c ? `rgb(var(--accent) / ${0.12 + (c / max) * 0.7})` : 'rgb(var(--raised))', color: c / max > 0.55 ? 'rgb(var(--accent-fg))' : 'rgb(var(--muted))' }}
                  >
                    {c || ''}
                    {isHi && <span className="absolute -right-1 -top-1 h-2.5 w-2.5 rounded-full bg-fg" />}
                  </td>
                )
              })}
            </tr>
          ))}
        </tbody>
      </table>
      <p className="mt-2 text-[11px] text-subtle">Dashed cells mark the target zone (full / good length, on or just outside off stump). Columns run off side → leg side for a right-handed batter.</p>
    </div>
  )
}
