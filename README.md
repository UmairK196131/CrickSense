# CrickSense

**AI-Based Cricket Ball Tracking and Bowling Performance Analysis System**  
*Faculty of Computing — Riphah International University (BSCS Final Year Project)*

---

## 👥 Project Team & Supervision

| Role | Name | SAP ID | Responsibility |
| :--- | :--- | :--- | :--- |
| **Student** | Nadeem Ullah | 56031 | Backend Architecture & ML Pipeline |
| **Student** | Muhammad Umair | 55779 | Mobile Frontend & ML Pipeline |
| **Supervisor** | Mr. Nadeem Khan | Lecturer | Faculty Supervision & Evaluation |

---

## 📌 Project Overview

**CrickSense** is an accessible, single-camera smartphone-based bowling performance analysis system. Using a fixed smartphone camera mounted on a tripod behind the bowler or stumps, the system records bowling deliveries, performs automated ball detection and trajectory tracking, projects the ball path onto the pitch ground plane via homography, and extracts key bowling telemetry:
- **Ball Speed** (release speed in km/h and mph)
- **Pitch Landing Location** (interactive 2D pitch map)
- **Line & Length Classifications** (Yorker, Full, Good Length, Short, Bouncer; Off, Middle, Leg)
- **Post-Bounce Trajectory & Deviation**
- **AI Coaching Feedback** (actionable, plain-language technique explanations & drills)
- **Session Consistency Metrics** (pitch landing dispersion across overs)

---

## 📚 Project Documentation

Comprehensive engineering documentation has been established for Agile sprint execution:

- 📄 **[Project Context & Requirements (context.md)](Documentation/context.md)**: Full problem statement, scope boundaries, ICC pitch geometry, and domain rules.
- 🛠️ **[Technical Stack & Architecture (tech-stack.md)](Documentation/tech-stack.md)**: System architecture, Python CV & YOLO stack, FastAPI backend, Flutter app, database schemas, and REST API contracts.
- 🎨 **[UI/UX Design Specification (uiux.md)](Documentation/uiux.md)**: Pro-sports analytics dark design system, 2D pitch canvas, color palette, and screen designs.
- 🏃 **[Agile Sprints & Prompts (sprints.md)](Documentation/sprints.md)**: Phased sprint breakdown with complete, self-contained agent prompts for autonomous implementation.

---

## 📂 Repository Structure

```
CrickSense/
├── Dataset/                     # Cricket ball & bat/pad datasets and YAML configs
├── Documentation/               # Project proposals, context, tech-stack, uiux, sprints & model metrics
├── FastAPI Backend/             # FastAPI REST service & async video processing
├── Flutter App/                 # Flutter mobile client (Dart)
├── Python Computer Vision/      # Unified ball/bat/pad detection, impact analysis & YOLO training
├── Testing/                     # Automated unit and end-to-end test suites
└── YOLO Models/                 # Trained YOLO weights (.pt)
```
