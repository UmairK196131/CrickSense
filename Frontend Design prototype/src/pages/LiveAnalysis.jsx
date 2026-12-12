import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { Camera, CameraOff, ChevronDown, CircleDot, Crosshair, Flag, Info, Lightbulb, Play, Ruler, ScanLine, Smartphone, Square, Sun, Timer, Zap } from 'lucide-react'
import { useApp } from '../context/AppContext'
import { Field, Modal, PageHeader, SimBadge, SimNotice, Toggle, cx } from '../components/ui'
import { PITCH_LENGTH, fmtDuration, sessionStats, simulateDelivery, trajectory } from '../utils/analysis'

// ---------------------------------------------------------------------------
// Live Analysis
// - Real: browser camera preview (getUserMedia) + camera selection.
// - Simulated: ball detection, tracking overlay and the resulting measurements.
//   No YOLO / ByteTrack model runs in this frontend.
// ---------------------------------------------------------------------------

const STATUS = {
  idle: { label: 'Idle', text: 'Start recording to begin', dot: 'bg-subtle' },
  searching: { label: 'Searching', text: 'Waiting for the bowler’s release…', dot: 'bg-info' },
  detected: { label: 'Ball detected', text: 'Ball found near release point', dot: 'bg-warn' },
  tracking: { label: 'Tracking', text: 'Following the ball down the pitch', dot: 'bg-accent' },
  analysed: { label: 'Delivery analysed', text: 'Measurements ready', dot: 'bg-accent' },
  paused: { label: 'Paused', text: 'Recording stopped', dot: 'bg-warn' },
}

// Simple pinhole projection for a phone placed ~3 m behind the bowler's stumps at 1.4 m height.
function makeProjector(W, H) {
  const f = H * 2
  const horizon = H * 0.15
  const camBack = 6
  const camH = 2
  return (x, y, h = 0) => {
    const Z = y + camBack
    return { x: W / 2 - (f * x) / Z, y: horizon + (f * (camH - h)) / Z, s: f / Z }
  }
}

function drawScene(ctx, W, H, P, demo, colors) {
  if (demo) {
    const sky = ctx.createLinearGradient(0, 0, 0, H * 0.16)
    sky.addColorStop(0, '#0c1410')
    sky.addColorStop(1, '#16261b')
    ctx.fillStyle = sky
    ctx.fillRect(0, 0, W, H)
    const grass = ctx.createLinearGradient(0, H * 0.15, 0, H)
    grass.addColorStop(0, '#1b3a24')
    grass.addColorStop(1, '#10261a')
    ctx.fillStyle = grass
    ctx.fillRect(0, H * 0.15, W, H * 0.85)
    // mown stripes
    for (let i = -8; i < 8; i++) {
      if (i % 2) continue
      const a = P(i * 2.2, -2.5)
      const b = P((i + 1) * 2.2, -2.5)
      const c = P((i + 1) * 2.2, 80)
      const d = P(i * 2.2, 80)
      ctx.fillStyle = 'rgba(255,255,255,0.025)'
      ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.lineTo(c.x, c.y); ctx.lineTo(d.x, d.y); ctx.fill()
    }
    // pitch strip
    const c1 = P(1.52, -1.5), c2 = P(-1.52, -1.5), c3 = P(-1.52, PITCH_LENGTH + 1.5), c4 = P(1.52, PITCH_LENGTH + 1.5)
    const strip = ctx.createLinearGradient(0, c3.y, 0, c1.y)
    strip.addColorStop(0, '#6b5f3e')
    strip.addColorStop(1, '#8a7a52')
    ctx.fillStyle = strip
    ctx.beginPath(); ctx.moveTo(c1.x, c1.y); ctx.lineTo(c2.x, c2.y); ctx.lineTo(c3.x, c3.y); ctx.lineTo(c4.x, c4.y); ctx.fill()
    // creases
    ctx.strokeStyle = 'rgba(240,236,220,.85)'
    ctx.lineWidth = Math.max(1, W / 700)
    ;[0, 1.22, PITCH_LENGTH - 1.22, PITCH_LENGTH].forEach((y) => {
      const a = P(-1.6, y), b = P(1.6, y)
      ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke()
    })
    // stumps at both ends
    ;[0, PITCH_LENGTH].forEach((y) => {
      ;[-0.1, 0, 0.1].forEach((x) => {
        const b = P(x, y, 0), t = P(x, y, 0.71)
        ctx.strokeStyle = '#f2ead2'
        ctx.lineWidth = Math.max(1.5, b.s * 0.035)
        ctx.beginPath(); ctx.moveTo(b.x, b.y); ctx.lineTo(t.x, t.y); ctx.stroke()
      })
    })
    // faint vignette
    const v = ctx.createRadialGradient(W / 2, H / 2, H * 0.2, W / 2, H / 2, W * 0.75)
    v.addColorStop(0, 'rgba(0,0,0,0)')
    v.addColorStop(1, 'rgba(0,0,0,.55)')
    ctx.fillStyle = v
    ctx.fillRect(0, 0, W, H)
  }
  // alignment guide (helps the user line up the real pitch)
  ctx.save()
  ctx.setLineDash([8, 8])
  ctx.strokeStyle = demo ? 'rgba(255,255,255,.12)' : colors.accent
  ctx.globalAlpha = demo ? 1 : 0.55
  ctx.lineWidth = 1.5
  const g1 = P(1.52, 0), g2 = P(-1.52, 0), g3 = P(-1.52, PITCH_LENGTH), g4 = P(1.52, PITCH_LENGTH)
  ctx.beginPath(); ctx.moveTo(g1.x, g1.y); ctx.lineTo(g2.x, g2.y); ctx.lineTo(g3.x, g3.y); ctx.lineTo(g4.x, g4.y); ctx.closePath(); ctx.stroke()
  ctx.restore()
}

