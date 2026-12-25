import 'date_helpers.dart';
import 'user_log_database.dart';
import 'user_session.dart';

/// Time period for a care / self-reflection summary preview.
enum SummaryPeriod { daily, weekly, monthly, yearly }

/// One row inside a summary breakdown (e.g. a check-in time for Daily,
/// a day for Weekly, a week for Monthly, or a month for Yearly).
class SummaryBreakdownRow {
  const SummaryBreakdownRow({required this.label, required this.value});
  final String label;
  final String value;
}

/// A short, factual summary for a Daily, Weekly, Monthly, or Yearly period.
/// It deliberately contains NO journal text, NO mood notes, and NO chat
/// messages—only counts and mood levels.
class PeriodSummary {
  PeriodSummary._({
    required this.period,
    required this.start,
    required this.end,
    required this.totalDays,
    required this.checkIns,
    required this.daysLogged,
    required this.averageMood,
    required this.moodCounts,
    required this.sessions,
    required this.sessionMinutes,
    required this.journalEntries,
    required this.breakdownTitle,
    required this.breakdownRows,
  });

  final SummaryPeriod period;
  final DateTime start; // inclusive first day
  final DateTime end; // inclusive last day
  final int totalDays;
  final int checkIns;
  final int daysLogged;
  final double? averageMood; // 0 (Low) to 4 (Great), null if no check-ins
  final List<int> moodCounts; // 5 buckets, index 0 (Low) .. 4 (Great)
  final int sessions;
  final int sessionMinutes;
  final int journalEntries;
  final String breakdownTitle;
  final List<SummaryBreakdownRow> breakdownRows;

  /// Build a summary for [period] anchored at [anchorDate].
  /// For example:
  /// - [SummaryPeriod.daily]: the single calendar day of [anchorDate].
  /// - [SummaryPeriod.weekly]: the 7-day window ending on [anchorDate].
  /// - [SummaryPeriod.monthly]: the full calendar month containing [anchorDate].
  /// - [SummaryPeriod.yearly]: the full calendar year containing [anchorDate].
  factory PeriodSummary.forPeriod(SummaryPeriod period, {DateTime? anchorDate}) {
    final db = UserLogDatabase.instance;
    final anchor = dateOnly(anchorDate ?? DateTime.now());

    late final DateTime start;
    late final DateTime end;
    late final int totalDays;

    switch (period) {
      case SummaryPeriod.daily:
        start = anchor;
        end = anchor;
        totalDays = 1;
        break;
      case SummaryPeriod.weekly:
        end = anchor;
        start = addDays(end, -6);
        totalDays = 7;
        break;
      case SummaryPeriod.monthly:
        start = DateTime(anchor.year, anchor.month, 1);
        totalDays = daysInMonth(anchor.year, anchor.month);
        end = DateTime(anchor.year, anchor.month, totalDays);
        break;
      case SummaryPeriod.yearly:
        start = DateTime(anchor.year, 1, 1);
        end = DateTime(anchor.year, 12, 31);
        totalDays = end.difference(start).inDays + 1;
        break;
    }

    final moods = db.moodsInRange(start, totalDays);
    final moodCounts = List<int>.filled(UserLogDatabase.moodLabels.length, 0);
    for (final m in moods) {
      if (m.mood >= 0 && m.mood < moodCounts.length) {
        moodCounts[m.mood]++;
      }
    }

    final averageMood = moods.isEmpty
        ? null
        : moods.fold<int>(0, (sum, m) => sum + m.mood) / moods.length;

    late final String breakdownTitle;
    final breakdownRows = <SummaryBreakdownRow>[];

    switch (period) {
      case SummaryPeriod.daily:
        breakdownTitle = 'Check-ins today';
        if (moods.isEmpty) {
          breakdownRows.add(
            const SummaryBreakdownRow(label: 'Mood', value: 'no check-in'),
          );
        } else {
          final sorted = [...moods]..sort((a, b) => a.time.compareTo(b.time));
          for (final m in sorted) {
            final hh = m.time.hour.toString().padLeft(2, '0');
            final mm = m.time.minute.toString().padLeft(2, '0');
            breakdownRows.add(
              SummaryBreakdownRow(
                label: '$hh:$mm',
                value: UserLogDatabase.moodLabels[m.mood],
              ),
            );
          }
        }
        break;

      case SummaryPeriod.weekly:
        breakdownTitle = 'Daily mood';
        for (int i = 0; i < 7; i++) {
          final day = addDays(start, i);
          breakdownRows.add(
            SummaryBreakdownRow(
              label:
                  '${weekdayShort[day.weekday - 1]} ${day.day} ${monthShort[day.month - 1]}',
              value: _label(db.moodAverageOn(day)),
            ),
          );
        }
        break;

      case SummaryPeriod.monthly:
        breakdownTitle = 'Weekly breakdown';
        var chunkStart = start;
        var weekNum = 1;
        while (!chunkStart.isAfter(end)) {
          final rawEnd = addDays(chunkStart, 6);
          final chunkEnd = rawEnd.isAfter(end) ? end : rawEnd;
          final span = chunkEnd.difference(chunkStart).inDays + 1;
          final chunkMoods = db.moodsInRange(chunkStart, span);
          final chunkAvg = chunkMoods.isEmpty
              ? null
              : chunkMoods.fold<int>(0, (sum, m) => sum + m.mood) /
                  chunkMoods.length;
          final chunkDays = db.checkInDaysInRange(chunkStart, span);
          final label =
              'Week $weekNum (${chunkStart.day}-${chunkEnd.day} ${monthShort[start.month - 1]})';
          final value = chunkMoods.isEmpty
              ? 'no check-in'
              : '${_label(chunkAvg)} (${chunkMoods.length} check-in${chunkMoods.length == 1 ? '' : 's'}, $chunkDays d)';
          breakdownRows.add(SummaryBreakdownRow(label: label, value: value));
          chunkStart = addDays(chunkEnd, 1);
          weekNum++;
        }
        break;

      case SummaryPeriod.yearly:
        breakdownTitle = 'Monthly breakdown';
        for (int m = 1; m <= 12; m++) {
          final mStart = DateTime(start.year, m, 1);
          final mDays = daysInMonth(start.year, m);
          final mMoods = db.moodsInRange(mStart, mDays);
          final mAvg = mMoods.isEmpty
              ? null
              : mMoods.fold<int>(0, (sum, e) => sum + e.mood) / mMoods.length;
          final mLogged = db.checkInDaysInRange(mStart, mDays);
          final value = mMoods.isEmpty
              ? 'no check-in'
              : '${_label(mAvg)} (${mMoods.length} check-in${mMoods.length == 1 ? '' : 's'}, $mLogged d)';
          breakdownRows.add(
            SummaryBreakdownRow(label: monthShort[m - 1], value: value),
          );
        }
        break;
    }

    return PeriodSummary._(
      period: period,
      start: start,
      end: end,
      totalDays: totalDays,
      checkIns: moods.length,
      daysLogged: db.checkInDaysInRange(start, totalDays),
      averageMood: averageMood,
      moodCounts: moodCounts,
      sessions: db.sessionsInRange(start, totalDays),
      sessionMinutes: db.sessionMinutesInRange(start, totalDays),
      journalEntries: db.journalsInRange(start, totalDays),
      breakdownTitle: breakdownTitle,
      breakdownRows: breakdownRows,
    );
  }

