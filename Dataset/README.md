# CrickSense Datasets

This directory stores dataset configurations, compressed exports, and download instructions. Large extracted image splits (`train/`, `valid/`, `test/`) are excluded from Git via `.gitignore`.

## 1. Cricket Ball Detection (`Dataset/cricket_ball/`)
- **Source**: [Cricket Ball Dataset for YOLO (Kaggle — 1,778 images)](https://www.kaggle.com/datasets/kushagra3204/cricket-ball-dataset-for-yolo)
- **Class**: `0: cricketBall`
- **Config**: [`Dataset/cricket_ball/data.yaml`](cricket_ball/data.yaml)
- **Setup**:
  Download and extract the dataset so `Dataset/cricket_ball/train/images` and `Dataset/cricket_ball/valid/images` exist, or run the automated Colab/Kaggle notebook in `Python Computer Vision/training/CrickSense_Ball_Training_Colab.ipynb`.

## 2. Bat & Pad Detection (`Dataset/bat_and_pad/`)
- **Source**: Roboflow Workspace (`nadeem-ullah-ssj51/bat-and-pad-cmklb`, v1, 242 images, CC BY 4.0)
- **Classes**: `0: bat`, `1: pad`
- **Archive**: [`Bat_and_Pad.v1i.yolo26.zip`](bat_and_pad/Bat_and_Pad.v1i.yolo26.zip)
- **Trained Weights**: Saved in [`YOLO Models/bat_pad_yolo26s.pt`](../YOLO%20Models/bat_pad_yolo26s.pt)
- **Evaluated Test Metrics**: **96.9% mAP@50** | **92.0% Precision** | **97.7% Recall** | **94.7% F1** (see [`Documentation/model_metrics/`](../Documentation/model_metrics/)).
