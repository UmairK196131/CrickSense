// ---------------------------------------------------------------------------
// CrickSense – simulation & analysis helpers (FRONTEND PROTOTYPE)
//
// Everything in this file produces SIMULATED values for demonstration.
// No computer-vision model (YOLO / ByteTrack) is connected. When the real
// Python backend is integrated, replace `simulateDelivery()` with the model's
// output and keep the classification / aggregation helpers.
// ---------------------------------------------------------------------------

export const PITCH_LENGTH = 20.12 // metres, stumps to stumps
export const STUMP_HALF = 0.1143 // half width of the stumps (m)
export const STUMP_HEIGHT = 0.711

// Lines are measured as lateral offset (m) from middle stump.
// Positive = off side of a right-handed batter.
export const LINES = [
  { key: 'wide', label: 'Wide outside off', short: 'Wide', min: 0.4, max: Infinity },
  { key: 'outside', label: 'Outside off', short: 'Outside off', min: 0.18, max: 0.4 },
  { key: 'off', label: 'Off stump', short: 'Off', min: 0.06, max: 0.18 },
  { key: 'middle', label: 'Middle stump', short: 'Middle', min: -0.06, max: 0.06 },
  { key: 'leg', label: 'Leg stump', short: 'Leg', min: -0.18, max: -0.06 },
  { key: 'downleg', label: 'Down leg', short: 'Down leg', min: -Infinity, max: -0.18 },
]

// Lengths are measured as distance (m) of the bounce point from the batter's stumps.
export const LENGTHS = [
  { key: 'yorker', label: 'Yorker', min: 0, max: 2 },
  { key: 'full', label: 'Full', min: 2, max: 6 },
  { key: 'good', label: 'Good length', min: 6, max: 8 },
  { key: 'back', label: 'Back of length', min: 8, max: 10 },
  { key: 'short', label: 'Short', min: 10, max: Infinity },
]

export const classifyLine = (x) => LINES.find((l) => x >= l.min && x < l.max) || LINES[5]
export const classifyLength = (d) => LENGTHS.find((l) => d >= l.min && d < l.max) || LENGTHS[4]

// ---------- deterministic RNG (so demo data is identical on every load) ----------
export function mulberry32(seed) {
  let a = seed >>> 0
  return function () {
    a |= 0
    a = (a + 0x6d2b79f5) | 0
    let t = Math.imul(a ^ (a >>> 15), 1 | a)
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}
const gauss = (rng) => {
  const u = 1 - rng()
  const v = rng()
  return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * v)
}
const clamp = (v, lo = 0, hi = 1) => Math.min(hi, Math.max(lo, v))
const round = (v, p = 1) => Math.round(v * 10 ** p) / 10 ** p

const STYLE_BASE = {
  Fast: { speed: 131, sd: 3.6, release: 2.15, swing: 1.6 },
  Medium: { speed: 113, sd: 3.2, release: 2.05, swing: 2.2 },
  Spin: { speed: 84, sd: 2.4, release: 1.95, swing: 3.4 },
}

// ---------- the core simulated delivery ----------
export function simulateDelivery({ style = 'Fast', arm = 'Right-arm', skill = 0.5, number = 1, rng = Math.random }) {
  const base = STYLE_BASE[style] || STYLE_BASE.Fast
  const loose = rng() < 0.12 - skill * 0.07 // occasional bad ball
  // Aim: good length on/just outside off stump
  const sdD = (2.3 - skill * 1.0) * (loose ? 2.1 : 1)
  const sdX = (0.17 - skill * 0.06) * (loose ? 2 : 1)
  let d = clamp(6.9 + gauss(rng) * sdD + (loose ? (rng() < 0.5 ? 3 : -3) : 0), 0.3, 13.5)
  let x = clamp(0.14 + gauss(rng) * sdX, -0.6, 0.75)
  const speed = round(base.speed + skill * 5 + gauss(rng) * base.sd - (loose ? 3 : 0))
  const side = arm === 'Left-arm' ? -1 : 1
  const swing = round(clamp(gauss(rng) * base.swing + side * 0.6 * (style === 'Spin' ? 1.4 : 1), -6.5, 6.5))
  const releaseX = (arm === 'Left-arm' ? -0.28 : 0.28) + gauss(rng) * 0.04
  const releaseH = base.release + gauss(rng) * 0.05
  const confidence = Math.round(clamp(0.9 + gauss(rng) * 0.045 - (speed > 138 ? 0.04 : 0), 0.66, 0.985) * 100)
  return buildDelivery({ number, speed, swing, x: round(x, 3), d: round(d, 2), releaseX: round(releaseX, 3), releaseH: round(releaseH, 2), confidence, style })
}

