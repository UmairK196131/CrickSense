# CrickSense – Frontend Prototype

**Analyze Every Delivery. Improve Every Spell.**

CrickSense is an AI-based cricket bowling analysis system (Final Year Project). This repository contains the
**frontend prototype**: a complete, responsive React application covering the full user journey, from starting a
bowling session to reviewing ball-by-ball analysis and long-term progress.

> **Important – prototype status.** The camera preview is real (browser `getUserMedia`), but ball detection,
> tracking, speed, line, length, swing, scores and feedback are **simulated** in the browser. The YOLO detection
> model, ByteTrack tracking, Python backend and database are **not** part of this frontend. Every simulated value is
> labelled in the UI ("Simulated data", "Prototype mode").

## Quick start

```bash
npm install
npm run dev          # http://localhost:5173
npm run build        # production build in dist/
npm run build:single # one self-contained HTML file in dist-single/ (easy to share)
```

Requires Node.js 18+. Camera access needs `https://` or `localhost`.

**Demo login:** `demo@cricksense.app` / `demo1234` (or click "Explore with demo account").

## Screens

| Area | What it does |
| --- | --- |
| Splash | Animated wordmark and tagline, then routes to login or dashboard |
| Login / Sign up / Forgot password | Validation, password strength meter, show/hide password, demo account |
| Dashboard | Welcome, profile summary, KPI cards, performance chart (speed / quality / consistency), latest pitch map, recent sessions, quick access to best ball |
| Live Analysis | Camera preview and camera selection, start/stop recording, timer, delivery counter, detection status, simulated ball tracking and trajectory overlay, positioning guide, end-session flow |
| Delivery Results | Speed, swing, line, length, pitch location, quality / wicket threat / confidence scores, side and top trajectory charts, pitch map, line-and-length grid, rule-based sample feedback. Arrow keys move between balls |
| Session History | Search, type / date / speed filters, sorting, CSV export, responsive table/cards |
| Session Detail | Ball-by-ball chart, pitch map, spread grid, deliveries table, HTML report, CSV, print, delete |
| Performance Reports | Progress radar, speed trend, quality and threat trend, consistency, two-session comparison, best-delivery stats, exports |
| Bowler Profile | Photo upload, details, career stats, edit with validation |
| Settings | Edit profile, change password, notifications, theme (Charcoal / Midnight / Daylight) and accent, reduce motion, camera permission check, data reset, logout |

## Project structure

```
src/
  App.jsx                 routes and auth guards (HashRouter)
  context/AppContext.jsx  auth, profile, sessions, settings, toasts (localStorage)
  data/themes.js          theme and accent tokens (CSS variables + chart colours)
  utils/analysis.js       pitch geometry, line/length classification, scoring,
                          trajectory sampling, SIMULATED delivery generator, aggregates
  utils/export.js         CSV and HTML report downloads
  components/ui/          design-system primitives (Card, StatCard, ScoreRing, Modal…)
  components/layout/      sidebar, mobile bottom nav, top bar
  components/viz/         PitchMap, TrajectoryCharts, LineLengthGrid
  pages/                  one file per screen (+ pages/auth)
```

## Connecting the real model later

The delivery record shape in `utils/analysis.js` is the integration point. When the backend is ready:

1. Replace `simulateDelivery()` / `triggerDelivery()` in `LiveAnalysis.jsx` with the frames → API → results flow.
2. Map the model output into `buildDelivery({ speed, swing, x, d, releaseX, releaseH, confidence })` and set
   `source: 'model'` instead of `'simulated'`.
3. Replace the localStorage calls in `AppContext.jsx` with API requests and real authentication.

## Tech

React 18, Vite 5, Tailwind CSS 3, React Router 6, Recharts 2, Lucide icons, Fontsource
(Barlow Condensed, Manrope, JetBrains Mono).
