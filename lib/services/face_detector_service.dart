import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart' as ml_kit;
import '../models/face_model.dart';

class FaceDetectorService {
  ml_kit.FaceDetector? _faceDetector;
  bool _isBusy = false;

  /// Initialize ML Kit Face Detector
  Future<void> initialize() async {
    final options = ml_kit.FaceDetectorOptions(
      enableContours: true,
      enableLandmarks: true,
      enableClassification: true,
      performanceMode: ml_kit.FaceDetectorMode.accurate,
    );
    _faceDetector = ml_kit.FaceDetector(options: options);
    debugPrint('ML Kit Face Detector initialized');
  }

  Future<void> dispose() async {
    await _faceDetector?.close();
    _faceDetector = null;
  }

  Future<List<Face>> processImage(CameraImage image, CameraDescription camera) async {
    if (_faceDetector == null || _isBusy) return [];
    _isBusy = true;

    try {
      final inputImage = _convertCameraImage(image, camera);
      if (inputImage == null) return [];

      final mlKitFaces = await _faceDetector!.processImage(inputImage);
      
      // Convert ML Kit faces to our internal Face model
      return mlKitFaces.map((f) => Face.fromMLKit(f)).toList();
    } catch (e) {
      debugPrint('Error processing face with ML Kit: $e');
      return [];
    } finally {
      _isBusy = false;
    }
  }

  ml_kit.InputImage? _convertCameraImage(CameraImage image, CameraDescription camera) {
    final imageRotation = ml_kit.InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    if (imageRotation == null) return null;

    // Only handle Android YUV_420_888 (35) for now, or fallback
    if (image.format.group == ImageFormatGroup.yuv420) {
      return _processYUV420(image, imageRotation);
    } else if (image.format.group == ImageFormatGroup.bgra8888) {
      // iOS usually
      return _processBGRA8888(image, imageRotation);
    }
    return null;
  }

  ml_kit.InputImage? _processBGRA8888(CameraImage image, ml_kit.InputImageRotation rotation) {
    final allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final inputImageData = ml_kit.InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation,
      format: ml_kit.InputImageFormat.bgra8888,
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return ml_kit.InputImage.fromBytes(bytes: bytes, metadata: inputImageData);
  }

  ml_kit.InputImage _processYUV420(CameraImage image, ml_kit.InputImageRotation rotation) {
    // Convert YUV420 to NV21 (expected by ML Kit on Android)
    final width = image.width;
    final height = image.height;
    
    final uvRowStride = image.planes[1].bytesPerRow;
    final uvPixelStride = image.planes[1].bytesPerPixel!;
    
    // Create NV21 buffer: Y + VU (interleaved)
    // Size: Y (w*h) + UV (w*h/2) = w*h*1.5
    final nv21Bytes = Uint8List(width * height + (width * height ~/ 2));
    
    // Copy Y plane
    final yPlane = image.planes[0];
    final yBuffer = yPlane.bytes;
    final yRowStride = yPlane.bytesPerRow;
    
    int index = 0;
    for (int y = 0; y < height; y++) {
      final int yOffset = y * yRowStride;
      for (int x = 0; x < width; x++) {
        nv21Bytes[index++] = yBuffer[yOffset + x];
      }
    }
    
    // Copy UV planes (V then U for NV21)
    final uBuffer = image.planes[1].bytes;
    final vBuffer = image.planes[2].bytes;
    
    for (int y = 0; y < height / 2; y++) {
      final int uvOffset = y * uvRowStride;
      for (int x = 0; x < width / 2; x++) {
        final int bufferIndex = uvOffset + (x * uvPixelStride);
        // V
        nv21Bytes[index++] = vBuffer[bufferIndex];
        // U
        nv21Bytes[index++] = uBuffer[bufferIndex];
      }
    }

    final inputImageData = ml_kit.InputImageMetadata(
      size: Size(width.toDouble(), height.toDouble()),
      rotation: rotation,
      format: ml_kit.InputImageFormat.nv21,
      bytesPerRow: width, // In NV21, bytes per row is width
    );

    return ml_kit.InputImage.fromBytes(bytes: nv21Bytes, metadata: inputImageData);
  }
}
