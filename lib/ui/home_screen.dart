import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/drowsiness_provider.dart';
import 'blinking_alert.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DrowsinessProvider>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Consumer<DrowsinessProvider>(
        builder: (context, provider, child) {
          if (!provider.isInitialized || provider.cameraController == null) {
            return const Center(
              child: CircularProgressIndicator(
                color: Colors.cyanAccent,
              ),
            );
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              // Camera Preview
              CameraPreview(provider.cameraController!),
              
              // Overlay Gradient
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.6),
                      Colors.transparent,
                      Colors.black.withOpacity(0.6),
                    ],
                  ),
                ),
              ),

              // HUD UI
              SafeArea(
                child: Column(
                  children: [
                    // Top Bar: Status
                    _buildStatusHeader(provider),
                    
                    const Spacer(),
                    
                    // Center: Calibration Overlay
                    if (provider.isCalibrating)
                      _buildCalibrationOverlay(provider),
                      
                    const Spacer(),
                    
                    // Bottom Bar: Metrics
                    _buildMetricsPanel(provider),
                  ],
                ),
              ),
              
              // Alert Overlay
              if (provider.isDrowsy)
                const BlinkingAlert(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusHeader(DrowsinessProvider provider) {
    Color statusColor = provider.isDrowsy ? Colors.red : Colors.greenAccent;
    String statusText = provider.isDrowsy 
        ? "CRITICAL ALERT" 
        : (provider.isYawning ? "YAWNING DETECTED" : "SYSTEM ACTIVE");
    
    if (provider.isYawning && !provider.isDrowsy) statusColor = Colors.yellowAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: statusColor, width: 2)),
        color: Colors.black54,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "DDS v1.0",
            style: GoogleFonts.orbitron(color: Colors.cyanAccent, fontSize: 16),
          ),
          Text(
            statusText,
            style: GoogleFonts.orbitron(
              color: statusColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              shadows: [BoxShadow(color: statusColor, blurRadius: 10)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalibrationOverlay(DrowsinessProvider provider) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "CALIBRATING...",
            style: GoogleFonts.orbitron(
              color: Colors.cyanAccent,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 200,
            height: 200,
            child: CircularProgressIndicator(
              value: provider.calibrationProgress,
              strokeWidth: 10,
              color: Colors.cyanAccent,
              backgroundColor: Colors.grey[900],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "Keep head still and EYES OPEN",
            style: GoogleFonts.roboto(color: Colors.white70, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsPanel(DrowsinessProvider provider) {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.black87,
      child: Column(
        children: [
          _buildMetricRow("EAR", provider.currentEAR, provider.earThreshold, Colors.blueAccent),
          const SizedBox(height: 10),
          _buildMetricRow("MAR", provider.currentMAR, 0.5, Colors.orangeAccent), // Fixed MAR threshold for display
          const SizedBox(height: 20),
          if (!provider.isCalibrating)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent.withOpacity(0.2),
                  side: const BorderSide(color: Colors.cyanAccent),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: () => provider.startCalibration(),
                child: Text(
                  "RE-CALIBRATE",
                  style: GoogleFonts.orbitron(color: Colors.cyanAccent, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, double value, double threshold, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 50,
          child: Text(
            label,
            style: GoogleFonts.orbitron(color: color, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                value: value.clamp(0.0, 1.0),
                backgroundColor: Colors.grey[900],
                color: color,
                minHeight: 8,
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    value.toStringAsFixed(3),
                    style: GoogleFonts.robotoMono(color: Colors.white, fontSize: 12),
                  ),
                  Text(
                    "Thresh: ${threshold.toStringAsFixed(3)}",
                    style: GoogleFonts.robotoMono(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
