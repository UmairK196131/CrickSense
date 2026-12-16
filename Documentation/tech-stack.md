# CrickSense — Technical Architecture & Stack Specification (tech-stack.md)

## 1. System Architecture Diagram

```
+-------------------------------------------------------------+
|                     Flutter Mobile App                      |
| (Camera Capture, Video Upload, Pitch Maps, Playback, Stats)  |
+-------------------------------------------------------------+
                              | HTTP/REST (Dio, Multipart)
                              v
+-------------------------------------------------------------+
|                 FastAPI Backend Service                     |
|  - Auth & Session Controllers                               |
|  - Asynchronous Video Ingestion Pipeline (BackgroundTasks)  |
|  - Telemetry & Results Aggregator                           |
+-------------------------------------------------------------+
          |                                  |
          | Persistent Storage               | Invokes Processing
          v                                  v
+------------------------+      +-------------------------------+
|    SQLite / Postgres   |      |   Computer Vision Pipeline    |
| - Users & Sessions     |      | - YOLOv8 Ball Detector        |
| - Delivery Telemetry   |      | - Kalman Filter Tracker       |
| - Coaching Feedback    |      | - Pitch Homography & Physics  |
+------------------------+      | - Heuristic & LLM Coach Layer |
                                +-------------------------------+
```

---

## 2. Technology Stack Breakdown

### A. Mobile Frontend (`Flutter App/`)
- **Framework**: Flutter 3.24+ / Dart 3.5+
- **State Management**: `flutter_riverpod` or `provider` for reactive state management.
- **Networking**: `dio` (with chunked multipart upload, upload progress callbacks, timeout configs).
- **Video & Media**:
  - `camera`: In-app camera preview with custom viewfinder pitch overlays.
  - `image_picker`: Select pre-recorded bowling delivery videos from gallery.
  - `video_player` & `chewie`: High-performance video player supporting 0.25x/0.5x slow-motion and scrub controls.
- **Data Visualization**:
  - `fl_chart`: For pace trends and bowling length distribution bar charts.
  - `CustomPainter`: Native Flutter 2D Pitch Canvas rendering wickets, crease lines, length zones, and delivery bounce dots.
- **Local Storage**: `shared_preferences` for user settings and cached session summaries.

### B. Backend API (`FastAPI Backend/`)
- **Runtime**: Python 3.10+
- **Web Framework**: FastAPI (asynchronous ASGI framework).
- **Server**: Uvicorn with Gunicorn process workers.
- **Task Management**: FastAPI `BackgroundTasks` for asynchronous delivery video processing without blocking HTTP request threads.
- **Database & ORM**:
  - Development: SQLite (zero-config, portable).
  - Production / Evaluation: PostgreSQL with SQLAlchemy ORM and Alembic migrations.
- **Validation**: Pydantic v2 schemas for strict input/output contract enforcement.
- **Containerization**: Docker & Dockerfile for uniform deployment across GPU/CPU servers.

### C. Computer Vision, AI & Physics (`Python Computer Vision/` & `YOLO Models/`)
- **Object Detection**:
  - Framework: Ultralytics YOLO (`YOLO26s` / `YOLOv8s`)
  - **Cricket Ball Detector** (`YOLO Models/ball_detector.pt`): Single-class detector (`cricketBall`) trained on Kaggle `kushagra3204/cricket-ball-dataset-for-yolo` at 960px resolution (with optional COCO `sports ball` fallback when custom weights are absent).
  - **Bat & Pad Detector** (`YOLO Models/bat_pad_yolo26s.pt`): Trained YOLO26s model (`bat`, `pad`) from Roboflow (`96.9% mAP@50`, `97.7% Recall`) integrated with spatial impact analysis (`pad_first` vs `bat_first` for LBW/edge detection).
- **Tracking & Trajectory Smoothing**:
  - OpenCV (`cv2`) for frame reading, conversion, and annotated video generation.
  - Kalman Filter (Constant acceleration & gravity motion model) using `filterpy` or `numpy` to interpolate missing frames caused by high-velocity motion blur.
- **Calibration & Homography**:
  - 4-point perspective transform (`cv2.getPerspectiveTransform` / `cv2.findHomography`).
  - Known real-world ground plane mapping: Stumps (X: 0, Y: 0) to Bowling Crease (X: 0, Y: 20.12m).
  - Calculation of 3D-to-2D velocity: $v = \frac{\Delta d}{\Delta t}$ in meters per second, converted to $km/h$ and $mph$.
- **AI Coaching & Natural Language Feedback**:
  - **Rule-Based Engine**: Analyzes consistency variance, deviation from Good Length (4.0m–6.5m), and line drift.
  - **LLM Synthesis**: Lightweight API wrapper (Google Gemini Flash / OpenAI / Local Ollama) using structured prompt templates to format findings into clear, empathetic, action-oriented coaching advice.

---

## 3. Database Schema Design

### Table: `users`
- `id` (INTEGER, PK): Unique user identifier.
- `full_name` (VARCHAR): User's name.
- `email` (VARCHAR, UNIQUE): User's email address.
- `bowling_arm` (VARCHAR): `right_arm` | `left_arm`.
- `bowling_style` (VARCHAR): `fast` | `medium` | `spin`.
- `created_at` (TIMESTAMP): Account creation timestamp.

