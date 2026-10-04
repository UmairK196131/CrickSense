# CrickSense — Complete Development Guide & Roadmap

Welcome to **CrickSense**, an AI-powered Cricket Analytics System for your Final Year Project (FYP). This guide outlines the system architecture, recommended development sequence, technical milestones, and step-by-step instructions to take this project from conception to completion.

---

## 1. System Architecture Overview

```mermaid
graph TD
    A[Flutter Mobile App] -->|Upload Video / Request Analytics| B[FastAPI Backend]
    B -->|Task Queue / Video File| C[Python CV & YOLO Engine]
    C -->|Frame Analysis & Pose/Object Detection| D[YOLO Models & MediaPipe/OpenCV]
    D -->|Telemetry, Metrics, Annotated Frames| C
    C -->|JSON Metrics & Processed Video| B
    B -->|Save Results| E[(Database / Storage)]
    B -->|Stream Video & Analytics Data| A
```

| Layer | Technology | Primary Responsibilities |
| :--- | :--- | :--- |
| **Mobile Frontend** | Flutter (Dart) | Video recording/upload, report dashboard, interactive shot charts, slow-motion playback. |
| **Backend API** | FastAPI (Python) | Video ingestion, asynchronous background processing, REST endpoints, database management. |
| **CV & AI Engine** | OpenCV, Ultralytics YOLO, MediaPipe | Ball tracking, batsman/bowler pose analysis, shot classification, pitch heatmaps. |
| **Storage & Data** | SQLite / PostgreSQL + Local File Storage | Storing user profiles, match sessions, frame telemetry, and exported videos. |

---

## 2. Where to Start: Recommended Phased Roadmap

A common pitfall in AI-powered full-stack projects is starting with the mobile UI before the AI pipeline works. **Always build and validate the core Computer Vision model first.**

```mermaid
journey
    title Recommended Implementation Path
    section Phase 1
      Define Specific Scope & Metrics: 5: Developer
      Collect & Annotate Dataset: 4: Developer
    section Phase 2
      Build Python CV Prototype: 5: Developer
      Train & Benchmark YOLO Models: 4: Developer
    section Phase 3
      FastAPI Video Processing Pipeline: 4: Developer
      Asynchronous Job Handling: 3: Developer
    section Phase 4
      Flutter App UI & Video Upload: 4: Developer
      Dashboard & Visual Analytics: 4: Developer
    section Phase 5
      End-to-End Integration & Testing: 5: Developer
      FYP Report & Presentation: 5: Developer
```

---

## 3. Detailed Step-by-Step Implementation

### Phase 1: Problem Definition & Data Preparation

1. **Clarify the Core AI Feature Scope**:
   Choose 1–3 primary capabilities for your FYP scope:
   - **Batting Analysis**: Shot classification (Drive, Cut, Pull, Sweep) + stance & elbow angle analysis using MediaPipe Pose.
   - **Ball & Pitch Tracking**: Ball detection (YOLO) + trajectory tracking (Kalman Filter/ByteTrack) + bounce detection & pitch map.
   - **Bowling Action**: Run-up speed, release point, arm angle legality check.
2. **Collect & Structure Dataset (`Dataset/`)**:
   - Download or record high-definition cricket footage (side view, front view, net sessions).
   - Use tools like **Roboflow** or **CVAT** for bounding box annotations (batsman, bat, ball, stumps).
   - Organize into `train`, `val`, and `test` splits.

---

### Phase 2: AI & Computer Vision Development (`Python Computer Vision/` & `YOLO Models/`)

1. **Environment Setup**:
   Create a dedicated Python virtual environment for machine learning:
   ```powershell
   cd "c:\FYP\CrickSense\Python Computer Vision"
   python -m venv venv
   .\venv\Scripts\Activate.ps1
   pip install ultralytics opencv-python mediapipe numpy matplotlib
   ```
2. **Model Training / Fine-Tuning**:
   - Train YOLOv8 or YOLOv11 for cricket-specific objects (ball, bat, wickets).
   - Store model weights (`best.pt`) in `YOLO Models/`.
3. **Core Pipeline Script**:
   - Write a standalone script (`analyze_video.py`) that:
     1. Takes an input video file (`.mp4`).
     2. Runs frame-by-frame inference.
     3. Extracts key metrics (e.g., batsman backlift angle, contact point, ball speed estimate).
     4. Saves output video with visual overlays and outputs a `results.json`.

---

### Phase 3: Backend API Service (`FastAPI Backend/`)

1. **Environment Setup**:
   ```powershell
   cd "c:\FYP\CrickSense\FastAPI Backend"
   python -m venv venv
   .\venv\Scripts\Activate.ps1
   pip install fastapi uvicorn python-multipart pydantic sqlalchemy aiofiles
   ```
2. **Core Endpoints to Build**:
   - `POST /api/videos/upload`: Accepts video file, assigns a unique `session_id`, saves to disk.
   - `POST /api/analysis/start/{session_id}`: Triggers the CV pipeline in a background task (`BackgroundTasks` or Celery).
   - `GET /api/analysis/status/{session_id}`: Returns progress (`queued`, `processing`, `completed`, `failed`).
   - `GET /api/analysis/results/{session_id}`: Returns JSON metrics (angles, shot type, ball trajectory, speed).
   - `GET /api/videos/processed/{session_id}`: Streams the annotated video to the client.

---

### Phase 4: Flutter Mobile Application (`Flutter App/`)

1. **Initialize Project**:
   ```powershell
   cd "c:\FYP\CrickSense\Flutter App"
   flutter create . --org com.cricksense
   ```
2. **Key Dependencies to Add (`pubspec.yaml`)**:
   - `camera` / `image_picker`: For capturing or selecting video from gallery.
   - `dio`: For resilient file uploads with progress bar indicators.
   - `video_player` / `chewie`: For video playback and frame scrubber.
   - `fl_chart`: For graphical breakdown of shot accuracy, angles, and session history.
3. **Key Screens**:
   - **Home / Sessions Screen**: List of past analyzed sessions.
   - **Upload / Record Screen**: Camera preview or file picker with upload progress.
   - **Analysis Dashboard**:
     - Synchronized video player with play/pause and slow-motion (0.25x / 0.5x).
     - Scorecard: Shot type, technique rating, detected flaws, improvement tips.

---

### Phase 5: Testing & FYP Documentation (`Testing/` & `Documentation/`)

1. **Model Evaluation**:
   - Compute Precision, Recall, and mAP@50 for YOLO detectors.
   - Calculate inference latency (FPS) on CPU vs GPU.
2. **Automated Testing**:
   - Unit tests for geometry/angle calculations in `Testing/`.
   - API endpoint tests using `pytest` and `httpx`.
3. **FYP Deliverables**:
   - Chapter 1: Introduction, Problem Statement, Objectives
   - Chapter 2: Literature Review & Existing Solutions (Hawk-Eye, StanceBeam)
   - Chapter 3: Methodology (YOLO, Pose Estimation, Frame Sampling)
   - Chapter 4: System Design & Implementation Architecture
   - Chapter 5: Experimental Results, Precision/Recall, User Testing
   - Chapter 6: Conclusion, Limitations & Future Work

---

## 4. Suggested First Next Step

To make immediate progress today:
1. **Define your primary project feature**: Decide whether your initial prototype focuses on **Batting Shot Analysis** or **Ball Tracking/Pitch Map**.
2. **Create the Python CV environment** inside `Python Computer Vision/` and test OpenCV reading a sample cricket video clip.
