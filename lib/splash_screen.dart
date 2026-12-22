
import 'dart:async';

import 'package:flutter/material.dart';

class BlinkVoiceSplashScreen extends StatefulWidget {
  final Widget next;

  const BlinkVoiceSplashScreen({
    super.key,
    required this.next,
  });

  @override
  State<BlinkVoiceSplashScreen> createState() =>
      _BlinkVoiceSplashScreenState();
}

class _BlinkVoiceSplashScreenState
    extends State<BlinkVoiceSplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => widget.next,
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SizedBox.expand(
        child: Image.asset(
          'assets/images/splash_screen.png',
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Text(
                'BlinkVoice',
                style: TextStyle(
                  color: Color(0xFF087F73),
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
