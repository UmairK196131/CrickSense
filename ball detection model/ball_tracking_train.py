from ultralytics import YOLO

# Fine-tune the pretrained YOLOv8 small model on the cricket ball dataset
model = YOLO("yolov8s.pt")
results = model.train(data="data.yaml", epochs=100)
