# CrickSense — Project Context & Requirements (context.md)

## 1. Project Identification
- **Project Title**: CrickSense — AI-Based Cricket Ball Tracking and Bowling Performance Analysis System
- **Institution**: Riphah International University, Faculty of Computing
- **Degree Program**: Bachelor of Science in Computer Science (BSCS) — Final Year Project (FYP)
- **Project Team**:
  - Nadeem Ullah (SAP ID: 56031) — Backend & Machine Learning Pipeline
  - Muhammad Umair (SAP ID: 55779) — Mobile Frontend & Machine Learning Pipeline
- **Supervisor**: Mr. Nadeem Khan (Lecturer)

---

## 2. Problem Statement & Motivation
Amateur, school, and university cricketers lack affordable access to objective, delivery-by-delivery bowling metrics. Professional tracking systems (such as Hawk-Eye) rely on synchronized multi-camera hardware costing thousands of dollars. Existing commercial mobile apps (e.g., Fulltrack AI, Matcha Sports, CleanBowled) either lock advanced features behind expensive subscriptions or merely present raw numbers (pitch maps, speeds) without explaining *why* a delivery was effective or *how* the bowler should adjust their technique.

**Core Need**: An accessible, single-camera smartphone solution that records bowling deliveries from a fixed tripod position, computes precise bowling telemetry, and delivers simple, personalized, plain-language AI coaching feedback.

---

## 3. Scope of the System

### In-Scope Deliverables (MVP & Core Capabilities):
1. **Single Camera Setup**: Standard smartphone camera on a tripod positioned behind the bowler or behind the stumps.
2. **Video Ingestion & Preprocessing**: Splitting delivery clips, handling frame rates (30–60 FPS), and frame normalization.
3. **Ball Detection**: Deep learning object detection (YOLOv8/YOLOv11 fine-tuned for cricket balls) identifying ball coordinates per frame.
4. **Ball Tracking**: Motion modeling using a Kalman Filter to predict ball trajectories and bridge occlusions or motion blur.
5. **Pitch Homography & Geometry**: Mapping pixel coordinates to standard pitch dimensions (20.12m / 22 yards) to determine:
   - Ball release point and speed (km/h and mph).
   - Pitch landing location (X, Y ground plane coordinates).
   - Line (Outside Off, Off Stump, Middle Stump, Leg Stump, Down Leg).
   - Length (Yorker, Full, Good Length, Short, Bouncer).
   - Deviation / Swing after bounce.
6. **AI Coaching & Consistency Feedback**:
   - Rule-based algorithmic classification against bowling discipline standards.
   - LLM generation layer converting metrics into natural language actionable feedback.
   - Session consistency score based on landing point clustering.
7. **FastAPI Backend**: Asynchronous job handling, database persistence for sessions and deliveries, and RESTful APIs.
8. **Flutter Mobile Application**:
   - Camera recording with alignment overlays and video gallery upload.
   - Delivery scorecard with speed badges and interactive 2D pitch map.
   - Annotated video playback with trajectory overlays.
   - Multi-delivery session history and consistency comparison.

### Explicitly Out of Scope:
- Web portal / browser interface (explicitly removed based on faculty feedback).
- Multi-camera 3D stereoscopic installations.
- Batting stroke biomechanics (project is strictly focused on bowling performance).
- Real-time live match broadcasting overlays.

---

## 4. Key Bowling Performance Metrics & Domain Rules

### Pitch Dimensions (ICC Standard)
- Total Pitch Length: 22 yards (20.12 meters) from stump to stump.
- Bowling Crease to Popping Crease: 4 feet (1.22 meters).
- Pitch Width: 10 feet (3.05 meters) total; central pitch surface: 8 feet (2.44 meters).
- Stumps Width: 9 inches (22.86 cm).

### Bowling Length Classifications (measured from batting stumps):
- **Yorker**: 0.0m to 2.0m from batting stumps.
- **Full**: 2.0m to 4.0m.
- **Good Length**: 4.0m to 6.5m (optimal target zone for seam/swing bowling).
- **Short of a Length**: 6.5m to 8.5m.
- **Bouncer**: > 8.5m.

### Bowling Line Classifications (Right-Hand Batsman reference):
- **Wide Outside Off**: > 0.75m outside off stump.
- **Outside Off**: 0.15m to 0.75m outside off stump (channel of uncertainty).
- **Stumps Line (Off/Middle/Leg)**: Between off stump and leg stump (-0.115m to +0.115m relative to center).
- **Down Leg / Wide Leg**: > 0.15m down leg side.

---

## 5. Stakeholders & User Personas
- **Amateur / University Bowlers**: Upload practice sessions to understand pace, line, length, and receive tips to fix erratic deliveries.
- **Cricket Coaches & Academy Trainers**: Monitor player progression over weeks, review pitch map groupings, and assign specific length drills.
- **Team Captains**: Evaluate bowler discipline and consistency across overs.
