import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/drowsiness_logic.dart';
import '../services/face_detector_service.dart';

class DrowsinessProvider extends ChangeNotifier {
  final DrowsinessLogic _logic = DrowsinessLogic();
  final FaceDetectorService _faceDetector = FaceDetectorService();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  
  CameraController? _cameraController;
  bool _isInitialized = false;
  
  // State
  bool get isInitialized => _isInitialized;
  CameraController? get cameraController => _cameraController;
  bool get isDrowsy => _logic.isDrowsy;
  bool get isYawning => _logic.isYawning;
  bool get isCalibrating => _logic.isCalibrating;
  double get calibrationProgress => _logic.calibrationProgress;
  double get earThreshold => _logic.earThreshold;
  
  // Metrics for UI
  double get currentEAR => _logic.lastEAR;
  double get currentMAR => _logic.lastMAR;

  Future<void> initialize() async {
    try {
      // Initialize YOLO model first
      await _faceDetector.initialize();
      
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      
      // Use front camera
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();
      _isInitialized = true;
      notifyListeners();

      _startImageStream(camera);
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  void _startImageStream(CameraDescription camera) {
    _cameraController?.startImageStream((image) async {
      final faces = await _faceDetector.processImage(image, camera);
      if (faces.isNotEmpty) {
        final face = faces.first;
        _logic.processFace(face);
        
        // Update metrics for UI (hacky access to private logic vars or just recalculate)
        // Ideally logic should expose these. Let's update logic to expose them or just trust the state.
        // For now, we just notify listeners.
        
        _checkAlerts();
        notifyListeners();
      }
    });
  }

  bool _isAlerting = false;

  void _checkAlerts() {
    if (_logic.isDrowsy) {
      if (!_isAlerting) {
        _startAlertLoop();
      }
    } else {
      _stopAlertLoop();
    }
  }

  void _startAlertLoop() async {
    _isAlerting = true;
    debugPrint("ALERT LOOP STARTED");

    // Configure TTS to wait for completion
    await _flutterTts.awaitSpeakCompletion(true);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setSpeechRate(0.5); // Slightly slower for clarity

    // Start playing alarm sound (looping)
    try {
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.setReleaseMode(ReleaseMode.loop); // Loop the alarm
      try {
        await _audioPlayer.play(AssetSource('sounds/emergency-alarm-69780.mp3'));
      } catch (e) {
        await _audioPlayer.play(AssetSource('sounds/alert.mp3'));
      }
    } catch (e) {
      debugPrint("Error playing sound: $e");
    }

    // TTS Loop
    while (_logic.isDrowsy && _isAlerting) {
      debugPrint("Speaking: Wake up!");
      await _flutterTts.speak("Wake up!");
      
      // 300ms gap as requested
      if (!_logic.isDrowsy || !_isAlerting) break;
      await Future.delayed(const Duration(milliseconds: 300));
    }

    _stopAlertLoop();
  }

  void _stopAlertLoop() async {
    if (!_isAlerting) return;
    _isAlerting = false;
    debugPrint("ALERT LOOP STOPPED");
    
    await _audioPlayer.stop();
    await _flutterTts.stop();
  }

  void startCalibration() {
    _logic.startCalibration();
    notifyListeners();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }
}
