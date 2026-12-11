import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/user_session.dart';
import '../widgets/app_card.dart';
import '../widgets/help_sheet.dart';
import '../widgets/live_clock.dart';
import '../widgets/mood_selector.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int? _mood; // null = nothing selected yet

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _logMood() {
    final message = _mood == null
        ? 'Pick how you feel first'
        : 'Mood saved (demo only, no database yet)';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WaveHeader(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  // Redraws the name whenever userSession changes.
                  child: ListenableBuilder(
                    listenable: userSession,
                    builder: (context, _) => HeaderText(
                        small: _greeting(), big: userSession.displayName),
                  ),
                ),
                const LiveClock(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('How are you feeling?',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      MoodSelector(
                        selected: _mood,
                        onChanged: (i) => setState(() => _mood = i),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(label: "Log today's mood", onPressed: _logMood),
                const SizedBox(height: 22),
                const Text("Today's wellness",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: const [
                      _WellnessTile(Icons.air, 'Breathing exercise', '3 min'),
                      Divider(height: 1, color: AppColors.border),
                      _WellnessTile(Icons.spa_outlined, 'Meditation', '10 min'),
                      Divider(height: 1, color: AppColors.border),
                      _WellnessTile(Icons.menu_book_outlined, 'Journaling prompt', '5 min'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppCard(
                  color: AppColors.dangerBg,
                  borderColor: AppColors.dangerBg,
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Need help right now?',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.dangerText)),
                            SizedBox(height: 2),
                            Text('Alert your emergency contact',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.dangerText)),
                          ],
                        ),
                      ),
                      PrimaryButton(
                        label: 'Get help',
                        width: 110,
                        color: AppColors.danger,
                        onPressed: () => showHelpSheet(context),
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
  }
}

class _WellnessTile extends StatelessWidget {
  const _WellnessTile(this.icon, this.title, this.duration);

  final IconData icon;
  final String title;
  final String duration;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$title is coming soon')),
      ),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.lavender,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: AppColors.primaryDark),
      ),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(duration,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }
}