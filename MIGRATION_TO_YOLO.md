# Migration from Google ML Kit to YOLO

This document summarizes the changes made to replace Google ML Kit face detection with YOLO (YOLOv5/YOLOv8).

## Changes Made

### 1. Dependencies (`pubspec.yaml`)
- **Removed**: `google_mlkit_face_detection` and `google_mlkit_commons`
- **Added**: `flutter_vision: ^2.0.0` for YOLO support
- **Updated**: Assets to include `assets/models/` and `assets/labels.txt`

### 2. New Files Created

#### `lib/models/face_model.dart`
- Custom `Face` class to replace ML Kit's Face
- Custom `Point<T>` class for landmarks
- Custom `Rect` class for bounding boxes
- `FaceContourType` enum for compatibility

#### `lib/services/landmark_estimator.dart`
- `LandmarkEstimator` class that estimates facial landmarks from YOLO bounding boxes
- Uses standard facial proportions to estimate eye and mouth positions
- Generates 16 points for each eye and 9 points for lips (matching ML Kit format)

### 3. Modified Files

#### `lib/services/face_detector_service.dart`
- Complete rewrite to use `flutter_vision` instead of ML Kit
- Loads YOLO model from `assets/models/yolov8n-face.tflite`
- Processes camera frames with YOLO inference
- Converts YOLO detections to `Face` objects with estimated landmarks
- Added `initialize()` method to load YOLO model

#### `lib/services/drowsiness_logic.dart`
- Updated import to use custom `Face` model instead of ML Kit
- No changes to core logic (EAR/MAR calculations remain the same)

#### `lib/providers/drowsiness_provider.dart`
- Removed ML Kit import
- Added call to `_faceDetector.initialize()` in `initialize()` method

#### `android/app/build.gradle.kts`
- Added `packaging` block to prevent compression of TFLite files
- Note: If this doesn't work, you may need to add `aaptOptions` in Groovy syntax

### 4. Assets Structure
- Created `assets/models/` directory for YOLO model
- Created `assets/labels.txt` with "face" label
- Added `assets/models/README.md` with instructions for obtaining YOLO models

### 5. Documentation
- Updated `README.md` to reflect YOLO usage instead of ML Kit
- Added troubleshooting section for YOLO model setup

## Next Steps

1. **Obtain a YOLO Face Detection Model**:
   - Train or download a YOLOv5/YOLOv8 model for face detection
   - Export to TensorFlow Lite format (`.tflite`)
   - Place in `assets/models/yolov8n-face.tflite` (or update path in `face_detector_service.dart`)

2. **Update Model Configuration** (if needed):
   - Edit `lib/services/face_detector_service.dart`
   - Update `modelPath`, `labelsPath`, and `modelVersion` constants
   - Adjust `classId` if your model uses different class IDs

3. **Test the Application**:
   - Run `flutter pub get` to install dependencies
   - Ensure the YOLO model file is in place
   - Test face detection and drowsiness detection

## Important Notes

- **Landmark Estimation**: Since YOLO provides bounding boxes (not detailed landmarks), we estimate facial landmarks using standard facial proportions. This is less accurate than ML Kit's detailed contours but should work for basic EAR/MAR calculations.

- **Model Requirements**: The YOLO model should be:
  - Trained specifically for face detection (or have "face" as one of its classes)
  - Exported in TensorFlow Lite format
  - Optimized for mobile (quantized INT8 recommended)
  - Input size: 320x320 or 640x640 recommended

- **Performance**: YOLO models can be faster or slower than ML Kit depending on the model size and device. Consider using quantized models for better performance.

## Troubleshooting

- **Model not loading**: Check that the model path is correct and the file exists
- **No faces detected**: Verify the model is trained for face detection and labels.txt is correct
- **Poor accuracy**: Consider using a face-specific YOLO model or fine-tuning on your use case
- **Build errors**: Ensure Android Gradle Plugin supports the packaging configuration