### Table: `sessions`
- `id` (INTEGER, PK): Session identifier.
- `user_id` (INTEGER, FK -> `users.id`): Bowler performing the session.
- `title` (VARCHAR): e.g., "Net Session - Good Length Practice".
- `date` (DATE): Session date.
- `pitch_type` (VARCHAR): `turf` | `synthetic` | `cement`.
- `total_deliveries` (INTEGER): Count of deliveries analyzed.
- `avg_speed_kph` (FLOAT): Average release speed.
- `consistency_score` (FLOAT): 0–100% metric based on landing point dispersion.

### Table: `deliveries`
- `id` (INTEGER, PK): Delivery identifier.
- `session_id` (INTEGER, FK -> `sessions.id`): Parent session.
- `delivery_number` (INTEGER): Delivery index within session (e.g., 1, 2, 3).
- `raw_video_path` (VARCHAR): Path to uploaded video file.
- `annotated_video_path` (VARCHAR): Path to output video with trajectory line overlay.
- `status` (VARCHAR): `queued` | `processing` | `completed` | `failed`.
- `release_speed_kph` (FLOAT): Ball speed at release.
- `release_speed_mph` (FLOAT): Ball speed in mph.
- `pitch_x` (FLOAT): Lateral landing position relative to middle stump (meters).
- `pitch_y` (FLOAT): Distance of bounce point from batting stumps (meters).
- `line_classification` (VARCHAR): `outside_off` | `off_stump` | `middle_stump` | `leg_stump` | `down_leg`.
- `length_classification` (VARCHAR): `yorker` | `full` | `good_length` | `short` | `bouncer`.
- `swing_deviation_deg` (FLOAT): Trajectory angular change post-bounce in degrees.
- `created_at` (TIMESTAMP): Processing timestamp.

### Table: `telemetry_points`
- `id` (INTEGER, PK)
- `delivery_id` (INTEGER, FK -> `deliveries.id`)
- `frame_index` (INTEGER): Video frame number.
- `timestamp_sec` (FLOAT): Time offset in video.
- `pixel_x` (INTEGER): 2D screen coordinate X.
- `pixel_y` (INTEGER): 2D screen coordinate Y.
- `ground_x` (FLOAT): Real-world pitch coordinate X (meters).
- `ground_y` (FLOAT): Real-world pitch coordinate Y (meters).
- `confidence` (FLOAT): YOLO detection confidence.

### Table: `ai_feedback`
- `id` (INTEGER, PK)
- `delivery_id` (INTEGER, FK -> `deliveries.id`)
- `rule_findings` (JSON): Structured rules triggered (e.g., `["overpitched", "drifting_down_leg"]`).
- `coaching_tip` (TEXT): Natural language explanation of delivery outcome.
- `drill_recommendation` (TEXT): Specific drill to correct the detected error.

---

## 4. API Endpoints Specification

| Method | Route | Description |
| :--- | :--- | :--- |
| `POST` | `/api/v1/sessions` | Create a new bowling session |
| `GET` | `/api/v1/sessions/{id}` | Get session details, summary statistics & deliveries list |
| `POST` | `/api/v1/sessions/{id}/deliveries/upload` | Upload `.mp4` video for a delivery; triggers CV background task |
| `GET` | `/api/v1/deliveries/{id}/status` | Check processing status (`queued`, `processing`, `completed`) |
| `GET` | `/api/v1/deliveries/{id}/results` | Get speed, pitch location, line, length, trajectory & AI feedback |
| `GET` | `/api/v1/deliveries/{id}/video` | Stream raw or annotated delivery video |
| `GET` | `/api/v1/sessions/{id}/heatmap` | Get clustered pitch landing coordinates for entire session |

---

## 5. Repository Directory Layout

```
CrickSense/
├── Dataset/                     # Dataset splits, annotation configs & scripts
├── Documentation/               # Architecture, context, uiux, tech-stack & sprints
├── FastAPI Backend/             # FastAPI API service & background workers
│   ├── app/
│   │   ├── api/                 # Endpoint routers (sessions, deliveries, feedback)
│   │   ├── core/                # Config, logging, security
│   │   ├── db/                  # SQLAlchemy models & database session
│   │   ├── schemas/             # Pydantic validation schemas
│   │   └── services/            # Bridge services calling CV pipeline
│   ├── main.py                  # FastAPI application entrypoint
│   └── requirements.txt
├── Flutter App/                 # Flutter mobile client
│   ├── lib/
│   │   ├── core/                # Constants, themes, network client (Dio)
│   │   ├── models/              # Dart models matching Pydantic schemas
│   │   ├── screens/             # Home, Camera, Results, Session Details
│   │   └── widgets/             # PitchMapPainter, SpeedBadge, VideoPlayerWidget
│   └── pubspec.yaml
├── Python Computer Vision/      # Standalone CV & AI Engine
│   ├── src/
│   │   ├── schemas.py           # Typed detection, impact & telemetry schemas
│   │   ├── video_reader.py      # OpenCV video frame & timestamp ingestion
│   │   ├── detector.py          # Unified ball + bat/pad YOLO detectors & ImpactAnalyzer
│   │   ├── tracker.py           # Kalman filter ball tracking & interpolation
│   │   ├── calibrator.py        # Pitch homography & coordinate transform
│   │   ├── metrics.py           # Speed, line, length & swing calculation
│   │   └── coach.py             # Rule-based heuristics & LLM feedback generator
│   ├── training/                # Ball detector training script & Colab GPU notebook
│   ├── detect_video.py          # CLI entrypoint for unified ball/bat/pad video detection
│   ├── pipeline.py              # CLI entrypoint: video in -> metrics & video out
│   └── requirements.txt
├── Testing/                     # Integration tests & accuracy benchmark tests
└── YOLO Models/                 # Pretrained and fine-tuned YOLO weights (.pt)
```
