import 'dart:math';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart' as ml_kit;

/// Point class for facial landmarks (compatible with ML Kit's Point)
class Point<T extends num> {
  final T x;
  final T y;
  
  Point(this.x, this.y);
}

/// Custom Face model to replace ML Kit's Face class
/// This will be populated from ML Kit detection results
class Face {
  final Rect boundingBox;
  final Map<FaceContourType, List<Point<int>>> contours;

  Face({
    required this.boundingBox,
    required this.contours,
  });

  /// Factory constructor to create Face from ML Kit Face
  factory Face.fromMLKit(ml_kit.Face mlKitFace) {
    final Map<FaceContourType, List<Point<int>>> contours = {};

    // Map ML Kit contours to our internal structure
    for (final entry in mlKitFace.contours.entries) {
      final type = _mapContourType(entry.key);
      if (type != null && entry.value?.points != null) {
        contours[type] = entry.value!.points
            .map((p) => Point(p.x, p.y))
            .toList();
      }
    }

    return Face(
      boundingBox: Rect(
        left: mlKitFace.boundingBox.left,
        top: mlKitFace.boundingBox.top,
        right: mlKitFace.boundingBox.right,
        bottom: mlKitFace.boundingBox.bottom,
      ),
      contours: contours,
    );
  }

  static FaceContourType? _mapContourType(ml_kit.FaceContourType type) {
    switch (type) {
      case ml_kit.FaceContourType.leftEye:
        return FaceContourType.leftEye;
      case ml_kit.FaceContourType.rightEye:
        return FaceContourType.rightEye;
      case ml_kit.FaceContourType.upperLipBottom:
        return FaceContourType.upperLipBottom;
      case ml_kit.FaceContourType.lowerLipTop:
        return FaceContourType.lowerLipTop;
      default:
        return null;
    }
  }
}

/// Face contour types enum (for compatibility)
enum FaceContourType {
  leftEye,
  rightEye,
  upperLipBottom,
  lowerLipTop,
}

/// Rectangle class for bounding box
class Rect {
  final double left;
  final double top;
  final double right;
  final double bottom;
  final double width;
  final double height;

  Rect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  }) : width = right - left,
        height = bottom - top;

  double get centerX => (left + right) / 2;
  double get centerY => (top + bottom) / 2;
}