function drawDelivery(ctx, W, P, anim, now, colors) {
  const { pts, start, delivery } = anim
  const tSearch = 500
  const tFlight = 1500
  const el = now - start
  if (el < tSearch) {
    // scanning line near release area
    const p = P(0, 1.2, 2.1)
    const y = p.y - 60 + ((el / tSearch) * 120)
    ctx.strokeStyle = colors.info
    ctx.globalAlpha = 0.6
    ctx.lineWidth = 2
    ctx.beginPath(); ctx.moveTo(p.x - 140, y); ctx.lineTo(p.x + 140, y); ctx.stroke()
    ctx.globalAlpha = 1
    return 'searching'
  }
  const flightT = Math.min(1, (el - tSearch) / tFlight)
  const idx = Math.floor(flightT * (pts.length - 1))
  const proj = pts.map((q) => P(q.x, q.y, q.h))
  const done = flightT >= 1

  // trail
  ctx.lineCap = 'round'
  for (let i = 1; i <= idx; i++) {
    const a = proj[i - 1], b = proj[i]
    ctx.strokeStyle = colors.accent
    ctx.globalAlpha = done ? 0.95 : 0.25 + 0.75 * (i / Math.max(1, idx))
    ctx.lineWidth = Math.max(2, b.s * 0.05)
    ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke()
  }
  ctx.globalAlpha = 1

  // bounce marker
  const bounceIdx = pts.findIndex((q) => q.isBounce)
  if (idx >= bounceIdx && bounceIdx > 0) {
    const b = P(delivery.pitch.x, PITCH_LENGTH - delivery.pitch.d, 0)
    ctx.strokeStyle = colors.accent
    ctx.lineWidth = 2
    ctx.beginPath(); ctx.ellipse(b.x, b.y, b.s * 0.22, b.s * 0.07, 0, 0, Math.PI * 2); ctx.stroke()
    ctx.fillStyle = colors.accent
    ctx.beginPath(); ctx.ellipse(b.x, b.y, b.s * 0.07, b.s * 0.025, 0, 0, Math.PI * 2); ctx.fill()
  }

  // ball + detection box
  const cur = proj[idx]
  const r = Math.max(3, cur.s * 0.036 * 1.4)
  if (!done) {
    ctx.fillStyle = '#d33b2c'
    ctx.beginPath(); ctx.arc(cur.x, cur.y, r, 0, Math.PI * 2); ctx.fill()
    ctx.strokeStyle = '#ffe9e3'; ctx.lineWidth = 1; ctx.beginPath(); ctx.arc(cur.x, cur.y, r * 0.7, -0.6, 0.6); ctx.stroke()
  }
  const box = Math.max(18, r * 4.2)
  const bx = cur.x - box / 2, by = cur.y - box / 2
  ctx.strokeStyle = colors.accent
  ctx.lineWidth = 2
  const k = box * 0.3
  ;[[bx, by, 1, 1], [bx + box, by, -1, 1], [bx, by + box, 1, -1], [bx + box, by + box, -1, -1]].forEach(([x, y, sx, sy]) => {
    ctx.beginPath(); ctx.moveTo(x + sx * k, y); ctx.lineTo(x, y); ctx.lineTo(x, y + sy * k); ctx.stroke()
  })
  const conf = (delivery.scores.confidence / 100).toFixed(2)
  const label = done ? `${delivery.speed} km/h · ${delivery.length}` : `ball ${conf} · SIM`
  ctx.font = `600 ${Math.max(11, W / 90)}px "JetBrains Mono", monospace`
  const tw = ctx.measureText(label).width
  ctx.fillStyle = colors.accent
  ctx.fillRect(bx, by - 20, tw + 12, 18)
  ctx.fillStyle = '#06140b'
  ctx.fillText(label, bx + 6, by - 7)
  if (done) return 'analysed'
  return flightT < 0.08 ? 'detected' : 'tracking'
}

