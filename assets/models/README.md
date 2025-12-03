# YOLO Model Setup

The app requires a YOLOv8 face detection model in TensorFlow Lite format (`.tflite`).
Due to licensing and file size, the model is not included in the repository.

## How to get the model

### Option 1: Automated Script (Recommended)
We have provided a script to automatically download and convert the model.

1.  Ensure you have Python installed.
2.  Run the setup script from the project root:
    ```bash
    python3 scripts/setup_model.py
    ```
    This will:
    - Install `ultralytics` (if needed)
    - Download `yolov8n-face.pt`
    - Export it to `assets/models/yolov8n-face.tflite`

### Option 2: Manual Setup
1.  Download `yolov8n-face-lindevs.pt` from [lindevs/yolov8-face releases](https://github.com/lindevs/yolov8-face/releases).
2.  Install Ultralytics: `pip install ultralytics`
3.  Export the model:
    ```bash
    yolo export model=yolov8n-face-lindevs.pt format=tflite
    ```
4.  Rename the output file to `yolov8n-face.tflite`.
5.  Move it to this directory (`assets/models/`).
