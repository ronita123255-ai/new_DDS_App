# Drowsiness Detection App (Flutter)

This is a Flutter implementation of the Drowsiness Detection System. It uses YOLO (YOLOv5/YOLOv8) for face detection and implements EAR (Eye Aspect Ratio) and MAR (Mouth Aspect Ratio) algorithms to detect drowsiness and yawning.

## Prerequisites

- **Flutter SDK**: [Install Flutter](https://docs.flutter.dev/get-started/install)
- **Android Studio / VS Code**: With Flutter extensions.
- **Android Device**: Physical device recommended (emulator camera support is limited).

## Setup

1.  **Navigate to the project directory**:
    ```bash
    cd DDS_App-main
    ```

2.  **Install dependencies**:
    ```bash
    flutter pub get
    ```

3.  **Add YOLO Model**:
    - Place your YOLO face detection model (`.tflite` format) in `assets/models/`
    - Default expected filename: `yolov8n-face.tflite`
    - Update `assets/labels.txt` with your model's class labels (should contain "face")
    - See `assets/models/README.md` for detailed instructions on obtaining a YOLO model

4.  **Run the app**:
    ```bash
    flutter run
    ```

## Features

- **Real-time Face Detection**: Uses YOLO (YOLOv5/YOLOv8) for on-device, offline face detection.
- **Drowsiness Detection**: Monitors eye closure using EAR (Eye Aspect Ratio).
- **Yawn Detection**: Monitors mouth opening using MAR (Mouth Aspect Ratio).
- **Calibration**: Adaptive thresholds based on user's baseline measurements.
- **Cyberpunk UI**: Dark mode with neon accents.

## Run on Android Studio

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) and Android Studio, then run `flutter doctor` in a terminal to verify everything is configured.
2. Open Android Studio → **Open** → select the inner `DDS_App-main` folder that contains `pubspec.yaml`.
3. Let Android Studio run `flutter pub get` (or trigger it manually from the terminal view) so all Dart dependencies are downloaded.
4. Connect a physical Android device with USB debugging enabled or start an Android emulator, then select it from the device dropdown.
5. Click the green **Run** button (or run `flutter run` in the built-in terminal). Grant camera and microphone permissions on first launch so the detector can access the sensors.

## Troubleshooting

- **"Camera not initialized"**: Ensure you have granted camera permissions.
- **"No face detected"**: Ensure good lighting and face the camera directly.
- **"YOLO model not loaded"**: 
  - Ensure the YOLO model file is placed in `assets/models/` directory
  - Check that the model filename matches the path in `lib/services/face_detector_service.dart`
  - Verify `assets/labels.txt` contains the correct class labels
  - Ensure the model is in TensorFlow Lite (`.tflite`) format
- **Performance**: Release mode (`flutter run --release`) is significantly faster than debug mode.
- **Model Performance**: For better performance, use quantized (INT8) models and optimize input size (320x320 or 640x640).
