import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/date_helpers.dart';
import '../core/user_log_database.dart';
import '../core/week_summary.dart';
import '../widgets/app_card.dart';
import '../widgets/mood_trend_chart.dart';
import '../widgets/primary_button.dart';
import 'backup_screen.dart';
import 'care_summary_screen.dart';

/// The "Insights" tab of the Calendar: mood trend, weekly goals, and the
/// weekly summary the user can share with their care team.
/// It reads the same UserLogDatabase as Home and the Calendar.
class InsightsView extends StatefulWidget {
  const InsightsView({super.key, required this.today});

  /// The date the Calendar currently considers "today".
  final DateTime today;

  @override
  State<InsightsView> createState() => _InsightsViewState();
}

class _InsightsViewState extends State<InsightsView> {
  final _db = UserLogDatabase.instance;
  int _range = 7; // 7 or 30 days

  void _openGoals() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _GoalsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _db,
      builder: (context, _) {
        final today = widget.today;
        final days = [for (int i = _range - 1; i >= 0; i--) addDays(today, -i)];
        final values = days.map(_db.moodAverageOn).toList();
        final loggedDays = values.whereType<double>().length;
        final moods = _db.moodsInRange(days.first, _range);
        final average = moods.isEmpty
            ? null
            : moods.fold<int>(0, (sum, m) => sum + m.mood) / moods.length;

        // Weekly goals count Monday to Sunday of the current week.
        final weekStart = mondayOf(today);
        final checkInDays = _db.checkInDaysInRange(weekStart, 7);
        final sessions = _db.sessionsInRange(weekStart, 7);
        final journals = _db.journalsInRange(weekStart, 7);

        final trendSummary = loggedDays < 3
            ? 'Log at least 3 days to see a trend. So far: $loggedDays of '
                '$_range days.'
            : 'Average mood: ${UserLogDatabase.moodLabels[average!.round()]}. '
                'Logged on $loggedDays of $_range days.';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------- Mood trend ----------
            SizedBox(
              width: double.infinity,
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Mood trend',
                        style:
                            TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 7, label: Text('7 days')),
                          ButtonSegment(value: 30, label: Text('30 days')),
                        ],
                        selected: {_range},
                        onSelectionChanged: (s) =>
                            setState(() => _range = s.first),
                        style: SegmentedButton.styleFrom(
                          selectedBackgroundColor: AppColors.primary,
                          selectedForegroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (loggedDays == 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'No check-ins yet. Log your mood on Home\nand your trend will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else
                      // Screen readers get the sentence below instead of bars.
                      ExcludeSemantics(
                        child: MoodTrendChart(days: days, values: values),
                      ),
                    const SizedBox(height: 10),
                    Text(trendSummary,
                        style: const TextStyle(
                            fontSize: 13, height: 1.4, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // ---------- Weekly goals ----------
            SizedBox(
              width: double.infinity,
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Weekly goals',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                        IconButton(
                          tooltip: 'Edit goals',
                          onPressed: _openGoals,
                          icon: const Icon(Icons.tune,
                              color: AppColors.primaryDark),
                        ),
                      ],
                    ),
                    const Text('This week, Monday to Sunday',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 14),
                    _GoalRow(
                      label: 'Check in',
                      unit: 'days',
                      done: checkInDays,
                      goal: _db.goalCheckInDays,
                    ),
                    const SizedBox(height: 14),
                    _GoalRow(
                      label: 'Breathing or meditation',
                      unit: 'sessions',
                      done: sessions,
                      goal: _db.goalSessions,
                    ),
                    const SizedBox(height: 14),
                    _GoalRow(
                      label: 'Journal entries',
                      unit: 'entries',
                      done: journals,
                      goal: _db.goalJournals,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // ---------- Summaries & backup ----------
            SizedBox(
              width: double.infinity,
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Summary previews',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Preview a factual daily, weekly, monthly, or yearly '
                      'summary. Nothing is shared until you choose to, and '
                      'your journal text and notes are never included.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in const [
                          (SummaryPeriod.daily, 'Daily'),
                          (SummaryPeriod.weekly, 'Weekly'),
                          (SummaryPeriod.monthly, 'Monthly'),
                          (SummaryPeriod.yearly, 'Yearly'),
                        ])
                          ActionChip(
                            label: Text(entry.$2),
                            backgroundColor: AppColors.lavender,
                            labelStyle: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w500,
                            ),
                            side: BorderSide.none,
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CareSummaryScreen(
                                  initialPeriod: entry.$1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Logs & journal backup',
                      icon: Icons.cloud_done_outlined,
                      outlined: true,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const BackupScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One goal: a label, "3 of 5 days", and a progress bar.
class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.label,
    required this.unit,
    required this.done,
    required this.goal,
  });

  final String label;
  final String unit;
  final int done;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final reached = done >= goal;
    final progress = goal == 0 ? 1.0 : (done / goal).clamp(0.0, 1.0).toDouble();

    return Semantics(
      label: '$label: $done of $goal $unit${reached ? ', goal reached' : ''}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
              if (reached)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(Icons.check_circle,
                      size: 16, color: AppColors.primary),
                ),
              Text('$done of $goal $unit',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.lavender,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The pop-up for changing the three weekly goals.
class _GoalsSheet extends StatefulWidget {
  const _GoalsSheet();

  @override
  State<_GoalsSheet> createState() => _GoalsSheetState();
}

class _GoalsSheetState extends State<_GoalsSheet> {
  final _db = UserLogDatabase.instance;
  late int _days = _db.goalCheckInDays;
  late int _sessions = _db.goalSessions;
  late int _journals = _db.goalJournals;

  void _save() {
    _db.setGoals(checkInDays: _days, sessions: _sessions, journals: _journals);
    Navigator.pop(context);
  }

  Widget _stepper(String label, int value, int min, int max,
      ValueChanged<int> onChanged) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
        IconButton(
          tooltip: 'Decrease $label',
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: 28,
          child: Text('$value',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
        IconButton(
          tooltip: 'Increase $label',
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Weekly goals',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Text('Small, realistic goals work best.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
            const SizedBox(height: 12),
            _stepper('Days to check in', _days, 1, 7,
                (v) => setState(() => _days = v)),
            _stepper('Breathing or meditation sessions', _sessions, 1, 14,
                (v) => setState(() => _sessions = v)),
            _stepper('Journal entries', _journals, 1, 14,
                (v) => setState(() => _journals = v)),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Save goals', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
