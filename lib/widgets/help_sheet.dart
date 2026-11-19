import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import 'primary_button.dart';

/// Slides up from the bottom when the user taps "Get help".
void showHelpSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('You are not alone',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text(
            'If you might hurt yourself or you are in danger, '
            'please reach out to someone right now.',
            style: TextStyle(fontSize: 15, height: 1.5),
          ),
          const SizedBox(height: 20),
          // TODO: replace the [PLACEHOLDERS] with real numbers and names,
          // and make the buttons start a phone call.
          PrimaryButton(
            label: 'Call emergency services [NUMBER]',
            icon: Icons.phone,
            color: AppColors.danger,
            onPressed: () {},
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Call [EMERGENCY CONTACT]',
            icon: Icons.phone,
            onPressed: () {},
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Call a helpline [NUMBER]',
            icon: Icons.phone,
            outlined: true,
            onPressed: () {},
          ),
        ],
      ),
    ),
  );
}
