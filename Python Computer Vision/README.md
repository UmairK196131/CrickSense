# CrickSense — Python Computer Vision Engine

Unified detection, video ingestion, and bat/pad impact analysis module for CrickSense.

## Setup

```powershell
cd "c:\FYP\CrickSense\Python Computer Vision"
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

## Model Weights (`YOLO Models/`)

| File | Classes | Status |
| :--- | :--- | :--- |
| `YOLO Models/bat_pad_yolo26s.pt` | `bat`, `pad` | Trained (96.9% mAP@50, 97.7% Recall) |
| `YOLO Models/ball_detector.pt` | `cricketBall` | Train via `training/train_ball_detector.py` or Colab notebook (falls back to COCO `sports ball` when absent) |

## Run Unified Video Detection CLI

```powershell
python "Python Computer Vision\detect_video.py" --source path\to\delivery.mp4 --save --json-out results.json
```

Options:
- `--source`: Path to `.mp4` video or webcam index (`0`)
- `--save`: Save annotated `.mp4` video with ball, bat, pad bounding boxes, trajectory trail, and impact HUD
- `--json-out`: Export structured per-frame detections and impact analysis (`pad_first`, `bat_first`, `no_impact`) to JSON
- `--show`: Display live OpenCV preview window (disabled by default for headless/server safety)

## Train the Cricket Ball Model

1. **Google Colab / Kaggle Free GPU (Recommended)**:
   Open `training/CrickSense_Ball_Training_Colab.ipynb`, run all cells, and copy the resulting `ball_detector.pt` into `YOLO Models/ball_detector.pt`.
2. **Local Training**:
   Extract `kushagra3204/cricket-ball-dataset-for-yolo` into `Dataset/cricket_ball/` and run:
   ```powershell
   python "Python Computer Vision\training\train_ball_detector.py" --epochs 100 --imgsz 960
   ```
