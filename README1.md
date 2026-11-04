# CrickSense

AI-based cricket ball tracking and bowling performance analysis system
(final year project, Riphah International University).

This repository currently covers the **ball detection model**: dataset
configuration and YOLOv8 training. Trajectory, speed, swing, spin and
DRS-style LBW review will be added as the project progresses.

## Setup

```bash
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
```

## Dataset

Cricket ball images in YOLOv8 format (1778 annotated images):
https://www.kaggle.com/datasets/kushagra3204/cricket-ball-dataset-for-yolo

Download it and extract it into a folder named `cricket_ball_data/` in the
project root, so that it contains `train/images` and `valid/images`.
The dataset is not stored in this repository because of its size.

## Train the model

```bash
python ball_tracking_train.py
```

The trained weights are saved to `runs/detect/trainX/weights/best.pt`.
Using a GPU is strongly recommended for 100 epochs.

## Acknowledgements

The dataset and the baseline YOLOv8 ball-detection approach come from
[kushagra3204/Cricket-Ball-Trajectory-Prediction](https://github.com/kushagra3204/Cricket-Ball-Trajectory-Prediction).
