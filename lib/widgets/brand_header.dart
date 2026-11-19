import 'package:flutter/material.dart';
import '../core/app_assets.dart';
import '../core/app_colors.dart';

/// Picture (or video) + app name + tagline.
/// Pass [media] to show something else (like the video) instead of the image.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.compact = false, this.media});

  /// compact = true makes everything a bit smaller (for the login screen).
  final bool compact;

  /// Optional replacement for the still image, e.g. the welcome video.
  final Widget? media;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        media ??
            Image.asset(
              AppAssets.illustration,
              height: compact ? 150 : 200,
              fit: BoxFit.contain,
              semanticLabel: 'Illustration of one person sheltering another '
                  'under an umbrella',
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.favorite_outline,
                size: compact ? 80 : 110,
                color: AppColors.softAccent,
              ),
            ),
        const SizedBox(height: 20),
        Text(
          'আলোকধারা',
          style: TextStyle(
              fontSize: compact ? 32 : 38, color: AppColors.primaryDark),
        ),
        const Text(
          'ALOKDHARA',
          style: TextStyle(
              fontSize: 16, letterSpacing: 1.5, color: AppColors.textMuted),
        ),
        const SizedBox(height: 20),
        const Text(
          'You are not alone',
          style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: AppColors.primary),
        ),
        const SizedBox(height: 4),
        const Text(
          'Your wellness companion is here',
          style: TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
      ],
    );
  }
}