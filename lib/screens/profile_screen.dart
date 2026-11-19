import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _shareMoodLogs = true;

  void _comingSoon(String what) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what is coming soon')));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0xFFD9D0F0),
                  child: Text('R',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark)),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rudro',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w600)),
                      Text('Your profile',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit profile',
                  onPressed: () => _comingSoon('Editing your profile'),
                  icon: const Icon(Icons.edit_outlined,
                      color: AppColors.primaryDark),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your care team',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const _IconBox(Icons.favorite_border),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Doctor', style: TextStyle(fontSize: 15)),
                            Text('Not connected yet',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      PrimaryButton(
                        label: 'Invite',
                        width: 90,
                        onPressed: () => _comingSoon('Inviting a doctor'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const _IconBox(Icons.shield_outlined),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Share mood logs',
                            style: TextStyle(fontSize: 15)),
                      ),
                      Switch(
                        value: _shareMoodLogs,
                        onChanged: (v) => setState(() => _shareMoodLogs = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              color: AppColors.dangerBg,
              borderColor: AppColors.dangerBg,
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Emergency contact',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.dangerText)),
                        Text('Reached if you trigger a crisis alert',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.dangerText)),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'Call emergency contact',
                    style: IconButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        fixedSize: const Size(48, 48)),
                    onPressed: () => _comingSoon('Calling your emergency contact'),
                    icon: const Icon(Icons.phone, color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingsRow(Icons.notifications_none, 'Notifications', '',
                      () => _comingSoon('Notifications')),
                  const Divider(height: 1, color: AppColors.border),
                  _SettingsRow(Icons.lock_outline, 'Privacy & data', '',
                      () => _comingSoon('Privacy & data')),
                  const Divider(height: 1, color: AppColors.border),
                  _SettingsRow(Icons.language, 'Language', 'English',
                      () => _comingSoon('Language settings')),
                  const Divider(height: 1, color: AppColors.border),
                  _SettingsRow(Icons.logout, 'Log out', '', () {
                    // Go back to the welcome screen and forget all other screens.
                    Navigator.pushNamedAndRemoveUntil(
                        context, '/', (route) => false);
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: AppColors.primaryDark),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow(this.icon, this.title, this.trailing, this.onTap);

  final IconData icon;
  final String title;
  final String trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: _IconBox(icon),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing.isNotEmpty)
            Text(trailing,
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
