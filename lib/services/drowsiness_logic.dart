import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/face_model.dart';

class DrowsinessLogic {
  // Thresholds (will be updated by calibration)
  double earThreshold = 0.21;
  double marThreshold = 0.5;
  
  // Calibration state
  bool isCalibrating = false;
  List<double> _earHistory = [];
  List<double> _marHistory = [];
  DateTime? _calibrationStartTime;
  static const int calibrationDurationSeconds = 5;

  // Drowsiness state
  int _closedEyesFrames = 0;
  static const int drowsinessFramesThreshold = 15; // ~0.5s at 30fps
  bool isDrowsy = false;
  bool isYawning = false;
  
  // Metrics for UI
  double lastEAR = 0.0;
  double lastMAR = 0.0;

  /// Calculate Eye Aspect Ratio (EAR)
  /// EAR = (|p2-p6| + |p3-p5|) / (2 * |p1-p4|)
  double calculateEAR(List<Point<int>> eyePoints) {
    if (eyePoints.length < 6) return 0.0;

    // ML Kit Contour points for eye are usually 16 points.
    // We need to pick points that correspond to the 6-point model.
    // 0: left corner, 8: right corner (approx, need to verify indices)
    // For ML Kit FaceContourType.leftEye:
    // Point 0 is left corner, Point 8 is right corner.
    // Top points: 4, 12. Bottom points: 4, 12 (mirrored).
    // Let's use a simplified approach or standard indices if available.
    
    // Using Euclidean distance
    double dist(Point<int> p1, Point<int> p2) {
      return sqrt(pow(p1.x - p2.x, 2) + pow(p1.y - p2.y, 2));
    }

    // Indices for 6-point EAR from ML Kit's 16-point contour (approximate)
    // P1: 0 (Left corner)
    // P2: 4 (Top right) -> 12 in 16-point? 
    // Let's use: 
    // Vertical 1: Index 4 (top) vs Index 12 (bottom)
    // Vertical 2: Index 5 (top) vs Index 11 (bottom) - maybe better to average top/bottom
    
    // A common mapping for ML Kit (16 points):
    // Left-Right: 0 and 8
    // Top-Bottom pairs: (4, 12), (5, 11), (3, 13)
    
    double v1 = dist(eyePoints[4], eyePoints[12]);
    double v2 = dist(eyePoints[5], eyePoints[11]);
    double h = dist(eyePoints[0], eyePoints[8]);

    if (h == 0) return 0.0;
    return (v1 + v2) / (2.0 * h);
  }

  /// Calculate Mouth Aspect Ratio (MAR)
  double calculateMAR(List<Point<int>> upperLip, List<Point<int>> lowerLip) {
    if (upperLip.isEmpty || lowerLip.isEmpty) return 0.0;

    double dist(Point<int> p1, Point<int> p2) {
      return sqrt(pow(p1.x - p2.x, 2) + pow(p1.y - p2.y, 2));
    }

    // Vertical distance: Middle of upper lip to middle of lower lip
    // ML Kit contours:
    // UpperLipBottom: 9 points. Middle is index 4.
    // LowerLipTop: 9 points. Middle is index 4.
    
    // Horizontal: Mouth corners.
    // UpperLipBottom[0] is left corner, UpperLipBottom[8] is right corner.
    
    if (upperLip.length < 9 || lowerLip.length < 9) return 0.0;

    double v = dist(upperLip[4], lowerLip[4]);
    double h = dist(upperLip[0], upperLip[8]);

    if (h == 0) return 0.0;
    return v / h;
  }

  /// Process a face to update state
  void processFace(Face face) {
    final leftEye = face.contours[FaceContourType.leftEye];
    final rightEye = face.contours[FaceContourType.rightEye];
    final upperLip = face.contours[FaceContourType.upperLipBottom];
    final lowerLip = face.contours[FaceContourType.lowerLipTop];

    if (leftEye == null || rightEye == null || upperLip == null || lowerLip == null) {
      return;
    }

    double leftEAR = calculateEAR(leftEye);
    double rightEAR = calculateEAR(rightEye);
    double avgEAR = (leftEAR + rightEAR) / 2.0;

    double mar = calculateMAR(upperLip, lowerLip);
    
    lastEAR = avgEAR;
    lastMAR = mar;
    
    debugPrint('EAR: ${avgEAR.toStringAsFixed(3)} (Thresh: ${earThreshold.toStringAsFixed(3)}) | MAR: ${mar.toStringAsFixed(3)} | Drowsy: $isDrowsy');

    // Calibration
    if (isCalibrating) {
      _processCalibration(avgEAR, mar);
      return; // Don't alert during calibration
    }

    // Drowsiness Detection
    if (avgEAR < earThreshold) {
      _closedEyesFrames++;
      if (_closedEyesFrames >= drowsinessFramesThreshold) {
        isDrowsy = true;
      }
    } else {
      _closedEyesFrames = 0;
      isDrowsy = false;
    }

    // Yawn Detection
    if (mar > marThreshold) {
      isYawning = true;
    } else {
      isYawning = false;
    }
  }

  void startCalibration() {
    isCalibrating = true;
    _calibrationStartTime = DateTime.now();
    _earHistory.clear();
    _marHistory.clear();
  }

  void _processCalibration(double ear, double mar) {
    if (_calibrationStartTime == null) return;

    if (DateTime.now().difference(_calibrationStartTime!).inSeconds >= calibrationDurationSeconds) {
      _finishCalibration();
      return;
    }

    _earHistory.add(ear);
    _marHistory.add(mar);
  }

  void _finishCalibration() {
    isCalibrating = false;
    if (_earHistory.isEmpty) return;

    double avgEar = _earHistory.reduce((a, b) => a + b) / _earHistory.length;
    double avgMar = _marHistory.reduce((a, b) => a + b) / _marHistory.length;

    // Adaptive thresholds logic from Python
    // self.current_ear_threshold = max(0.15, min(avg_ear * 0.8, 0.35))
    earThreshold = max(0.15, min(avgEar * 0.8, 0.35));
    
    // self.current_mar_threshold = max(0.4, avg_mar + 0.3)
    marThreshold = max(0.4, avgMar + 0.3);
  }
  
  double get calibrationProgress {
    if (!isCalibrating || _calibrationStartTime == null) return 0.0;
    int elapsed = DateTime.now().difference(_calibrationStartTime!).inMilliseconds;
    return min(1.0, elapsed / (calibrationDurationSeconds * 1000));
  }
}