// Turns raw measurements into a full delivery record with scores.
export function buildDelivery({ number, speed, swing, x, d, releaseX, releaseH, confidence, style = 'Fast' }) {
  const line = classifyLine(x)
  const length = classifyLength(d)
  const yb = PITCH_LENGTH - d // bounce point measured from bowler's stumps
  const yr = 1.22 // release roughly at the popping crease
  // lateral position at batter's stumps: continue the angle after bounce + seam deviation
  const angle = (x - releaseX) / (yb - yr)
  const seam = (swing / 100) * 0.9
  const xAtStumps = x + (angle + seam) * d
  const hAtStumps = d < 0.6 ? 0.05 : 0.12 + 0.105 * d + (style === 'Spin' ? 0.05 : 0)
  const hitsStumps = Math.abs(xAtStumps) < STUMP_HALF + 0.036 && hAtStumps < STUMP_HEIGHT

  // --- scoring (rule-based, transparent, simulated) ---
  const lenScore = { yorker: Math.abs(x) < 0.2 ? 0.95 : 0.6, full: 0.78, good: 1, back: 0.76, short: 0.38 }[length.key]
  const lineScore = { off: 1, outside: x < 0.3 ? 0.9 : 0.68, middle: 0.82, leg: 0.52, downleg: 0.22, wide: 0.18 }[line.key]
  const baseSpeed = (STYLE_BASE[style] || STYLE_BASE.Fast).speed
  const speedScore = clamp((speed - (baseSpeed - 10)) / 20)
  const swingScore = clamp(Math.abs(swing) / 3.5)
  const quality = Math.round(100 * clamp(0.38 * lenScore + 0.34 * lineScore + 0.16 * speedScore + 0.12 * swingScore))

  const corridor = ['off', 'outside'].includes(line.key) && x < 0.3
  let attack = 0.15
  if (['good', 'full'].includes(length.key) && corridor) attack = 1
  else if (length.key === 'yorker' && Math.abs(x) < 0.18) attack = 0.92
  else if (['good', 'full'].includes(length.key) && line.key === 'middle') attack = 0.72
  else if (length.key === 'back' && corridor) attack = 0.45
  const threat = Math.round(100 * clamp(0.5 * attack + 0.2 * speedScore + 0.18 * swingScore + (hitsStumps ? 0.12 : 0)))

  return {
    id: `d${number}-${Math.round(speed * 10)}-${Math.round(x * 1000)}`,
    number,
    source: 'simulated',
    speed,
    swing,
    pitch: { x, d },
    line: line.label,
    lineKey: line.key,
    length: length.label,
    lengthKey: length.key,
    release: { x: releaseX, h: releaseH },
    atStumps: { x: round(xAtStumps, 3), h: round(hAtStumps, 2) },
    hitsStumps,
    scores: { quality, threat, confidence },
  }
}

// ---------- trajectory sampling (used by charts and the live overlay) ----------
export function trajectory(del, steps = 40) {
  const yr = 1.22
  const yb = PITCH_LENGTH - del.pitch.d
  const pts = []
  for (let i = 0; i <= steps; i++) {
    const y = yr + ((PITCH_LENGTH - yr) * i) / steps
    let x, h
    if (y <= yb) {
      const s = (y - yr) / (yb - yr)
      const bend = (del.swing / 100) * 1.6 * s * (1 - s) // swing in the air
      x = del.release.x + (del.pitch.x - del.release.x) * s + bend
      h = del.release.h * (1 - Math.pow(s, 1.55))
    } else {
      const t = (y - yb) / (PITCH_LENGTH - yb)
      x = del.pitch.x + (del.atStumps.x - del.pitch.x) * t
      h = del.atStumps.h * Math.sin((Math.PI / 2) * t)
    }
    pts.push({ y: round(y, 2), x: round(x, 3), h: round(h, 3), bounced: y > yb })
  }
  // ensure exact bounce point is included
  pts.push({ y: round(yb, 2), x: del.pitch.x, h: 0, bounced: false, isBounce: true })
  return pts.sort((a, b) => a.y - b.y)
}

