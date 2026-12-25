import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/user_log_database.dart';
import '../core/user_session.dart';
import '../services/auth_service.dart';
import '../widgets/app_card.dart';
import '../widgets/help_sheet.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';
import 'backup_screen.dart';
import 'care_summary_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _db = UserLogDatabase.instance;

  void _openEditSection(EditProfileSection section) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(section: section),
      ),
    );
  }

  void _openBackup() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BackupScreen()),
      );

  void _openSummaries() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CareSummaryScreen()),
      );

  Future<void> _copyText(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$label copied')));
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Your data and profile are backed up to your account. '
          'You can log back in anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Log out',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await AuthService.instance.logout();
      userSession.clear(); // forget everything
      UserLogDatabase.instance.clear(); // also forget local logs
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not log out. Please try again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([userSession, _db]),
      builder: (context, _) {
        final badges = <String>[
          if (userSession.age.isNotEmpty) 'Age ${userSession.age}',
          if (userSession.pronouns != 'Prefer not to say') userSession.pronouns,
        ];

        final hasDoctor = userSession.doctorName.isNotEmpty;
        final emergencyNameLine = userSession.hasEmergencyContact
            ? [
                userSession.emergencyName,
                if (userSession.emergencyRelationship.isNotEmpty)
                  '(${userSession.emergencyRelationship})',
              ].join(' ')
            : 'Add someone you trust';

        final totalMindfulMinutes = _db.sessions
                .where((s) => s.seconds > 0)
                .fold<int>(0, (sum, s) => sum + s.seconds) ~/
            60;

        final backupSubtitle =
            _db.isCloudConnected ? 'Cloud sync active' : 'Local storage';

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------- Wavy Profile Header ----------
              WaveHeader(
                height: badges.isEmpty ? 162 : 190,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 28,
                            backgroundColor: userSession.avatarColor,
                            child: Text(
                              userSession.initial,
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userSession.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                userSession.email.isEmpty
                                    ? 'Your personal space'
                                    : userSession.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit profile details',
                          onPressed: () =>
                              _openEditSection(EditProfileSection.about),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white24,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                        ),
                      ],
                    ),
                    if (badges.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final b in badges)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                b,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ---------- Journey at a glance (no journals shown) ----------
                    Row(
                      children: [
                        _StatTile('${_db.streak}', 'Day streak'),
                        const SizedBox(width: 10),
                        _StatTile('${_db.moods.length}', 'Check-ins'),
                        const SizedBox(width: 10),
                        _StatTile('$totalMindfulMinutes', 'Mindful min'),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // ---------- Emergency contact ----------
                    AppCard(
                      color: AppColors.dangerBg,
                      borderColor: AppColors.dangerBg,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Emergency contact',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.dangerText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  emergencyNameLine,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.dangerText,
                                  ),
                                ),
                                if (userSession.hasEmergencyContact) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    userSession.emergencyPhone,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.dangerText,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (userSession.hasEmergencyContact) ...[
                            IconButton(
                              tooltip: 'Edit emergency contact',
                              onPressed: () => _openEditSection(
                                EditProfileSection.emergency,
                              ),
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: AppColors.dangerText,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Copy emergency number',
                              onPressed: () => _copyText(
                                userSession.emergencyPhone,
                                'Emergency number',
                              ),
                              icon: const Icon(
                                Icons.copy,
                                size: 19,
                                color: AppColors.dangerText,
                              ),
                            ),
                          ],
                          IconButton.filled(
                            tooltip: userSession.hasEmergencyContact
                                ? 'Open help options'
                                : 'Add emergency contact',
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.danger,
                              fixedSize: const Size(44, 44),
                            ),
                            onPressed: userSession.hasEmergencyContact
                                ? () => showHelpSheet(context)
                                : () => _openEditSection(
                                      EditProfileSection.emergency,
                                    ),
                            icon: Icon(
                              userSession.hasEmergencyContact
                                  ? Icons.phone
                                  : Icons.person_add_alt,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ---------- Your care team ----------
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Your care team',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _openEditSection(
                                  EditProfileSection.careTeam,
                                ),
                                child: Text(hasDoctor ? 'Edit' : 'Add'),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              const _IconBox(Icons.medical_services_outlined),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      hasDoctor
                                          ? userSession.doctorName
                                          : 'Doctor or therapist',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      hasDoctor
                                          ? (userSession
                                                  .doctorContact.isNotEmpty
                                              ? userSession.doctorContact
                                              : 'Connected in your profile')
                                          : 'Not added yet',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (hasDoctor) ...[
                                const SizedBox(width: 8),
                                PrimaryButton(
                                  label: 'Summary',
                                  width: 102,
                                  outlined: true,
                                  onPressed: _openSummaries,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(height: 1, color: AppColors.border),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const _IconBox(Icons.shield_outlined),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Share mood logs',
                                      style: TextStyle(fontSize: 15),
                                    ),
                                    Text(
                                      'You control what gets shared',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: userSession.shareMoodLogs,
                                onChanged: (v) {
                                  userSession.update(shareMoodLogs: v);
                                  userSession.saveToCloud().catchError(
                                    (Object e) {
                                      debugPrint(
                                        'Failed to save shareMoodLogs: $e',
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ---------- Personal preferences snapshot ----------
                    SizedBox(
                      width: double.infinity,
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'My comfort preferences',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _openEditSection(
                                    EditProfileSection.preferences,
                                  ),
                                  child: const Text('Edit'),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                const _IconBox(Icons.chat_bubble_outline),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Companion tone: ${userSession.tone}',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'What helps me',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (userSession.helpsMe.isEmpty)
                              const Text(
                                'Tap Edit to pick calming habits that help you.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                              )
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final item in userSession.helpsMe)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.lavender,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        item,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ---------- Settings & data ----------
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _SettingsRow(
                            icon: Icons.description_outlined,
                            title: 'Summary previews',
                            subtitle: 'Daily, weekly & monthly',
                            onTap: _openSummaries,
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          _SettingsRow(
                            icon: Icons.cloud_done_outlined,
                            title: 'Backup & data',
                            subtitle: backupSubtitle,
                            onTap: _openBackup,
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          _SettingsRow(
                            icon: Icons.notifications_none,
                            title: 'Daily reminder',
                            trailing: userSession.reminderOn
                                ? userSession.reminderTime.format(context)
                                : 'Off',
                            onTap: () => _openEditSection(
                              EditProfileSection.reminder,
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          _SettingsRow(
                            icon: Icons.language,
                            title: 'Language',
                            trailing: userSession.language,
                            onTap: () => _openEditSection(
                              EditProfileSection.language,
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          _SettingsRow(
                            icon: Icons.lock_outline,
                            title: 'Account & security',
                            subtitle: 'Change password, delete account',
                            onTap: () => _openEditSection(
                              EditProfileSection.account,
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          _SettingsRow(
                            icon: Icons.logout,
                            title: 'Log out',
                            danger: true,
                            onTap: _confirmLogout,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon, {this.danger = false});
  final IconData icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: danger ? AppColors.dangerBg : AppColors.lavender,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        size: 20,
        color: danger ? AppColors.danger : AppColors.primaryDark,
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle = '',
    this.trailing = '',
    this.danger = false,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String trailing;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: _IconBox(icon, danger: danger),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          color: danger ? AppColors.danger : AppColors.textDark,
          fontWeight: danger ? FontWeight.w500 : FontWeight.normal,
        ),
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing.isNotEmpty)
            Text(
              trailing,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          Icon(
            Icons.chevron_right,
            color: danger ? AppColors.danger : AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