  /// Convenience factory kept for weekly last-7-days summaries.
  factory PeriodSummary.last7Days() =>
      PeriodSummary.forPeriod(SummaryPeriod.weekly);

  static String _label(double? mood) =>
      mood == null ? 'no check-in' : UserLogDatabase.moodLabels[mood.round()];

  String get averageMoodLabel => _label(averageMood);

  String get periodTitle {
    switch (period) {
      case SummaryPeriod.daily:
        return 'Daily summary';
      case SummaryPeriod.weekly:
        return 'Weekly summary';
      case SummaryPeriod.monthly:
        return 'Monthly summary';
      case SummaryPeriod.yearly:
        return 'Yearly summary';
    }
  }

  String get periodAdjective {
    switch (period) {
      case SummaryPeriod.daily:
        return 'daily';
      case SummaryPeriod.weekly:
        return 'weekly';
      case SummaryPeriod.monthly:
        return 'monthly';
      case SummaryPeriod.yearly:
        return 'yearly';
    }
  }

  String get rangeLabel {
    switch (period) {
      case SummaryPeriod.daily:
        return '${weekdayShort[start.weekday - 1]}, '
            '${start.day} ${monthFull[start.month - 1]} ${start.year}';
      case SummaryPeriod.weekly:
        if (start.year != end.year) {
          return '${start.day} ${monthShort[start.month - 1]} ${start.year} - '
              '${end.day} ${monthShort[end.month - 1]} ${end.year}';
        }
        return '${start.day} ${monthShort[start.month - 1]} - '
            '${end.day} ${monthShort[end.month - 1]} ${end.year}';
      case SummaryPeriod.monthly:
        return '${monthFull[start.month - 1]} ${start.year}';
      case SummaryPeriod.yearly:
        return '${start.year}';
    }
  }

  /// The exact text that would be shared. The preview screen shows this
  /// same text, so the user sees precisely what leaves the app.
  String toText() {
    final moodDistribution = [
      for (int i = 0; i < moodCounts.length; i++)
        if (moodCounts[i] > 0)
          '${UserLogDatabase.moodLabels[i]}: ${moodCounts[i]}',
    ].join(', ');

    final checkInLine = period == SummaryPeriod.daily
        ? 'Mood check-ins: $checkIns'
        : 'Mood check-ins: $checkIns on $daysLogged of $totalDays days';

    final lines = <String>[
      'Alokdhara $periodAdjective summary',
      rangeLabel,
      if (userSession.name.isNotEmpty) 'Name: ${userSession.name}',
      '',
      checkInLine,
      'Average mood: $averageMoodLabel',
      if (moodDistribution.isNotEmpty) 'Mood mix: $moodDistribution',
      '$breakdownTitle:',
      for (final row in breakdownRows) '  ${row.label}: ${row.value}',
      '',
      'Breathing / meditation sessions: $sessions ($sessionMinutes min)',
      'Journal entries written: $journalEntries (text not shared)',
      '',
      'This is self-reported information from the app. It is not a diagnosis.',
    ];
    return lines.join('\n');
  }
}

/// Alias kept so any existing references to WeekSummary still compile.
typedef WeekSummary = PeriodSummary;
