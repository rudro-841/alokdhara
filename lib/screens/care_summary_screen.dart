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
import 'edit_profile_screen.dart';

/// Clean, visual preview of a Daily, Weekly, or Monthly summary.
/// Nothing leaves the app until the user taps Copy, and users can expand the
/// exact plain-text preview before sharing.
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
  bool _showRawPreview = false;

  static const _periodLabels = {
    SummaryPeriod.daily: 'Daily',
    SummaryPeriod.weekly: 'Weekly',
    SummaryPeriod.monthly: 'Monthly',
  };

  static const _moodIcons = [
    Icons.sentiment_very_dissatisfied,
    Icons.sentiment_dissatisfied,
    Icons.sentiment_neutral,
    Icons.sentiment_satisfied,
    Icons.sentiment_very_satisfied,
  ];

  // Calm purple-to-plum ramp matching MoodTrendChart.
  static const _moodBarColors = [
    Color(0xFFD8CBEF),
    Color(0xFFC3B2E6),
    Color(0xFFA78FDA),
    Color(0xFF836BC0),
    Color(0xFF5D479A),
  ];

  static const _moodPillBg = [
    Color(0xFFF3EEFA),
    Color(0xFFEEE8F9),
    Color(0xFFE8E0F7),
    Color(0xFFE1D6F5),
    Color(0xFFD7C8F2),
  ];

  DateTime get _today => dateOnly(DateTime.now());

  bool get _canGoForward {
    switch (_period) {
      case SummaryPeriod.daily:
      case SummaryPeriod.weekly:
        return _anchor.isBefore(_today);
      case SummaryPeriod.monthly:
        return _anchor.year < _today.year ||
            (_anchor.year == _today.year && _anchor.month < _today.month);
    }
  }

  String get _jumpToCurrentLabel {
    switch (_period) {
      case SummaryPeriod.daily:
        return 'Today';
      case SummaryPeriod.weekly:
        return 'This week';
      case SummaryPeriod.monthly:
        return 'This month';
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

  Future<void> _copySummary(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Summary copied. You can paste it into any message.'),
      ),
    );
  }

  void _openCareTeamEditor() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const EditProfileScreen(section: EditProfileSection.careTeam),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([UserLogDatabase.instance, userSession]),
      builder: (context, _) {
        final summary = PeriodSummary.forPeriod(_period, anchorDate: _anchor);
        final text = summary.toText();
        final hasCareTeam = userSession.doctorName.isNotEmpty;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SingleChildScrollView(
            child: Column(
              children: [
                WaveHeader(
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: HeaderText(
                          small: 'Summary preview',
                          big: summary.periodTitle,
                        ),
                      ),
                      Material(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                        child: IconButton(
                          tooltip: 'Copy ${summary.periodAdjective} summary',
                          onPressed: () => _copySummary(text),
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ---------- Segmented period bar ----------
                      _PeriodSegmentedBar(
                        selected: _period,
                        labels: _periodLabels,
                        onSelected: _selectPeriod,
                      ),
                      const SizedBox(height: 12),

                      // ---------- Date range navigator ----------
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
                                Icons.chevron_left_rounded,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    summary.rangeLabel,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  if (_canGoForward)
                                    GestureDetector(
                                      onTap: () =>
                                          setState(() => _anchor = _today),
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Text(
                                          'Jump to $_jumpToCurrentLabel',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Next period',
                              onPressed:
                                  _canGoForward ? () => _shiftPeriod(1) : null,
                              icon: Icon(
                                Icons.chevron_right_rounded,
                                color: _canGoForward
                                    ? AppColors.primaryDark
                                    : AppColors.border,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ---------- Overview hero card ----------
                      _buildOverviewCard(summary),
                      const SizedBox(height: 14),

                      // ---------- Mood mix bar ----------
                      if (summary.checkIns > 0) ...[
                        _buildMoodMixCard(summary),
                        const SizedBox(height: 14),
                      ],

                      // ---------- Structured breakdown ----------
                      _buildBreakdownCard(summary),
                      const SizedBox(height: 14),

                      // ---------- Privacy guarantee ----------
                      AppCard(
                        color: AppColors.lavender,
                        borderColor: AppColors.lavender,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.shield_outlined,
                              size: 20,
                              color: AppColors.primaryDark,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Private details stay private',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Journal text and companion chats are '
                                    'never included in summaries.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // ---------- Collapsible exact text preview ----------
                      _buildRawTextCard(text),
                      const SizedBox(height: 18),

                      // ---------- Primary copy action ----------
                      PrimaryButton(
                        label: 'Copy ${summary.periodAdjective} summary',
                        icon: Icons.copy_rounded,
                        onPressed: () => _copySummary(text),
                      ),
                      const SizedBox(height: 12),

                      // ---------- Care team helper card ----------
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.lavender,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.medical_services_outlined,
                                size: 20,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    hasCareTeam
                                        ? 'Care team: ${userSession.doctorName}'
                                        : 'No care team added yet',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    hasCareTeam
                                        ? 'Copy the summary above to share it '
                                            'directly with them.'
                                        : 'Add a doctor or therapist in your '
                                            'profile anytime.',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!hasCareTeam) ...[
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: _openCareTeamEditor,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(44, 36),
                                ),
                                child: const Text(
                                  'Add',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ],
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

  Widget _buildOverviewCard(PeriodSummary summary) {
    final avgIndex = summary.averageMood?.round();
    final hasMood = avgIndex != null;
    final coverageRatio = summary.totalDays == 0
        ? 0.0
        : (summary.daysLogged / summary.totalDays).clamp(0.0, 1.0);

    final subtitle = summary.period == SummaryPeriod.daily
        ? (summary.checkIns == 0
            ? 'No check-ins recorded on this day'
            : '${summary.checkIns} check-in${summary.checkIns == 1 ? '' : 's'} recorded')
        : '${summary.daysLogged} of ${summary.totalDays} days logged';

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: hasMood ? _moodPillBg[avgIndex] : AppColors.lavender,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  hasMood ? _moodIcons[avgIndex] : Icons.insights_outlined,
                  size: 28,
                  color: hasMood ? AppColors.primaryDark : AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Average mood',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasMood ? summary.averageMoodLabel : 'No check-ins yet',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (summary.period != SummaryPeriod.daily) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: coverageRatio,
                minHeight: 6,
                backgroundColor: AppColors.lavender,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.check_circle_outline_rounded,
                  value: '${summary.checkIns}',
                  label: 'Check-ins',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  icon: Icons.self_improvement_rounded,
                  value: '${summary.sessionMinutes} min',
                  label: 'Mindful time',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.spa_outlined,
                  value: '${summary.sessions}',
                  label: 'Wellness sessions',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  icon: Icons.menu_book_outlined,
                  value: '${summary.journalEntries}',
                  label: 'Journals written',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMoodMixCard(PeriodSummary summary) {
    final activeMoods = <int>[
      for (int i = summary.moodCounts.length - 1; i >= 0; i--)
        if (summary.moodCounts[i] > 0) i,
    ];

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Mood mix',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              Text(
                '${summary.checkIns} total',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  for (int idx = 0; idx < activeMoods.length; idx++) ...[
                    Expanded(
                      flex: summary.moodCounts[activeMoods[idx]],
                      child: Container(
                        color: _moodBarColors[activeMoods[idx]],
                      ),
                    ),
                    if (idx < activeMoods.length - 1) const SizedBox(width: 2),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final moodIdx in activeMoods)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _moodPillBg[moodIdx],
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _moodBarColors[moodIdx],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${UserLogDatabase.moodLabels[moodIdx]} · ${summary.moodCounts[moodIdx]}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownCard(PeriodSummary summary) {
    final visibleRows = summary.breakdownRows;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            summary.breakdownTitle,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          if (summary.checkIns == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.lavender,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No mood check-ins in this period',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Check in from Home or Calendar to see your mood '
                          'breakdown here.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (int i = 0; i < visibleRows.length; i++) ...[
                  _BreakdownRowTile(
                    row: visibleRows[i],
                    moodIcons: _moodIcons,
                    moodPillBg: _moodPillBg,
                  ),
                  if (i < visibleRows.length - 1)
                    const Divider(height: 1, color: AppColors.border),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildRawTextCard(String text) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => _showRawPreview = !_showRawPreview),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.article_outlined,
                    size: 20,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Preview exact text to copy',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Icon(
                    _showRawPreview
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (_showRawPreview) ...[
            const Divider(height: 1, color: AppColors.border),
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: SelectableText(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PeriodSegmentedBar extends StatelessWidget {
  const _PeriodSegmentedBar({
    required this.selected,
    required this.labels,
    required this.onSelected,
  });

  final SummaryPeriod selected;
  final Map<SummaryPeriod, String> labels;
  final ValueChanged<SummaryPeriod> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: SummaryPeriod.values.map((period) {
          final isSelected = period == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelected(period),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  labels[period]!,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? Colors.white : AppColors.primaryDark,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.lavender,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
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

class _BreakdownRowTile extends StatelessWidget {
  const _BreakdownRowTile({
    required this.row,
    required this.moodIcons,
    required this.moodPillBg,
  });

  final SummaryBreakdownRow row;
  final List<IconData> moodIcons;
  final List<Color> moodPillBg;

  @override
  Widget build(BuildContext context) {
    final moodIdx = row.moodIndex;
    final hasMood = moodIdx != null &&
        moodIdx >= 0 &&
        moodIdx < UserLogDatabase.moodLabels.length;
    final note = row.note?.trim();
    final hasNote = note != null && note.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment:
            hasNote ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: hasMood ? FontWeight.w600 : FontWeight.w400,
                    color: hasMood ? AppColors.textDark : AppColors.textMuted,
                  ),
                ),
                if (row.detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    row.detail!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                if (hasNote) ...[
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.short_text_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (hasMood)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: moodPillBg[moodIdx],
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    moodIcons[moodIdx],
                    size: 16,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    UserLogDatabase.moodLabels[moodIdx],
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            )
          else
            const Text(
              '—',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}