export default function LiveAnalysis() {
  const { profile, settings, updateSettings, colors, addSession, toast } = useApp()
  const navigate = useNavigate()
  const videoRef = useRef(null)
  const canvasRef = useRef(null)
  const wrapRef = useRef(null)
  const streamRef = useRef(null)
  const animRef = useRef(null)
  const statusRef = useRef('idle')

  const [phase, setPhase] = useState('setup') // setup | recording | paused
  const [cameraOn, setCameraOn] = useState(false)
  const [cameraError, setCameraError] = useState('')
  const [devices, setDevices] = useState([])
  const [deviceId, setDeviceId] = useState('')
  const [deliveries, setDeliveries] = useState([])
  const [status, setStatus] = useState('idle')
  const [elapsed, setElapsed] = useState(0)
  const [startedAt, setStartedAt] = useState(null)
  const [showGuide, setShowGuide] = useState(true)
  const [endOpen, setEndOpen] = useState(false)
  const [meta, setMeta] = useState({ venue: 'University Ground – Nets 2', type: 'Nets', focus: 'Good-length consistency' })
  const deliveriesRef = useRef(deliveries)
  deliveriesRef.current = deliveries

  const cameraSupported = typeof navigator !== 'undefined' && !!navigator.mediaDevices?.getUserMedia

  // ---- camera ----
  const stopCamera = useCallback(() => {
    streamRef.current?.getTracks().forEach((t) => t.stop())
    streamRef.current = null
    if (videoRef.current) videoRef.current.srcObject = null
    setCameraOn(false)
  }, [])

  const startCamera = useCallback(
    async (id = deviceId) => {
      if (!cameraSupported) {
        setCameraError('Camera access is not supported in this browser. Running the demo scene instead.')
        return false
      }
      try {
        stopCamera()
        const stream = await navigator.mediaDevices.getUserMedia({
          video: id ? { deviceId: { exact: id }, width: { ideal: 1920 }, height: { ideal: 1080 } } : { facingMode: { ideal: 'environment' }, width: { ideal: 1920 }, height: { ideal: 1080 } },
          audio: false,
        })
        streamRef.current = stream
        if (videoRef.current) {
          videoRef.current.srcObject = stream
          await videoRef.current.play().catch(() => {})
        }
        setCameraOn(true)
        setCameraError('')
        const list = (await navigator.mediaDevices.enumerateDevices()).filter((d) => d.kind === 'videoinput')
        setDevices(list)
        const activeId = stream.getVideoTracks()[0]?.getSettings?.().deviceId
        if (activeId) setDeviceId(activeId)
        return true
      } catch (err) {
        setCameraError(err?.name === 'NotAllowedError' ? 'Camera permission was denied. Running the demo scene instead — you can allow access in your browser settings.' : 'No camera could be opened. Running the demo scene instead.')
        return false
      }
    },
    [cameraSupported, deviceId, stopCamera],
  )

  useEffect(() => () => stopCamera(), [stopCamera])

  // ---- timer ----
  useEffect(() => {
    if (phase !== 'recording') return
    const base = elapsed
    const t0 = Date.now()
    const id = setInterval(() => setElapsed(base + Math.floor((Date.now() - t0) / 1000)), 250)
    return () => clearInterval(id)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [phase])

  // ---- simulated delivery trigger ----
  const triggerDelivery = useCallback(() => {
    if (animRef.current && performance.now() - animRef.current.start < 2100) return
    const skill = 0.45 + Math.random() * 0.3
    const d = simulateDelivery({ style: profile.style, arm: profile.arm, skill, number: deliveriesRef.current.length + 1 })
    const pts = trajectory(d, 60)
    animRef.current = { delivery: d, pts, start: performance.now(), committed: false }
  }, [profile.style, profile.arm])

  useEffect(() => {
    if (phase !== 'recording' || !settings.autoDetect) return
    const first = setTimeout(triggerDelivery, 2200)
    const id = setInterval(triggerDelivery, 7000)
    return () => { clearTimeout(first); clearInterval(id) }
  }, [phase, settings.autoDetect, triggerDelivery])

  // ---- render loop ----
  useEffect(() => {
    let raf
    const canvas = canvasRef.current
    const ctx = canvas.getContext('2d')
    const resize = () => {
      const r = wrapRef.current.getBoundingClientRect()
      const dpr = Math.min(window.devicePixelRatio || 1, 2)
      canvas.width = r.width * dpr
      canvas.height = r.height * dpr
    }
    resize()
    const ro = new ResizeObserver(resize)
    ro.observe(wrapRef.current)
    const loop = () => {
      const W = canvas.width, H = canvas.height
      ctx.clearRect(0, 0, W, H)
      const P = makeProjector(W, H)
      drawScene(ctx, W, H, P, !cameraOn, colors)
      let st = phase === 'recording' ? 'searching' : phase === 'paused' ? 'paused' : 'idle'
      const a = animRef.current
      if (a) {
        const now = performance.now()
        const age = now - a.start
        if (age < 5200) {
          st = drawDelivery(ctx, W, P, a, now, colors) || st
          if (st === 'analysed' && !a.committed) {
            a.committed = true
            setDeliveries((ds) => [...ds, { ...a.delivery, number: ds.length + 1 }])
          }
          if (st === 'analysed' && age > 3400) st = phase === 'recording' ? 'searching' : st
        } else animRef.current = null
      }
      if (st !== statusRef.current) {
        statusRef.current = st
        setStatus(st)
      }
      raf = requestAnimationFrame(loop)
    }
    raf = requestAnimationFrame(loop)
    return () => { cancelAnimationFrame(raf); ro.disconnect() }
  }, [cameraOn, colors, phase])

  // ---- controls ----
  const startRecording = async () => {
    if (phase === 'setup') {
      setStartedAt(new Date().toISOString())
      setDeliveries([])
      setElapsed(0)
    }
    const ok = await startCamera()
    if (!ok) toast('Camera unavailable – using the demo scene with simulated deliveries.', 'info')
    setPhase('recording')
    setShowGuide(false)
  }
  const stopRecording = () => {
    setPhase('paused')
    stopCamera()
    toast('Recording stopped. Resume or end the session.', 'info')
  }
  const switchCamera = async (id) => {
    setDeviceId(id)
    if (phase === 'recording') await startCamera(id)
  }

  const endSession = () => {
    if (!deliveries.length) {
      stopCamera()
      setPhase('setup')
      setEndOpen(false)
      setElapsed(0)
      toast('Session discarded – no deliveries were recorded.', 'info')
      return
    }
    const session = {
      id: `s${Date.now().toString(36)}`,
      date: startedAt || new Date().toISOString(),
      durationSec: Math.max(elapsed, 1),
      ...meta,
      source: 'simulated',
      deliveries,
    }
    addSession(session)
    stopCamera()
    setEndOpen(false)
    toast(`Session saved with ${deliveries.length} deliveries.`)
    navigate(`/history/${session.id}`)
  }

  const last = deliveries[deliveries.length - 1]
  const st = STATUS[status] || STATUS.idle
  const liveStats = useMemo(() => sessionStats({ deliveries }), [deliveries])
  const overs = `${Math.floor(deliveries.length / 6)}.${deliveries.length % 6}`

  return (
    <div>
      <PageHeader
        eyebrow="Capture"
        title="Live bowling analysis"
        subtitle="Position your phone behind the bowler’s arm, start recording and bowl. Each detected delivery is added to this session."
        actions={<SimBadge text="Simulated detection" />}
      />
      <SimNotice>
        The camera preview is real (when your browser allows it). Ball detection, the tracking overlay and all measurements are <b>simulated</b> — the YOLO/ByteTrack model is not connected to this prototype.
      </SimNotice>

      <div className="grid gap-6 xl:grid-cols-[1fr_340px]">
        <div className="space-y-4">
          {/* status strip */}
          <div className="card flex flex-wrap items-center gap-x-6 gap-y-3 px-4 py-3">
            <div className="flex items-center gap-2">
              <span className="relative flex h-3 w-3">
                {phase === 'recording' && <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-danger opacity-70" />}
                <span className={cx('relative inline-flex h-3 w-3 rounded-full', phase === 'recording' ? 'bg-danger' : phase === 'paused' ? 'bg-warn' : 'bg-subtle')} />
              </span>
              <span className="text-sm font-semibold">{phase === 'recording' ? 'Recording' : phase === 'paused' ? 'Paused' : 'Ready'}</span>
            </div>
            <div className="flex items-center gap-2 text-sm"><Timer size={16} className="text-subtle" /><span className="num text-lg">{fmtDuration(elapsed)}</span></div>
            <div className="flex items-center gap-2 text-sm"><CircleDot size={16} className="text-subtle" /><span className="num text-lg">{deliveries.length}</span><span className="text-muted">deliveries · {overs} ov</span></div>
            <div className="ml-auto flex items-center gap-2 rounded-full border border-line bg-bg/50 px-3 py-1 text-xs">
              <span className={cx('h-2 w-2 rounded-full', st.dot, ['tracking', 'detected', 'searching'].includes(status) && 'animate-pulse')} />
              <span className="font-semibold">{st.label}</span>
            </div>
          </div>

          {/* viewport */}
          <div ref={wrapRef} className="relative aspect-video w-full overflow-hidden rounded-2xl border border-line bg-black">
            <video ref={videoRef} playsInline muted className={cx('absolute inset-0 h-full w-full object-cover', !cameraOn && 'hidden')} />
            <canvas ref={canvasRef} className="absolute inset-0 h-full w-full" />
            {/* HUD */}
            <div className="pointer-events-none absolute inset-x-0 top-0 flex items-start justify-between p-3 text-[11px] font-semibold sm:p-4">
              <div className="flex flex-col gap-1.5">
                {phase === 'recording' && <span className="flex items-center gap-1.5 rounded-md bg-danger px-2 py-1 text-white"><span className="h-1.5 w-1.5 rounded-full bg-white" /> REC {fmtDuration(elapsed)}</span>}
                <span className="rounded-md bg-black/55 px-2 py-1 text-white/80 backdrop-blur">{cameraOn ? 'Live camera' : 'Demo scene'}</span>
              </div>
              <span className="rounded-md border border-warn/40 bg-black/55 px-2 py-1 text-warn backdrop-blur">SIMULATED TRACKING</span>
            </div>
            {phase === 'setup' && (
              <div className="absolute inset-0 grid place-items-center bg-black/45 backdrop-blur-[2px]">
                <div className="px-6 text-center">
                  <span className="mx-auto grid h-16 w-16 place-items-center rounded-2xl bg-accent/15 text-accent"><Camera size={30} /></span>
                  <h3 className="mt-4 text-2xl font-semibold uppercase text-white">Ready when you are</h3>
                  <p className="mx-auto mt-1 max-w-sm text-sm text-white/70">Press Start Recording. Your browser will ask for camera permission.</p>
                  <button onClick={startRecording} className="btn-primary mt-5 px-6 py-3"><Play size={18} fill="currentColor" /> Start Recording</button>
                </div>
              </div>
            )}
            {last && (status === 'searching' || status === 'paused') && (
              <div className="pointer-events-none absolute bottom-3 left-3 rounded-xl border border-white/10 bg-black/60 px-3 py-2 text-white backdrop-blur animate-fade-in sm:bottom-4 sm:left-4">
                <div className="text-[10px] uppercase tracking-wider text-white/60">Last ball · #{last.number}</div>
                <div className="num text-2xl leading-tight">{last.speed} <span className="text-xs font-normal text-white/60">km/h</span></div>
                <div className="text-xs text-white/70">{last.length} · {last.line}</div>
              </div>
            )}
          </div>

          {cameraError && (
            <div className="flex items-start gap-2 rounded-xl border border-info/30 bg-info/10 px-4 py-3 text-sm text-info animate-fade-in">
              <CameraOff size={16} className="mt-0.5 shrink-0" /> {cameraError}
            </div>
          )}

          {/* controls */}
          <div className="card flex flex-col gap-3 p-4 md:flex-row md:items-center">
            <div className="flex flex-1 items-center gap-2">
              <Camera size={16} className="shrink-0 text-subtle" />
              <div className="relative w-full md:max-w-xs">
                <select value={deviceId} onChange={(e) => switchCamera(e.target.value)} disabled={!devices.length} className="input appearance-none py-2 pr-9" aria-label="Select camera">
                  {!devices.length && <option value="">{cameraSupported ? 'Default camera (allow access to list cameras)' : 'Camera not supported'}</option>}
                  {devices.map((d, i) => <option key={d.deviceId || i} value={d.deviceId}>{d.label || `Camera ${i + 1}`}</option>)}
                </select>
                <ChevronDown size={16} className="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 text-subtle" />
              </div>
            </div>
            <div className="grid grid-cols-2 gap-2 sm:flex sm:flex-wrap">
              {phase === 'recording' ? (
                <button onClick={stopRecording} className="btn-secondary"><Square size={14} fill="currentColor" className="text-danger" /> Stop Recording</button>
              ) : (
                <button onClick={startRecording} className="btn-primary"><Play size={16} fill="currentColor" /> {phase === 'paused' ? 'Resume' : 'Start Recording'}</button>
              )}
              <button onClick={triggerDelivery} disabled={phase !== 'recording'} className="btn-secondary" title="Simulate one delivery being detected"><Zap size={16} className="text-accent" /> Simulate delivery</button>
              <button onClick={() => setEndOpen(true)} disabled={phase === 'setup'} className="btn-danger col-span-2 sm:col-span-1"><Flag size={16} /> End Session</button>
            </div>
          </div>
          <div className="card px-4">
            <Toggle checked={settings.autoDetect} onChange={(v) => updateSettings({ autoDetect: v })} label="Auto-simulate deliveries" description="When on, a simulated delivery is generated about every 7 seconds while recording. Turn off to trigger each one manually." />
          </div>
        </div>

        {/* side panel */}
        <div className="space-y-4">
          <div className="card p-5">
            <div className="flex items-center justify-between">
              <h3 className="text-lg font-semibold uppercase">Ball detection</h3>
              <ScanLine size={18} className="text-accent" />
            </div>
            <div className="mt-4 space-y-2">
              {['searching', 'detected', 'tracking', 'analysed'].map((k) => {
                const order = ['searching', 'detected', 'tracking', 'analysed']
                const active = status === k
                const passed = order.indexOf(status) > order.indexOf(k)
                return (
                  <div key={k} className={cx('flex items-center gap-3 rounded-xl border px-3 py-2.5 text-sm transition', active ? 'border-accent/50 bg-accent/10' : 'border-line bg-bg/40', !active && !passed && 'opacity-60')}>
                    <span className={cx('h-2.5 w-2.5 rounded-full', active || passed ? STATUS[k].dot : 'bg-line', active && 'animate-pulse')} />
                    <div className="flex-1">
                      <div className="font-semibold">{STATUS[k].label}</div>
                      {active && <div className="text-xs text-muted">{STATUS[k].text}</div>}
                    </div>
                  </div>
                )
              })}
            </div>
          </div>

          <div className="card p-5">
            <div className="flex items-center justify-between">
              <h3 className="text-lg font-semibold uppercase">This session</h3>
              <span className="text-xs text-subtle">{overs} overs</span>
            </div>
            {deliveries.length ? (
              <>
                <div className="mt-3 grid grid-cols-3 gap-2 text-center">
                  {[['Avg km/h', liveStats.avgSpeed], ['Top km/h', liveStats.maxSpeed], ['Quality', liveStats.avgQuality]].map(([l, v]) => (
                    <div key={l} className="rounded-xl bg-bg/50 py-2.5"><div className="num text-2xl">{v}</div><div className="text-[10px] uppercase text-subtle">{l}</div></div>
                  ))}
                </div>
                <div className="mt-4 space-y-2">
                  {Array.from({ length: Math.ceil(deliveries.length / 6) }, (_, o) => (
                    <div key={o} className="flex items-center gap-2">
                      <span className="w-10 text-xs font-semibold text-subtle">Ov {o + 1}</span>
                      <div className="flex flex-1 gap-1.5">
                        {deliveries.slice(o * 6, o * 6 + 6).map((d) => (
                          <span key={d.number} title={`#${d.number}: ${d.speed} km/h, ${d.length}, ${d.line}`} className={cx('grid h-8 flex-1 place-items-center rounded-lg text-[11px] font-bold animate-fade-up', d.scores.quality >= 75 ? 'bg-accent text-accent-fg' : d.scores.quality >= 55 ? 'bg-warn/80 text-black' : 'bg-danger/80 text-white')}>
                            {Math.round(d.speed)}
                          </span>
                        ))}
                      </div>
                    </div>
                  ))}
                </div>
                <p className="mt-3 text-[11px] text-subtle">Chip colour = delivery quality. Full results open when you end the session.</p>
              </>
            ) : (
              <p className="mt-3 text-sm text-muted">No deliveries yet. {phase === 'recording' ? 'Bowl a delivery or press “Simulate delivery”.' : 'Start recording to begin.'}</p>
            )}
          </div>

          <div className="card overflow-hidden">
            <button onClick={() => setShowGuide((s) => !s)} className="flex w-full items-center justify-between p-5 text-left">
              <span className="flex items-center gap-2"><Info size={18} className="text-accent" /><span className="text-lg font-semibold uppercase">Camera positioning</span></span>
              <ChevronDown size={18} className={cx('text-subtle transition', showGuide && 'rotate-180')} />
            </button>
            {showGuide && (
              <ul className="space-y-3 px-5 pb-5 text-sm animate-fade-in">
                {[
                  [Smartphone, 'Landscape on a tripod', 'Place the phone 2–3 m behind the bowler’s stumps, about 1.2–1.5 m high.'],
                  [Crosshair, 'Line up the pitch', 'Match the dashed outline to the pitch so both sets of stumps are in frame.'],
                  [Ruler, 'Keep it still', 'Don’t move or zoom during the session — calibration depends on a fixed view.'],
                  [Sun, 'Good, even light', 'Avoid filming into the sun; use 60 fps if your phone supports it.'],
                  [Lightbulb, 'Clear background', 'Keep people out of the bowling lane to reduce false detections.'],
                ].map(([Icon, t, d]) => (
                  <li key={t} className="flex gap-3">
                    <span className="grid h-8 w-8 shrink-0 place-items-center rounded-lg bg-accent/10 text-accent"><Icon size={16} /></span>
                    <span><span className="block font-semibold">{t}</span><span className="text-muted">{d}</span></span>
                  </li>
                ))}
              </ul>
            )}
          </div>
        </div>
      </div>

      <Modal
        open={endOpen}
        onClose={() => setEndOpen(false)}
        title="End session"
        footer={
          <>
            <button className="btn-ghost" onClick={() => setEndOpen(false)}>Keep bowling</button>
            <button className="btn-primary" onClick={endSession}><Flag size={16} /> {deliveries.length ? 'Save & view results' : 'Discard session'}</button>
          </>
        }
      >
        {deliveries.length ? (
          <div className="space-y-4">
            <div className="grid grid-cols-3 gap-2 text-center">
              {[['Deliveries', deliveries.length], ['Avg km/h', liveStats.avgSpeed], ['Duration', fmtDuration(elapsed)]].map(([l, v]) => (
                <div key={l} className="rounded-xl bg-bg/60 py-3"><div className="num text-2xl">{v}</div><div className="text-[10px] uppercase text-subtle">{l}</div></div>
              ))}
            </div>
            <Field label="Venue"><input className="input" value={meta.venue} onChange={(e) => setMeta({ ...meta, venue: e.target.value })} /></Field>
            <div className="grid gap-4 sm:grid-cols-2">
              <Field label="Session type">
                <select className="input" value={meta.type} onChange={(e) => setMeta({ ...meta, type: e.target.value })}>
                  {['Nets', 'Open pitch', 'Match simulation'].map((t) => <option key={t}>{t}</option>)}
                </select>
              </Field>
              <Field label="Focus"><input className="input" value={meta.focus} onChange={(e) => setMeta({ ...meta, focus: e.target.value })} /></Field>
            </div>
            <p className="text-xs text-subtle">The session will be saved in this browser and marked as simulated.</p>
          </div>
        ) : (
          <p className="text-sm text-muted">No deliveries were recorded in this session, so there is nothing to save.</p>
        )}
      </Modal>
    </div>
  )
}
