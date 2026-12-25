import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart'
    show DocumentSnapshot, QuerySnapshot, Timestamp;
import 'package:flutter/widgets.dart'; // ChangeNotifier and .characters

import '../services/firestore_service.dart';
import 'user_session.dart';

/// Result returned when restoring logs from a JSON backup.
class BackupRestoreResult {
  const BackupRestoreResult({
    required this.moodsAdded,
    required this.journalsAdded,
    required this.sessionsAdded,
    required this.goalsRestored,
  });

  final int moodsAdded;
  final int journalsAdded;
  final int sessionsAdded;
  final bool goalsRestored;

  int get totalAdded => moodsAdded + journalsAdded + sessionsAdded;
}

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

enum LogKind { mood, session, journal }

/// One line in a day's timeline on the Calendar. It is built from the
/// three kinds of entry above, so the Calendar can show them together.
class LogItem {
  const LogItem({
    required this.time,
    required this.kind,
    required this.title,
    required this.subtitle,
    this.detail = '',
  });
  final DateTime time;
  final LogKind kind;
  final String title;
  final String subtitle;
  final String detail; // the full note or journal text, if there is one
}

/// SINGLETON PATTERN: there is exactly ONE UserLogDatabase in the whole app.
/// OBSERVER PATTERN: it extends ChangeNotifier, so screens that listen to it
/// redraw automatically whenever the data changes.
/// Synced live with Cloud Firestore under `users/{uid}` when signed in.
class UserLogDatabase extends ChangeNotifier {
  UserLogDatabase._();
  static final UserLogDatabase instance = UserLogDatabase._();

  static const moodLabels = ['Low', 'Meh', 'Okay', 'Good', 'Great'];

  String? _uid;
  DateTime? _lastBackupAt;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _moodsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _journalsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sessionsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _goalsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _backupSub;

  // Weekly goals (the user can change them on the Insights tab).
  int _goalCheckInDays = 5;
  int _goalSessions = 3;
  int _goalJournals = 2;

  final List<MoodEntry> _moods = [];
  final List<JournalEntry> _journals = [];
  final List<SessionEntry> _sessions = [];

  List<MoodEntry> get moods => List.unmodifiable(_moods);
  List<JournalEntry> get journals => List.unmodifiable(_journals);
  List<SessionEntry> get sessions => List.unmodifiable(_sessions);
  DateTime? get lastBackupAt => _lastBackupAt;
  bool get isCloudConnected => _uid != null;

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ---------- Cloud sync ----------

  /// Start listening to the signed-in user's moods, journals, sessions & goals.
  void bindToUser(String uid) {
    if (_uid == uid && _moodsSub != null) return;

    _cancelSubscriptions();
    _uid = uid;
    final fs = FirestoreService.instance;

    _moodsSub = fs.watchMoods(uid).listen(
      (snap) {
        final parsed = <MoodEntry>[];
        for (final doc in snap.docs) {
          final data = doc.data();
          final ts = data['time'];
          final mood = data['mood'];
          if (ts is Timestamp && mood is int && mood >= 0 && mood <= 4) {
            parsed.add(MoodEntry(
              time: ts.toDate(),
              mood: mood,
              note: (data['note'] as String?) ?? '',
            ));
          }
        }
        _moods
          ..clear()
          ..addAll(parsed);
        notifyListeners();
      },
      onError: (Object e) => debugPrint('Firestore moods listener error: $e'),
    );

    _journalsSub = fs.watchJournals(uid).listen(
      (snap) {
        final parsed = <JournalEntry>[];
        for (final doc in snap.docs) {
          final data = doc.data();
          final ts = data['time'];
          final prompt = data['prompt'];
          final text = data['text'];
          if (ts is Timestamp && prompt is String && text is String) {
            parsed.add(JournalEntry(
              time: ts.toDate(),
              prompt: prompt,
              text: text,
            ));
          }
        }
        _journals
          ..clear()
          ..addAll(parsed);
        notifyListeners();
      },
      onError: (Object e) =>
          debugPrint('Firestore journals listener error: $e'),
    );

    _sessionsSub = fs.watchSessions(uid).listen(
      (snap) {
        final parsed = <SessionEntry>[];
        for (final doc in snap.docs) {
          final data = doc.data();
          final ts = data['time'];
          final module = data['module'];
          final seconds = data['seconds'];
          if (ts is Timestamp && module is String && seconds is int) {
            parsed.add(SessionEntry(
              time: ts.toDate(),
              module: module,
              seconds: seconds,
            ));
          }
        }
        _sessions
          ..clear()
          ..addAll(parsed);
        notifyListeners();
      },
      onError: (Object e) =>
          debugPrint('Firestore sessions listener error: $e'),
    );

    _goalsSub = fs.watchGoals(uid).listen(
      (snap) {
        final data = snap.data();
        if (data == null) return;
        final days = data['checkInDays'];
        final sessions = data['sessions'];
        final journals = data['journals'];
        if (days is int && days >= 1 && days <= 7) _goalCheckInDays = days;
        if (sessions is int && sessions >= 1 && sessions <= 14) {
          _goalSessions = sessions;
        }
        if (journals is int && journals >= 1 && journals <= 14) {
          _goalJournals = journals;
        }
        notifyListeners();
      },
      onError: (Object e) => debugPrint('Firestore goals listener error: $e'),
    );

    _backupSub = fs.watchBackupMeta(uid).listen(
      (snap) {
        final data = snap.data();
        if (data == null) return;
        final ts = data['lastBackupAt'];
        if (ts is Timestamp) {
          _lastBackupAt = ts.toDate();
          notifyListeners();
        }
      },
      onError: (Object e) => debugPrint('Firestore backup listener error: $e'),
    );
  }

