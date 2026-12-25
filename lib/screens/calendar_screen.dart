import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/user_log_database.dart';
import '../widgets/app_card.dart';
import '../widgets/mood_selector.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';
import 'insights_view.dart';

// ---------- Small date helpers ----------
DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime _mondayOf(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - 1));
bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen>
    with WidgetsBindingObserver {
  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _dayNames = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December'
  ];
  static const _monthsShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
    'Nov', 'Dec'
  ];
  // Darker purple = better mood. Index matches the mood (0 Low ... 4 Great).
  static const _moodColors = [
    Color(0xFFE8E0F6),
    Color(0xFFD5C9EE),
    Color(0xFFC3B2E6),
    Color(0xFFA78FDA),
    Color(0xFF6A56A5),
  ];

  final _db = UserLogDatabase.instance;

  late DateTime _selected = _dateOnly(DateTime.now()); // the day being viewed
  late DateTime _weekStart = _mondayOf(_selected); // Monday of the shown week
  late DateTime _visibleMonth = DateTime(_selected.year, _selected.month);
  bool _monthView = false;
  bool _insights = false; // false = Calendar tab, true = Insights tab

  // Marks the day's heading so we can scroll to it after tapping a day.
  final _entriesKey = GlobalKey();

  // The date the screen currently believes is "today".
  late DateTime _knownToday = _dateOnly(DateTime.now());
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightRefresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
    super.dispose();
  }

  // Called when the user returns to the app: the date may have changed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshToday();
  }

  // Wakes up just after midnight, so "Today" moves on even if the app
  // stays open all night.
  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      nextMidnight.difference(now) + const Duration(seconds: 1),
      () {
        _refreshToday();
        _scheduleMidnightRefresh();
      },
    );
  }

  void _refreshToday() {
    final now = _dateOnly(DateTime.now());
    if (_sameDay(now, _knownToday)) return;
    final wasViewingToday = _sameDay(_selected, _knownToday);
    _knownToday = now;
    if (wasViewingToday) {
      _selectDay(now); // moves to the new day and redraws
    } else {
      setState(() {}); // just redraw so "Today" labels are correct
    }
  }

  // After tapping a day in the month grid, bring that day's entries into view.
  void _scrollToEntries() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _entriesKey.currentContext;
      if (target == null || !mounted) return;
      final reduce = MediaQuery.of(context).disableAnimations;
      Scrollable.ensureVisible(
        target,
        duration: reduce ? Duration.zero : const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: 0.1,
      );
    });
  }

  // ---------- Moving around ----------

  void _selectDay(DateTime day) {
    setState(() {
      _selected = _dateOnly(day);
      _weekStart = _mondayOf(_selected);
      _visibleMonth = DateTime(_selected.year, _selected.month);
    });
  }

  void _shiftWeek(int direction) {
    final start = DateTime(
        _weekStart.year, _weekStart.month, _weekStart.day + 7 * direction);
    _selectDay(DateTime(start.year, start.month, start.day + (_selected.weekday - 1)));
  }

  void _shiftMonth(int direction) {
    final month = DateTime(_visibleMonth.year, _visibleMonth.month + direction);
    final today = _dateOnly(DateTime.now());
    final containsToday = today.year == month.year && today.month == month.month;
    _selectDay(containsToday ? today : DateTime(month.year, month.month, 1));
  }

  // ---------- Text helpers ----------

  String _weekLabel() {
    final end = DateTime(_weekStart.year, _weekStart.month, _weekStart.day + 6);
    return '${_weekStart.day} ${_monthsShort[_weekStart.month - 1]} - '
        '${end.day} ${_monthsShort[end.month - 1]} ${end.year}';
  }

  String _monthLabel() =>
      '${_months[_visibleMonth.month - 1]} ${_visibleMonth.year}';

  String _dayHeading(DateTime day, DateTime today) {
    if (_sameDay(day, today)) return 'Today';
    if (_sameDay(day, DateTime(today.year, today.month, today.day - 1))) {
      return 'Yesterday';
    }
    if (_sameDay(day, DateTime(today.year, today.month, today.day + 1))) {
      return 'Tomorrow';
    }
    return '${_dayNames[day.weekday - 1]} ${day.day} ${_months[day.month - 1]}';
  }

  // ---------- Sheets ----------

  void _openAddMood(String dayLabel) {
    final now = DateTime.now();
    // Today: use the current time. Earlier days: use midday.
    final when = _sameDay(_selected, now)
        ? now
        : DateTime(_selected.year, _selected.month, _selected.day, 12);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // lets the sheet rise above the keyboard
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddMoodSheet(when: when, dayLabel: dayLabel),
    );
  }

  void _openDetail(LogItem item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(TimeOfDay.fromDateTime(item.time).format(context),
                  style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
              const SizedBox(height: 14),
              Text(item.subtitle,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
              if (item.detail.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(item.detail, style: const TextStyle(fontSize: 15, height: 1.5)),
              ] else if (item.kind == LogKind.mood) ...[
                const SizedBox(height: 12),
                const Text('No note was added.',
                    style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Screen ----------

  @override
  Widget build(BuildContext context) {
    final today = _dateOnly(DateTime.now());
    final heading = _dayHeading(_selected, today);
    final canAdd = !_selected.isAfter(today); // no future check-ins

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WaveHeader(
            child: HeaderText(
              small: _insights
                  ? 'Trends, goals and sharing'
                  : (_monthView ? _monthLabel() : _weekLabel()),
              big: _insights
                  ? 'Your insights'
                  : (_monthView ? 'Your month' : 'Your week'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            // Redraws whenever a mood, journal or session is logged anywhere.
            child: ListenableBuilder(
              listenable: _db,
              builder: (context, _) {
                final items = _db.entriesOn(_selected);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Calendar')),
                          ButtonSegment(value: true, label: Text('Insights')),
                        ],
                        selected: {_insights},
                        onSelectionChanged: (s) =>
                            setState(() => _insights = s.first),
                        style: SegmentedButton.styleFrom(
                          selectedBackgroundColor: AppColors.primary,
                          selectedForegroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_insights)
                      InsightsView(today: today)
                    else
                      ..._calendarChildren(today, heading, items, canAdd),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // The week/month toggle, the grid, the day's timeline and the add button.
  List<Widget> _calendarChildren(
      DateTime today, String heading, List<LogItem> items, bool canAdd) {
    return <Widget>[
                    Row(
                      children: [
                        Expanded(
                          child: SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: false, label: Text('Week')),
                              ButtonSegment(value: true, label: Text('Month')),
                            ],
                            selected: {_monthView},
                            onSelectionChanged: (s) =>
                                setState(() => _monthView = s.first),
                            style: SegmentedButton.styleFrom(
                              selectedBackgroundColor: AppColors.primary,
                              selectedForegroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => _selectDay(today),
                          child: const Text('Today'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _monthView ? _buildMonth(today) : _buildWeek(today),
                    const SizedBox(height: 20),
                    Text(heading,
                        key: _entriesKey,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    if (items.isEmpty)
                      SizedBox(
                        width: double.infinity,
                        child: AppCard(
                          child: Text(
                            canAdd
                                ? 'Nothing logged on this day yet.'
                                : 'This day has not happened yet.',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else
                      for (int i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _entryCard(items[i]),
                      ],
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'Add mood check-in',
                      icon: Icons.add,
                      onPressed: canAdd ? () => _openAddMood(heading) : null,
                    ),
    ];
  }

  // ---------- Week view ----------

  Widget _buildWeek(DateTime today) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous week',
                onPressed: () => _shiftWeek(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Center(
                  child: Text(_weekLabel(),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ),
              IconButton(
                tooltip: 'Next week',
                onPressed: () => _shiftWeek(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          // Seven equal columns: they share the width, so nothing overflows.
          Row(
            children: List.generate(7, (i) {
              final day =
                  DateTime(_weekStart.year, _weekStart.month, _weekStart.day + i);
              return _dayChip(day, today, i);
            }),
          ),
        ],
      ),
    );
  }

  Widget _dayChip(DateTime day, DateTime today, int i) {
    final selected = _sameDay(day, _selected);
    final isToday = _sameDay(day, today);
    final mood = _db.dayMood(day);
    final has = _db.hasEntries(day);
    final isFuture = day.isAfter(today);
    final textColor = selected
        ? Colors.white
        : (isFuture ? AppColors.textMuted : AppColors.textDark);

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: '${_dayNames[i]} ${day.day}${isToday ? ', today' : ''}'
            '${mood == null ? '' : ', mood ${UserLogDatabase.moodLabels[mood]}'}',
        excludeSemantics: true,
        // The whole column is tappable (about 44 wide); the pill is drawn inside.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _selectDay(day),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: Container(
              // At least 68 tall, but it grows if the user uses large text.
              constraints: const BoxConstraints(minHeight: 68),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: ShapeDecoration(
                color: selected ? AppColors.primary : Colors.white,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: selected || isToday
                        ? AppColors.primary
                        : AppColors.border,
                    width: isToday ? 1.5 : 1,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(_letters[i],
                        style: TextStyle(fontSize: 12, color: textColor)),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${day.day}',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: textColor)),
                  ),
                  const SizedBox(height: 4),
                  _dot(mood, has, selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // A mood dot, a plain dot ("something was logged"), or empty space.
  Widget _dot(int? mood, bool has, bool selected) {
    if (mood != null) {
      return Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _moodColors[mood],
          border: Border.all(
              color: selected ? Colors.white : AppColors.primary, width: 1),
        ),
      );
    }
    if (has) {
      return Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? Colors.white : AppColors.textMuted,
        ),
      );
    }
    return const SizedBox(width: 9, height: 9);
  }

  // ---------- Month view ----------

  Widget _buildMonth(DateTime today) {
    final first = _visibleMonth;
    final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
    final blanks = first.weekday - 1; // the month starts on Monday-based column

    final cells = <Widget>[
      for (int i = 0; i < blanks; i++) const SizedBox.shrink(),
      for (int d = 1; d <= daysInMonth; d++)
        _monthCell(DateTime(first.year, first.month, d), today),
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(1, 4, 1, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => _shiftMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Center(
                  child: Text(_monthLabel(),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: () => _shiftMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: [
              for (final l in _letters)
                Expanded(
                  child: Center(
                    child: Text(l,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMuted)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
            children: cells,
          ),
          const SizedBox(height: 12),
          // Legend: what the shades mean.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (int k = 0; k < 5; k++)
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _moodColors[k],
                        border: Border.all(color: AppColors.primary, width: 0.5),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(UserLogDatabase.moodLabels[k],
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _monthCell(DateTime day, DateTime today) {
    final mood = _db.dayMood(day);
    final selected = _sameDay(day, _selected);
    final isToday = _sameDay(day, today);
    final isFuture = day.isAfter(today);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: selected
            ? AppColors.primaryDark
            : (isToday ? AppColors.primary : AppColors.border),
        width: selected ? 2.5 : (isToday ? 1.5 : 1),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: '${day.day} ${_months[day.month - 1]}${isToday ? ', today' : ''}'
          '${mood == null ? '' : ', mood ${UserLogDatabase.moodLabels[mood]}'}',
      excludeSemantics: true,
      child: Material(
        color: mood == null ? Colors.white : _moodColors[mood],
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: () {
            _selectDay(day);
            _scrollToEntries(); // show that day's entries
          },
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown, // shrinks the number instead of overflowing
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                  color: mood == 4
                      ? Colors.white
                      : (isFuture ? AppColors.textMuted : AppColors.textDark),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Timeline ----------

  Widget _entryCard(LogItem item) {
    final icon = item.kind == LogKind.mood
        ? Icons.sentiment_satisfied_alt_outlined
        : item.kind == LogKind.session
            ? Icons.spa_outlined
            : Icons.menu_book_outlined;

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => _openDetail(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                child: Text(
                  TimeOfDay.fromDateTime(item.time).format(context),
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: AppColors.primaryDark),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: const TextStyle(fontSize: 15)),
                    Text(item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Icon(icon, size: 20, color: AppColors.primaryDark),
            ],
          ),
        ),
      ),
    );
  }
}

/// The pop-up for adding a mood check-in on the selected day.
class _AddMoodSheet extends StatefulWidget {
  const _AddMoodSheet({required this.when, required this.dayLabel});

  final DateTime when; // the date and time the check-in will be saved with
  final String dayLabel; // "Today", "Yesterday", "Monday 21 December"...

  @override
  State<_AddMoodSheet> createState() => _AddMoodSheetState();
}

class _AddMoodSheetState extends State<_AddMoodSheet> {
  final _note = TextEditingController();
  int? _mood;
  bool _showError = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (_mood == null) {
      setState(() => _showError = true);
      return;
    }
    UserLogDatabase.instance
        .addMood(_mood!, note: _note.text.trim(), time: widget.when);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text('Mood check-in saved')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Keeps the form above the keyboard.
      padding: EdgeInsets.fromLTRB(
          20, 24, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add a mood check-in',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(widget.dayLabel,
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
            const SizedBox(height: 16),
            MoodSelector(
              selected: _mood,
              onChanged: (i) => setState(() {
                _mood = i;
                _showError = false;
              }),
            ),
            if (_showError)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Pick how you felt first',
                    style: TextStyle(fontSize: 13, color: AppColors.danger)),
              ),
            const SizedBox(height: 14),
            TextField(
              controller: _note,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Add a short note (optional)',
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: Color(0xFFCDBDEB), width: 1.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: Color(0xFFCDBDEB), width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Save', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
