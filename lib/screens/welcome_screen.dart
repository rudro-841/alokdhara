import '../widgets/welcome_video.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/brand_header.dart';
import '../widgets/primary_button.dart';

/// First screen: logo, tagline, Log In and Sign Up buttons.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // Center + SingleChildScrollView = centered when there is room,
        // scrollable on small phones (so it never overflows).
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandHeader(media: WelcomeVideo()),
                const SizedBox(height: 48),
                PrimaryButton(
                  label: 'Log In',
                  width: 220,
                  onPressed: () => Navigator.pushNamed(context, '/login'),
                ),
                const SizedBox(height: 20),
                const Text('Not registered yet?',
                    style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: 'Sign Up',
                  width: 220,
                  outlined: true,
                  onPressed: () => Navigator.pushNamed(context, '/signup'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
