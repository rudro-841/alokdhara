import 'package:flutter/material.dart';
import '../core/app_colors.dart';

/// The pill-shaped button used everywhere.
/// outlined = true gives the "second choice" look (border only).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.width = double.infinity,
    this.icon,
    this.color,
    this.textColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final double width;
  final IconData? icon;
  final Color? color; // overrides the purple, e.g. red for help buttons
  final Color? textColor; // overrides the white text color

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );

    if (outlined) {
      return SizedBox(
        width: width,
        height: 52,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            side: const BorderSide(color: AppColors.primary, width: 1.5),
            shape: const StadiumBorder(),
          ),
          child: content,
        ),
      );
    }
    return SizedBox(
      width: width,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? AppColors.primary,
          foregroundColor: textColor ?? Colors.white,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: content,
      ),
    );
  }
}
