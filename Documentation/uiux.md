# CrickSense — UI/UX Design Specification (uiux.md)

## 1. Design Philosophy & Aesthetic
CrickSense is designed with a **Pro-Sports Analytics Aesthetic**:
- **Theme**: Dark-mode primary UI with high contrast, crisp data visualizations, and cricket-authentic accent colors.
- **Tone**: Professional, encouraging, precise, and clutter-free.
- **Target Experience**: Bowlers should be able to view their delivery stats at a glance under outdoor daylight conditions or in the pavilion.

---

## 2. Design System & Tokens

### Color Palette
| Token | Hex Value | Role / Usage |
| :--- | :--- | :--- |
| `cs-bg-main` | `#0B0F19` | Main screen background (deep dark slate) |
| `cs-surface-card` | `#161E2E` | Elevated cards, list items, modal surfaces |
| `cs-surface-elevated`| `#232D42` | Inner containers, chip backgrounds, search bars |
| `cs-primary-green` | `#10B981` | Primary CTA, good length indicator, success states |
| `cs-cricket-red` | `#EF4444` | Cricket ball markers, bouncer zones, warnings |
| `cs-speed-gold` | `#F59E0B` | Speedometer badge, short pitch zone, highlights |
| `cs-text-primary` | `#F9FAFB` | Primary headings, metrics numbers |
| `cs-text-secondary`| `#9CA3AF` | Supporting labels, timestamps, units |
| `cs-border` | `#2D3748` | Card borders, pitch grid lines |

### Length Zone Color Tokens (on 2D Pitch Canvas)
- **Yorker (0.0m - 2.0m)**: `#6366F1` (Indigo, 20% opacity fill)
- **Full (2.0m - 4.0m)**: `#3B82F6` (Electric Blue, 20% opacity fill)
- **Good Length (4.0m - 6.5m)**: `#10B981` (Turf Emerald Green, 25% opacity fill — Highlighted Target Zone)
- **Short of a Length (6.5m - 8.5m)**: `#F59E0B` (Amber, 20% opacity fill)
- **Bouncer (> 8.5m)**: `#EF4444` (Crimson, 20% opacity fill)

### Typography
- **Primary Font Family**: `Inter` or `Outfit` (sans-serif)
- **Heading 1**: 28px, Bold, `#F9FAFB`
- **Heading 2**: 20px, Semi-Bold, `#F9FAFB`
- **Metric Big Value**: 36px, Extra-Bold, `#F9FAFB` (monospaced numbers)
- **Body Regular**: 14px, Regular, `#9CA3AF`
- **Badge / Chip**: 12px, Medium, Letter spacing +0.5px

---

## 3. Core Screens & Component Specifications

### Screen 1: Dashboard / Home Screen
- **Header**: User welcome, bowling arm/style badge (e.g. `Right-Arm Fast`), quick summary stats (Total Deliveries, Avg Pace, Consistency %).
- **Active Session Hero**: Current practice session card with "Resume Session" or "Start New Over".
- **Recent Sessions List**: Cards showing date, delivery count, top speed, and consistency score.
- **Floating Action Button (FAB)**: Prominent Emerald Green button: **"+ Record Delivery"**.

### Screen 2: Camera Capture & Viewfinder
- **Orientation**: Landscape or Portrait lock based on tripod mounting.
- **Alignment Guidelines Overlay**:
  - Semi-transparent stencil grid highlighting where to place the stumps and pitch boundary lines.
  - Camera leveling indicator (pitch/tilt sensor feedback: "Keep phone level").
- **Capture Controls**:
  - Big red Record button (auto-stop after 4 seconds of ball release or manual tap).
  - "Pick from Gallery" icon button for analyzing pre-recorded videos.
- **Upload Progress Modal**:
  - Radial progress bar: "Uploading video..." &rarr; "Detecting ball & tracking..." &rarr; "Synthesizing AI feedback...".

### Screen 3: Delivery Results & Performance Breakdown
- **Top Bar**: Delivery Index (e.g., `Over 2.4`), Delivery Status Pill (`Completed`).
- **Hero Metrics Row**:
  - **Release Speed Tile**: `126.8 km/h` (`78.8 mph`) in large bold text with pace badge.
  - **Line & Length Tags**: Chips displaying `Good Length` (Green) and `Outside Off` (Blue).
  - **Deviation**: `+2.4° Seam Inward`.
- **Interactive 2D Pitch Map Canvas (`PitchMapWidget`)**:
  - Top-down view of 22-yard pitch.
  - Stumps rendered at the batting crease.
  - Clear horizontal guidelines for length zones (Yorker, Full, Good, Short, Bouncer).
  - Glowing red ball marker showing exact bounce coordinate $(X, Y)$.
  - Tapping the marker displays a tooltip with exact measurements: `5.1m from stumps, 0.22m outside off`.
- **Synchronized Video Player**:
  - Video preview with drawn trajectory path of the delivery.
  - Play / Pause, 0.25x Slow-Motion button, 0.5x button, and scrub slider.
- **AI Coach Insight Card**:
  - Glassmorphic card with subtle emerald/indigo border glow.
  - Title: 🤖 **AI Coach Analysis**.
  - **Observation**: *"Great seam presentation. Delivery pitched on a good length (5.1m) outside off-stump."*
  - **Actionable Recommendation**: *"Maintain this release height. To trouble the batsman more, aim 10cm tighter to the fourth stump line."*

### Screen 4: Session Consistency & Pitch Heatmap
- **Combined Pitch Map**: Plots all 6 deliveries of an over (or entire session) on a single pitch map canvas.
- **Dispersion Ellipse**: Visual cluster circle indicating bowling discipline.
- **Performance Summary**:
  - Good Length Accuracy: `72%`
  - Speed Variance: `± 2.8 km/h`
  - Consistency Score: `84/100`

---

## 4. UI Component Library Requirements
1. `PitchMapCanvas`: CustomPainter capable of drawing:
   - Turf boundary lines and batting/bowling crease lines.
   - Off/Middle/Leg stumps (3 rectangular stumps + bails).
   - Zone labels (Good Length, Full, etc.).
   - Interactive bounce points (single delivery or cluster).
2. `MetricPill`: Compact chip component with configurable border color and label.
3. `VideoPlayerControls`: Responsive overlay with play/pause, scrub progress, and slow-mo rate buttons.
4. `AiCoachBanner`: Card component with Markdown text support for rich coaching feedback rendering.
