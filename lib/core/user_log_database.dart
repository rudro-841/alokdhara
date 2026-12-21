import 'package:flutter/foundation.dart';

/// One mood check-in. mood is 0 (Low) to 4 (Great).
class MoodEntry {
  const MoodEntry({required this.time, required this.mood, this.note = ''});
  final DateTime time;
  final int mood;
  final String note;
}

/// One journal entry written from a prompt.
class JournalEntry {
  const JournalEntry(
      {required this.time, required this.prompt, required this.text});
  final DateTime time;
  final String prompt;
  final String text;
}

/// One finished wellness session (breathing, meditation or journaling).
class SessionEntry {
  const SessionEntry(
      {required this.time, required this.module, required this.seconds});
  final DateTime time;
  final String module;
  final int seconds;
}

/// SINGLETON PATTERN: there is exactly ONE UserLogDatabase in the whole app.
/// Every screen that asks for `UserLogDatabase.instance` gets the same object.
///
/// OBSERVER PATTERN: it extends ChangeNotifier, so screens can "subscribe"
/// (ListenableBuilder) and are told automatically whenever the data changes.
///
/// For now the data lives in memory. When you add a real database, only
/// this file needs to change.
class UserLogDatabase extends ChangeNotifier {
  UserLogDatabase._(); // private constructor: nobody else can create one
  static final UserLogDatabase instance = UserLogDatabase._();

  static const moodLabels = ['Low', 'Meh', 'Okay', 'Good', 'Great'];

  final List<MoodEntry> _moods = [];
  final List<JournalEntry> _journals = [];
  final List<SessionEntry> _sessions = [];

  List<MoodEntry> get moods => List.unmodifiable(_moods);
  List<JournalEntry> get journals => List.unmodifiable(_journals);
  List<SessionEntry> get sessions => List.unmodifiable(_sessions);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ---------- Writing ----------

  void addMood(int mood, {String note = ''}) {
    _moods.add(MoodEntry(time: DateTime.now(), mood: mood, note: note));
    notifyListeners(); // tell every listening screen to redraw
  }

  void addJournal({required String prompt, required String text}) {
    _journals.add(
        JournalEntry(time: DateTime.now(), prompt: prompt, text: text));
    notifyListeners();
  }

  void addSession({required String module, required int seconds}) {
    _sessions
        .add(SessionEntry(time: DateTime.now(), module: module, seconds: seconds));
    notifyListeners();
  }

  /// Used by Log out and Delete account.
  void clear() {
    _moods.clear();
    _journals.clear();
    _sessions.clear();
    notifyListeners();
  }

  // ---------- Reading ----------

  List<MoodEntry> get moodsToday {
    final now = DateTime.now();
    return _moods.where((m) => _sameDay(m.time, now)).toList();
  }

  MoodEntry? get latestMoodToday {
    final today = moodsToday;
    return today.isEmpty ? null : today.last;
  }

  int get mindfulMinutesToday {
    final now = DateTime.now();
    final seconds = _sessions
        .where((s) => _sameDay(s.time, now))
        .fold<int>(0, (sum, s) => sum + s.seconds);
    return seconds ~/ 60;
  }

  bool didModuleToday(String module) {
    final now = DateTime.now();
    return _sessions.any((s) => s.module == module && _sameDay(s.time, now));
  }

  /// Number of days in a row with at least one mood check-in.
  /// If you have not checked in yet today, yesterday still counts.
  int get streak {
    final days = _moods
        .map((m) => DateTime(m.time.year, m.time.month, m.time.day))
        .toSet();
    final now = DateTime.now();
    var day = DateTime(now.year, now.month, now.day);
    if (!days.contains(day)) day = DateTime(day.year, day.month, day.day - 1);
    var count = 0;
    while (days.contains(day)) {
      count++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return count;
  }
}
