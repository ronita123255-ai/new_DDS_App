import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BlinkingAlert extends StatefulWidget {
  const BlinkingAlert({super.key});

  @override
  State<BlinkingAlert> createState() => _BlinkingAlertState();
}

class _BlinkingAlertState extends State<BlinkingAlert> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.red.withOpacity(0.3),
      child: Center(
        child: FadeTransition(
          opacity: _controller,
          child: Text(
            "WAKE UP!",
            style: GoogleFonts.orbitron(
              fontSize: 60,
              fontWeight: FontWeight.bold,
              color: Colors.red,
              shadows: [
                const BoxShadow(
                  color: Colors.red,
                  blurRadius: 30,
                  spreadRadius: 10,
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