// ---------- rule-based feedback (labelled as sample feedback in the UI) ----------
export function deliveryFeedback(del) {
  const strengths = []
  const improvements = []
  const suggestions = []
  const { lengthKey: L, lineKey: N, speed, swing, scores } = del

  if (L === 'good') strengths.push('Landed in the good-length zone (6–8 m), forcing the batter into indecision about playing forward or back.')
  if (L === 'yorker' && Math.abs(del.pitch.x) < 0.2) strengths.push('Accurate yorker aimed at the base of the stumps — very hard to score from.')
  if (N === 'off' || (N === 'outside' && del.pitch.x < 0.3)) strengths.push('Line in the “corridor of uncertainty” on or just outside off stump, inviting an edge.')
  if (Math.abs(swing) >= 2) strengths.push(`Useful lateral movement of ${Math.abs(swing).toFixed(1)}° ${swing > 0 ? 'away from' : 'into'} a right-handed batter.`)
  if (del.hitsStumps) strengths.push('Projected path would go on to hit the stumps if missed.')
  if (scores.quality >= 80 && strengths.length === 0) strengths.push('Well-balanced delivery combining pace, line and length.')

  if (L === 'short') {
    improvements.push('Pitched short (10 m+ from the stumps); without a planned bouncer this gives the batter time to pull or cut.')
    suggestions.push('Move your target marker about 2–3 m fuller and focus on a consistent release point.')
  }
  if (L === 'back') {
    improvements.push('Slightly back of a length — the batter can comfortably defend off the back foot.')
    suggestions.push('Aim to hit the deck about 1 m fuller to bring the outside edge into play.')
  }
  if (L === 'full' && del.pitch.d < 4) {
    improvements.push('Overpitched — a half-volley that can be driven.')
    suggestions.push('Keep the wrist behind the ball and pull the length back towards 6–7 m.')
  }
  if (N === 'downleg' || N === 'leg') {
    improvements.push('Line drifted onto the pads/leg side, offering easy runs off the hips.')
    suggestions.push('Check your alignment at the crease: front foot and front arm should point at off stump.')
  }
  if (N === 'wide' || (N === 'outside' && del.pitch.x >= 0.3)) {
    improvements.push('Too wide outside off — the batter can leave it without risk.')
    suggestions.push('Bring the line in 10–20 cm so the batter is forced to play at the ball.')
  }
  if (Math.abs(swing) < 0.8) {
    improvements.push('Very little movement off the straight.')
    suggestions.push('Work on an upright seam position at release to generate more swing.')
  }
  if (suggestions.length === 0) suggestions.push('Repeat this action — record a few more deliveries to confirm the pattern is consistent.')

  const verdict = scores.quality >= 80 ? 'Excellent delivery' : scores.quality >= 65 ? 'Good delivery' : scores.quality >= 50 ? 'Average delivery' : 'Loose delivery'
  const lenPhrase = { yorker: 'a yorker length', full: 'a full length', good: 'a good length', back: 'a back-of-length', short: 'a short length' }[L]
  const linePhrase = { wide: 'a wide line outside off', outside: 'a line outside off stump', off: 'an off-stump line', middle: 'a middle-stump line', leg: 'a leg-stump line', downleg: 'a line down the leg side' }[N]
  const why =
    scores.quality >= 65
      ? `This ball scored well mainly because it combined ${lenPhrase} with ${linePhrase}${Math.abs(swing) >= 2 ? ', supported by good movement' : ''}.`
      : `This ball scored lower mainly because it combined ${lenPhrase} with ${linePhrase}${Math.abs(swing) < 0.8 ? ' and little movement' : ''}.`
  return { verdict, why, strengths, improvements: improvements.filter(Boolean), suggestions }
}

// ---------- aggregates ----------
const mean = (a) => (a.length ? a.reduce((s, v) => s + v, 0) / a.length : 0)
const sd = (a) => {
  if (a.length < 2) return 0
  const m = mean(a)
  return Math.sqrt(mean(a.map((v) => (v - m) ** 2)))
}

