import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/date_helpers.dart';
import '../core/user_log_database.dart';
import '../core/user_session.dart';
import '../core/week_summary.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';

/// Shows EXACTLY what a Daily, Weekly, Monthly, or Yearly summary contains,
/// before anything leaves the app. The user can browse past periods and copy
/// the formatted summary.
class CareSummaryScreen extends StatefulWidget {
  const CareSummaryScreen({
    super.key,
    this.initialPeriod = SummaryPeriod.weekly,
  });

  final SummaryPeriod initialPeriod;

  @override
  State<CareSummaryScreen> createState() => _CareSummaryScreenState();
}

class _CareSummaryScreenState extends State<CareSummaryScreen> {
  late SummaryPeriod _period = widget.initialPeriod;
  late DateTime _anchor = dateOnly(DateTime.now());

  static const _periodLabels = {
    SummaryPeriod.daily: 'Daily',
    SummaryPeriod.weekly: 'Weekly',
    SummaryPeriod.monthly: 'Monthly',
    SummaryPeriod.yearly: 'Yearly',
  };

  DateTime get _today => dateOnly(DateTime.now());

  bool get _canGoForward {
    switch (_period) {
      case SummaryPeriod.daily:
        return _anchor.isBefore(_today);
      case SummaryPeriod.weekly:
        return _anchor.isBefore(_today);
      case SummaryPeriod.monthly:
        return _anchor.year < _today.year ||
            (_anchor.year == _today.year && _anchor.month < _today.month);
      case SummaryPeriod.yearly:
        return _anchor.year < _today.year;
    }
  }

  void _shiftPeriod(int direction) {
    setState(() {
      switch (_period) {
        case SummaryPeriod.daily:
          final next = addDays(_anchor, direction);
          _anchor = next.isAfter(_today) ? _today : next;
          break;
        case SummaryPeriod.weekly:
          final next = addDays(_anchor, 7 * direction);
          _anchor = next.isAfter(_today) ? _today : next;
          break;
        case SummaryPeriod.monthly:
          final next = DateTime(_anchor.year, _anchor.month + direction, 1);
          final thisMonth = DateTime(_today.year, _today.month, 1);
          _anchor = next.isAfter(thisMonth) ? _today : next;
          break;
        case SummaryPeriod.yearly:
          final nextYear = _anchor.year + direction;
          _anchor = nextYear >= _today.year
              ? _today
              : DateTime(nextYear, 1, 1);
          break;
      }
    });
  }

  void _selectPeriod(SummaryPeriod period) {
    if (_period == period) return;
    setState(() {
      _period = period;
      _anchor = _today;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([UserLogDatabase.instance, userSession]),
      builder: (context, _) {
        final summary =
            PeriodSummary.forPeriod(_period, anchorDate: _anchor);
        final text = summary.toText();
        final hasCareTeam = userSession.doctorName.isNotEmpty;

        return Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                WaveHeader(
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: () => Navigator.pop(context),
                        icon:
                            const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: HeaderText(
                          small: 'Preview before sharing',
                          big: summary.periodTitle,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ---------- Period selector ----------
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: SummaryPeriod.values.map((p) {
                          final selected = p == _period;
                          return ChoiceChip(
                            label: Text(_periodLabels[p]!),
                            selected: selected,
                            showCheckmark: false,
                            backgroundColor: Colors.white,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textDark,
                              fontWeight: FontWeight.w500,
                            ),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : const Color(0xFFCDBDEB),
                            ),
                            onSelected: (_) => _selectPeriod(p),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      // ---------- Date navigation ----------
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Previous period',
                              onPressed: () => _shiftPeriod(-1),
                              icon: const Icon(
                                Icons.chevron_left,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                summary.rangeLabel,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Next period',
                              onPressed:
                                  _canGoForward ? () => _shiftPeriod(1) : null,
                              icon: Icon(
                                Icons.chevron_right,
                                color: _canGoForward
                                    ? AppColors.primaryDark
                                    : AppColors.border,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // ---------- At-a-glance stats ----------
                      Row(
                        children: [
                          _SummaryStat('${summary.checkIns}', 'Check-ins'),
                          const SizedBox(width: 8),
                          _SummaryStat(
                            summary.averageMood == null
                                ? '—'
                                : summary.averageMoodLabel,
                            'Avg mood',
                          ),
                          const SizedBox(width: 8),
                          _SummaryStat(
                            '${summary.sessionMinutes}m',
                            'Mindful',
                          ),
                          const SizedBox(width: 8),
                          _SummaryStat(
                            '${summary.journalEntries}',
                            'Journals',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ---------- Exact shareable preview ----------
                      const Text(
                        'This is exactly what would be shared:',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: AppCard(
                          child: SelectableText(
                            text,
                            style: const TextStyle(fontSize: 14, height: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: AppCard(
                          color: AppColors.lavender,
                          borderColor: AppColors.lavender,
                          child: const Text(
                            'Not included: journal text, mood notes and chat messages.',
                            style: TextStyle(fontSize: 13, height: 1.45),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: 'Copy ${summary.periodAdjective} summary',
                        icon: Icons.copy,
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: text));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Copied. You can paste it into a message yourself.',
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      const PrimaryButton(
                        label: 'Send to care team',
                        icon: Icons.send_outlined,
                        onPressed: null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        hasCareTeam
                            ? 'Care team: ${userSession.doctorName}. Copy the '
                                'summary above to share it directly with them.'
                            : 'No care team added yet. You can add one in Edit '
                                'profile anytime.',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
