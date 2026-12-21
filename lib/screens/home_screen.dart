import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/user_log_database.dart';
import '../core/user_session.dart';
import '../wellness/wellness_module.dart';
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
  // The single shared log of moods, journals and sessions.
  final _db = UserLogDatabase.instance;
  final _noteController = TextEditingController();
  int? _mood; // null = nothing selected yet

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _logMood() {
    if (_mood == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pick how you feel first')));
      return;
    }
    _db.addMood(_mood!, note: _noteController.text.trim());
    FocusScope.of(context).unfocus();
    setState(() {
      _mood = null;
      _noteController.clear();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Mood saved')));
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
            // Everything below redraws whenever the log changes.
            child: ListenableBuilder(
              listenable: _db,
              builder: (context, _) {
                final latest = _db.latestMoodToday;
                final modules = WellnessModuleFactory.all;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ---- Today at a glance ----
                    Row(
                      children: [
                        _StatTile('${_db.streak}', 'Day streak'),
                        const SizedBox(width: 10),
                        _StatTile('${_db.moodsToday.length}', 'Check-ins today'),
                        const SizedBox(width: 10),
                        _StatTile('${_db.mindfulMinutesToday}', 'Mindful min'),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // ---- Mood check-in ----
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
                          const SizedBox(height: 12),
                          TextField(
                            controller: _noteController,
                            maxLines: 1,
                            decoration: InputDecoration(
                              hintText: 'Add a short note (optional)',
                              filled: true,
                              fillColor: AppColors.background,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(label: "Log today's mood", onPressed: _logMood),
                    if (latest != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Center(
                          child: Text(
                            'Last check-in today: '
                            '${UserLogDatabase.moodLabels[latest.mood]} at '
                            '${TimeOfDay.fromDateTime(latest.time).format(context)}',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textMuted),
                          ),
                        ),
                      ),
                    const SizedBox(height: 22),

                    // ---- Wellness modules (made by the factory) ----
                    const Text("Today's wellness",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (int i = 0; i < modules.length; i++) ...[
                            if (i > 0)
                              const Divider(height: 1, color: AppColors.border),
                            _WellnessTile(
                              module: modules[i],
                              done: _db.didModuleToday(modules[i].title),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ---- Help banner ----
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
                                        fontSize: 13,
                                        color: AppColors.dangerText)),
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
                );
              },
            ),
          ),
        ],
      ),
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
            Text(value,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _WellnessTile extends StatelessWidget {
  const _WellnessTile({required this.module, required this.done});

  final WellnessModule module;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => module.buildScreen()),
      ),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.lavender,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(module.icon, size: 20, color: AppColors.primaryDark),
      ),
      title: Text(module.title, style: const TextStyle(fontSize: 15)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(done ? 'Done today' : module.durationLabel,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          const SizedBox(width: 4),
          Icon(done ? Icons.check_circle : Icons.chevron_right,
              color: done ? AppColors.primary : AppColors.textMuted),
        ],
      ),
    );
  }
}
