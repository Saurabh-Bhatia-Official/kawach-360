import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Lightweight, fast splash screen displayed briefly while local storage loads.
/// Keeps startup well within the PRD v2.0 (< 2s) target.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280, maxHeight: 280),
                child: Image.asset(
                  'assets/kawach_360_logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.shield_rounded,
                    size: 96,
                    color: AppTheme.primaryNavy,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const SizedBox(
                width: 140,
                child: LinearProgressIndicator(
                  minHeight: 3.5,
                  color: AppTheme.primaryNavy,
                  backgroundColor: Color(0xFFE2E8F0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