export function consistencyScore(deliveries) {
  if (deliveries.length < 3) return deliveries.length ? 70 : 0
  const sx = sd(deliveries.map((d) => d.pitch.x * 100)) // cm
  const sdist = sd(deliveries.map((d) => d.pitch.d))
  const ssp = sd(deliveries.map((d) => d.speed))
  return Math.round(clamp(100 - (sx * 0.85 + sdist * 7.5 + ssp * 1.4), 20, 99))
}

export function sessionStats(session) {
  const ds = session?.deliveries || []
  if (!ds.length) return { count: 0, avgSpeed: 0, maxSpeed: 0, avgQuality: 0, avgThreat: 0, consistency: 0, best: null, onTarget: 0 }
  const best = ds.reduce((b, d) => (d.scores.quality > b.scores.quality ? d : b), ds[0])
  const onTarget = ds.filter((d) => ['good', 'full', 'yorker'].includes(d.lengthKey) && ['off', 'outside', 'middle'].includes(d.lineKey)).length
  return {
    count: ds.length,
    avgSpeed: round(mean(ds.map((d) => d.speed))),
    maxSpeed: Math.max(...ds.map((d) => d.speed)),
    avgQuality: Math.round(mean(ds.map((d) => d.scores.quality))),
    avgThreat: Math.round(mean(ds.map((d) => d.scores.threat))),
    avgSwing: round(mean(ds.map((d) => Math.abs(d.swing)))),
    consistency: consistencyScore(ds),
    best,
    onTarget: Math.round((onTarget / ds.length) * 100),
  }
}

export function overallStats(sessions) {
  const all = sessions.flatMap((s) => s.deliveries)
  const st = sessionStats({ deliveries: all })
  return { ...st, sessions: sessions.length, deliveries: all.length, consistency: all.length ? Math.round(mean(sessions.map((s) => sessionStats(s).consistency))) : 0 }
}

// ---------- seeded demo sessions ----------
const VENUES = ['University Ground – Nets 2', 'University Ground – Centre pitch', 'Model Town Cricket Club', 'Indoor Academy – Lane 1', 'Gymkhana Nets']
const TYPES = ['Nets', 'Nets', 'Open pitch', 'Match simulation']
const FOCUS = ['Good-length consistency', 'Yorker practice', 'Outswing work', 'Pace building', 'Line to left-handers', 'Death-over plans']

export function generateDemoSessions(profile, count = 14, seed = 2026) {
  const rng = mulberry32(seed)
  const now = new Date()
  const sessions = []
  for (let i = 0; i < count; i++) {
    const daysAgo = Math.round((count - i) * 3.4 + rng() * 2)
    const date = new Date(now)
    date.setDate(now.getDate() - daysAgo)
    date.setHours(7 + Math.floor(rng() * 10), Math.floor(rng() * 4) * 15, 0, 0)
    const skill = clamp(0.22 + (i / count) * 0.5 + gauss(rng) * 0.06, 0.1, 0.9)
    const overs = 2 + Math.floor(rng() * 4)
    const deliveries = Array.from({ length: overs * 6 }, (_, k) => simulateDelivery({ style: profile.style, arm: profile.arm, skill, number: k + 1, rng }))
    sessions.push({
      id: `s${date.getTime().toString(36)}`,
      date: date.toISOString(),
      durationSec: overs * 6 * (55 + Math.floor(rng() * 25)),
      venue: VENUES[Math.floor(rng() * VENUES.length)],
      type: TYPES[Math.floor(rng() * TYPES.length)],
      focus: FOCUS[Math.floor(rng() * FOCUS.length)],
      source: 'simulated',
      deliveries,
    })
  }
  return sessions.reverse() // newest first
}

// ---------- formatting ----------
export const fmtDate = (iso, opts = { day: 'numeric', month: 'short', year: 'numeric' }) => new Date(iso).toLocaleDateString('en-GB', opts)
export const fmtTime = (iso) => new Date(iso).toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' })
export const fmtDuration = (sec) => {
  const m = Math.floor(sec / 60)
  const s = Math.floor(sec % 60)
  return m >= 60 ? `${Math.floor(m / 60)}h ${m % 60}m` : `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`
}
export const scoreTone = (v) => (v >= 75 ? 'accent' : v >= 55 ? 'warn' : 'danger')
