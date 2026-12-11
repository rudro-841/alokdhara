import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/user_session.dart';
import 'primary_button.dart';

/// Slides up from the bottom when the user taps "Get help".
void showHelpSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.background,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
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
            // TODO: replace [NUMBER] with a real, verified emergency number,
            // and make the buttons start a phone call (needs url_launcher).
            PrimaryButton(
              label: 'Call emergency services [NUMBER]',
              icon: Icons.phone,
              color: AppColors.danger,
              onPressed: () {},
            ),
            const SizedBox(height: 12),
            if (userSession.hasEmergencyContact) ...[
              PrimaryButton(
                label: 'Call ${userSession.emergencyName}',
                icon: Icons.phone,
                onPressed: () {},
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'Number: ${userSession.emergencyPhone}',
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.textMuted),
                ),
              ),
            ] else
              PrimaryButton(
                label: 'Add an emergency contact',
                icon: Icons.person_add_alt,
                onPressed: () {
                  Navigator.pop(sheetContext);
                  Navigator.pushNamed(context, '/edit-profile');
                },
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
    ),
  );
}