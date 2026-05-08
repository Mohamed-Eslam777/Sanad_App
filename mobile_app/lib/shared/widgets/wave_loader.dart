import 'package:flutter/material.dart';
import 'dart:math' as math;

class WaveLoader extends StatefulWidget {
  const WaveLoader({super.key});

  @override
  State<WaveLoader> createState() => _WaveLoaderState();
}

class _WaveLoaderState extends State<WaveLoader> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(10, (index) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            // معادلة رياضية لترجمة الـ Keyframes والـ Animation Delay اللي في الـ CSS
            double t = _controller.value * 2 * math.pi;
            double delay = index * 0.3; 
            double scaleY = 1.0 + math.max(0.0, math.sin(t - delay)) * 1.32; 

            return Transform.scale(
              scaleX: 1.0,
              scaleY: scaleY,
              child: Container(
                width: 10,
                height: 20,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: Colors.teal, // 👈 اللون متعدل عشان يليق بالتطبيق
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}