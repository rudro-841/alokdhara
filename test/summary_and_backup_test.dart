import 'package:alokdhara/core/user_log_database.dart';
import 'package:alokdhara/core/week_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final db = UserLogDatabase.instance;

  setUp(() {
    db.clear();
  });

  tearDown(() {
    db.clear();
  });

  test('PeriodSummary builds daily, weekly, and monthly summaries with mood notes', () {
    final anchor = DateTime(2026, 12, 25);

    db.addMood(4, note: 'Morning walk', time: DateTime(2026, 12, 25, 9, 30));
    db.addMood(2, note: 'Busy afternoon', time: DateTime(2026, 12, 20, 14, 0));
    db.addMood(3, note: 'Earlier month', time: DateTime(2026, 12, 2, 10, 0));
    db.addJournal(prompt: 'Reflection', text: 'Secret journal entry');

    final daily = PeriodSummary.forPeriod(
      SummaryPeriod.daily,
      anchorDate: anchor,
    );
    expect(daily.checkIns, 1);
    expect(daily.averageMoodLabel, 'Great');
    expect(daily.breakdownRows.single.note, 'Morning walk');
    expect(daily.toText(), contains('Alokdhara daily summary'));
    expect(daily.toText(), contains('Morning walk'));
    expect(daily.toText(), isNot(contains('Secret journal entry')));

    final weekly = PeriodSummary.forPeriod(
      SummaryPeriod.weekly,
      anchorDate: anchor,
    );
    expect(weekly.checkIns, 2);
    expect(weekly.daysLogged, 2);
    expect(weekly.toText(), contains('Alokdhara weekly summary'));
    expect(weekly.toText(), contains('Morning walk'));
    expect(weekly.toText(), contains('Busy afternoon'));

    final monthly = PeriodSummary.forPeriod(
      SummaryPeriod.monthly,
      anchorDate: anchor,
    );
    expect(monthly.checkIns, 3);
    expect(monthly.daysLogged, 3);
    expect(monthly.rangeLabel, 'December 2026');
    expect(monthly.toText(), contains('Alokdhara monthly summary'));
    expect(monthly.toText(), contains('Earlier month'));
    expect(monthly.toText(), isNot(contains('Secret journal entry')));
  });

  test('JSON backup exports and restores moods, journals, sessions, and goals without duplicates', () async {
    db.addMood(3, note: 'Felt calm', time: DateTime(2026, 12, 25, 8, 15));
    db.addJournal(prompt: 'What went well?', text: 'Morning walk');
    db.addSession(module: 'Breathing exercise', seconds: 180);
    db.setGoals(checkInDays: 6, sessions: 4, journals: 3);

    final backupJson = db.exportBackupJson();
    expect(backupJson, contains('Felt calm'));
    expect(backupJson, contains('Morning walk'));
    expect(backupJson, contains('Breathing exercise'));

    db.clear();
    expect(db.moods, isEmpty);
    expect(db.journals, isEmpty);
    expect(db.sessions, isEmpty);

    final firstRestore = await db.importBackupJson(backupJson);
    expect(firstRestore.moodsAdded, 1);
    expect(firstRestore.journalsAdded, 1);
    expect(firstRestore.sessionsAdded, 1);
    expect(firstRestore.goalsRestored, isTrue);
    expect(db.moods.single.note, 'Felt calm');
    expect(db.journals.single.text, 'Morning walk');
    expect(db.sessions.single.seconds, 180);
    expect(db.goalCheckInDays, 6);

    // Restoring the same backup again should not duplicate entries.
    final secondRestore = await db.importBackupJson(backupJson);
    expect(secondRestore.totalAdded, 0);
    expect(db.moods.length, 1);
    expect(db.journals.length, 1);
    expect(db.sessions.length, 1);
  });
}