  void _cancelSubscriptions() {
    _moodsSub?.cancel();
    _journalsSub?.cancel();
    _sessionsSub?.cancel();
    _goalsSub?.cancel();
    _backupSub?.cancel();
    _moodsSub = null;
    _journalsSub = null;
    _sessionsSub = null;
    _goalsSub = null;
    _backupSub = null;
  }

  /// Flushes all pending cloud writes and saves a backup verification receipt.
  Future<DateTime> syncCloudBackup() async {
    final uid = _uid;
    if (uid == null) {
      throw StateError('Sign in to sync your cloud backup.');
    }
    final syncedAt = await FirestoreService.instance.recordBackupSnapshot(
      uid,
      moodCount: _moods.length,
      journalCount: _journals.length,
      sessionCount: _sessions.length,
    );
    _lastBackupAt = syncedAt;
    notifyListeners();
    return syncedAt;
  }

  /// Exports all moods (with notes), journals (with prompts & text), sessions,
  /// weekly goals, and profile details as pretty-printed JSON for personal backup.
  String exportBackupJson() {
    final payload = {
      'app': 'Alokdhara',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': userSession.toFirestoreMap(),
      'goals': {
        'checkInDays': _goalCheckInDays,
        'sessions': _goalSessions,
        'journals': _goalJournals,
      },
      'moods': [
        for (final m in _moods)
          {
            'time': m.time.toIso8601String(),
            'mood': m.mood,
            'note': m.note,
          },
      ],
      'journals': [
        for (final j in _journals)
          {
            'time': j.time.toIso8601String(),
            'prompt': j.prompt,
            'text': j.text,
          },
      ],
      'sessions': [
        for (final s in _sessions)
          {
            'time': s.time.toIso8601String(),
            'module': s.module,
            'seconds': s.seconds,
          },
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Restores missing moods, journals, sessions, and goals from a JSON backup.
  /// Deduplicates entries so importing the same backup twice never duplicates data.
  Future<BackupRestoreResult> importBackupJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup file must be a JSON object.');
    }

    final existingMoodKeys = _moods
        .map((m) => '${m.time.millisecondsSinceEpoch}|${m.mood}|${m.note}')
        .toSet();
    final existingJournalKeys = _journals
        .map((j) => '${j.time.millisecondsSinceEpoch}|${j.prompt}|${j.text}')
        .toSet();
    final existingSessionKeys = _sessions
        .map((s) =>
            '${s.time.millisecondsSinceEpoch}|${s.module}|${s.seconds}')
        .toSet();

    final uid = _uid;
    var moodsAdded = 0;
    var journalsAdded = 0;
    var sessionsAdded = 0;
    var goalsRestored = false;

    final rawMoods = decoded['moods'];
    if (rawMoods is List) {
      for (final item in rawMoods) {
        if (item is! Map) continue;
        final time = DateTime.tryParse('${item['time'] ?? ''}');
        final mood = item['mood'];
        final note = '${item['note'] ?? ''}'.trim();
        if (time == null || mood is! int || mood < 0 || mood > 4) continue;
        final key = '${time.millisecondsSinceEpoch}|$mood|$note';
        if (existingMoodKeys.add(key)) {
          _moods.add(MoodEntry(time: time, mood: mood, note: note));
          moodsAdded++;
          if (uid != null) {
            await FirestoreService.instance
                .addMood(uid, time: time, mood: mood, note: note);
          }
        }
      }
    }

    final rawJournals = decoded['journals'];
    if (rawJournals is List) {
      for (final item in rawJournals) {
        if (item is! Map) continue;
        final time = DateTime.tryParse('${item['time'] ?? ''}');
        final prompt = '${item['prompt'] ?? ''}'.trim();
        final text = '${item['text'] ?? ''}'.trim();
        if (time == null || prompt.isEmpty || text.isEmpty) continue;
        final key = '${time.millisecondsSinceEpoch}|$prompt|$text';
        if (existingJournalKeys.add(key)) {
          _journals.add(JournalEntry(time: time, prompt: prompt, text: text));
          journalsAdded++;
          if (uid != null) {
            await FirestoreService.instance
                .addJournal(uid, time: time, prompt: prompt, text: text);
          }
        }
      }
    }

    final rawSessions = decoded['sessions'];
    if (rawSessions is List) {
      for (final item in rawSessions) {
        if (item is! Map) continue;
        final time = DateTime.tryParse('${item['time'] ?? ''}');
        final module = '${item['module'] ?? ''}'.trim();
        final seconds = item['seconds'];
        if (time == null ||
            module.isEmpty ||
            seconds is! int ||
            seconds < 0 ||
            seconds > 86400) {
          continue;
        }
        final key = '${time.millisecondsSinceEpoch}|$module|$seconds';
        if (existingSessionKeys.add(key)) {
          _sessions.add(
            SessionEntry(time: time, module: module, seconds: seconds),
          );
          sessionsAdded++;
          if (uid != null) {
            await FirestoreService.instance
                .addSession(uid, time: time, module: module, seconds: seconds);
          }
        }
      }
    }

    final rawGoals = decoded['goals'];
    if (rawGoals is Map) {
      final days = rawGoals['checkInDays'];
      final sessions = rawGoals['sessions'];
      final journals = rawGoals['journals'];
      final validDays = days is int && days >= 1 && days <= 7 ? days : null;
      final validSessions =
          sessions is int && sessions >= 1 && sessions <= 14 ? sessions : null;
      final validJournals =
          journals is int && journals >= 1 && journals <= 14 ? journals : null;
      if (validDays != null || validSessions != null || validJournals != null) {
        setGoals(
          checkInDays: validDays,
          sessions: validSessions,
          journals: validJournals,
        );
        goalsRestored = true;
      }
    }

    _moods.sort((a, b) => a.time.compareTo(b.time));
    _journals.sort((a, b) => a.time.compareTo(b.time));
    _sessions.sort((a, b) => a.time.compareTo(b.time));
    notifyListeners();

    if (uid != null) {
      await syncCloudBackup();
    }

    return BackupRestoreResult(
      moodsAdded: moodsAdded,
      journalsAdded: journalsAdded,
      sessionsAdded: sessionsAdded,
      goalsRestored: goalsRestored,
    );
  }

  // ---------- Writing ----------

  /// [time] lets the Calendar add a check-in for an earlier day.
  void addMood(int mood, {String note = '', DateTime? time}) {
    final entryTime = time ?? DateTime.now();
    _moods.add(MoodEntry(time: entryTime, mood: mood, note: note));
    notifyListeners();

    final uid = _uid;
    if (uid != null) {
      FirestoreService.instance
          .addMood(uid, time: entryTime, mood: mood, note: note)
          .catchError((Object e) {
        debugPrint('Failed to save mood to Firestore: $e');
      });
    }
  }

  void addJournal({required String prompt, required String text}) {
    final entryTime = DateTime.now();
    _journals.add(
        JournalEntry(time: entryTime, prompt: prompt, text: text));
    notifyListeners();

    final uid = _uid;
    if (uid != null) {
      FirestoreService.instance
          .addJournal(uid, time: entryTime, prompt: prompt, text: text)
          .catchError((Object e) {
        debugPrint('Failed to save journal to Firestore: $e');
      });
    }
  }

  void addSession({required String module, required int seconds}) {
    final entryTime = DateTime.now();
    _sessions.add(
        SessionEntry(time: entryTime, module: module, seconds: seconds));
    notifyListeners();

    final uid = _uid;
    if (uid != null) {
      FirestoreService.instance
          .addSession(uid, time: entryTime, module: module, seconds: seconds)
          .catchError((Object e) {
        debugPrint('Failed to save session to Firestore: $e');
      });
    }
  }

  /// Used by Log out and Delete account.
  void clear() {
    _cancelSubscriptions();
    _uid = null;
    _lastBackupAt = null;
    _moods.clear();
    _journals.clear();
    _sessions.clear();
    _goalCheckInDays = 5;
    _goalSessions = 3;
    _goalJournals = 2;
    notifyListeners();
  }

  // ---------- Reading: today ----------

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

  // ---------- Reading: any day (used by the Calendar) ----------

  /// The mood of the LAST check-in on that day (0-4), or null if none.
  int? dayMood(DateTime day) {
    MoodEntry? last;
    for (final m in _moods) {
      if (_sameDay(m.time, day) && (last == null || m.time.isAfter(last.time))) {
        last = m;
      }
    }
    return last?.mood;
  }

  /// True if anything at all was logged on that day.
  bool hasEntries(DateTime day) =>
      _moods.any((m) => _sameDay(m.time, day)) ||
      _journals.any((j) => _sameDay(j.time, day)) ||
      _sessions.any((s) => s.seconds > 0 && _sameDay(s.time, day));

  /// Everything logged on that day, oldest first.
  List<LogItem> entriesOn(DateTime day) {
    final items = <LogItem>[];

    for (final m in _moods.where((m) => _sameDay(m.time, day))) {
      items.add(LogItem(
        time: m.time,
        kind: LogKind.mood,
        title: 'Mood check-in',
        subtitle: 'Mood: ${moodLabels[m.mood]}',
        detail: m.note,
      ));
    }
    // Journaling is recorded with 0 seconds, so it is skipped here and
    // shown through its journal entry below instead.
    for (final s in _sessions.where((s) => s.seconds > 0 && _sameDay(s.time, day))) {
      items.add(LogItem(
        time: s.time,
        kind: LogKind.session,
        title: s.module,
        subtitle: '${s.seconds ~/ 60} min, completed',
      ));
    }
    for (final j in _journals.where((j) => _sameDay(j.time, day))) {
      // .characters counts whole letters (not code units), so a cut can
      // never split an emoji or a Bangla conjunct in half.
      final firstLine = j.text.split('\n').first.characters;
      items.add(LogItem(
        time: j.time,
        kind: LogKind.journal,
        title: 'Journal entry',
        subtitle: firstLine.length > 40
            ? '${firstLine.take(40)}...'
            : firstLine.toString(),
        detail: '${j.prompt}\n\n${j.text}',
      ));
    }

    items.sort((a, b) => a.time.compareTo(b.time));
    return items;
  }

  // ---------- Averages and ranges (used by Insights) ----------

  /// Average mood (0-4) of ALL check-ins on that day, or null if none.
  double? moodAverageOn(DateTime day) {
    final list = _moods.where((m) => _sameDay(m.time, day)).toList();
    if (list.isEmpty) return null;
    return list.fold<int>(0, (sum, m) => sum + m.mood) / list.length;
  }

  static bool _inRange(DateTime t, DateTime start, int days) {
    final from = DateTime(start.year, start.month, start.day);
    final to = DateTime(start.year, start.month, start.day + days);
    return !t.isBefore(from) && t.isBefore(to);
  }

  /// Mood check-ins in the [days] days starting at [start].
  List<MoodEntry> moodsInRange(DateTime start, int days) =>
      _moods.where((m) => _inRange(m.time, start, days)).toList();

  /// How many different days had at least one check-in.
  int checkInDaysInRange(DateTime start, int days) => moodsInRange(start, days)
      .map((m) => DateTime(m.time.year, m.time.month, m.time.day))
      .toSet()
      .length;

  /// Finished breathing / meditation sessions (journaling is not counted here).
  int sessionsInRange(DateTime start, int days) => _sessions
      .where((s) => s.seconds > 0 && _inRange(s.time, start, days))
      .length;

  int sessionMinutesInRange(DateTime start, int days) =>
      _sessions
          .where((s) => s.seconds > 0 && _inRange(s.time, start, days))
          .fold<int>(0, (sum, s) => sum + s.seconds) ~/
      60;

  int journalsInRange(DateTime start, int days) =>
      _journals.where((j) => _inRange(j.time, start, days)).length;

  // ---------- Weekly goals ----------

  int get goalCheckInDays => _goalCheckInDays;
  int get goalSessions => _goalSessions;
  int get goalJournals => _goalJournals;

  void setGoals({int? checkInDays, int? sessions, int? journals}) {
    _goalCheckInDays = checkInDays ?? _goalCheckInDays;
    _goalSessions = sessions ?? _goalSessions;
    _goalJournals = journals ?? _goalJournals;
    notifyListeners();

    final uid = _uid;
    if (uid != null) {
      FirestoreService.instance
          .saveGoals(
            uid,
            checkInDays: _goalCheckInDays,
            sessions: _goalSessions,
            journals: _goalJournals,
          )
          .catchError((Object e) {
        debugPrint('Failed to save goals to Firestore: $e');
      });
    }
  }
}
