import 'package:cloud_firestore/cloud_firestore.dart';

/// Single point of access for all Cloud Firestore reads and writes.
///
/// Data layout (all strictly scoped to the signed-in user):
///   users/{uid}                  -> profile, emergency contact, care team, preferences
///   users/{uid}/settings/goals   -> weekly goals
///   users/{uid}/moods/{id}       -> mood check-ins
///   users/{uid}/journals/{id}    -> journal entries
///   users/{uid}/sessions/{id}    -> completed wellness sessions
class FirestoreService {
  FirestoreService._();

  static final FirestoreService instance = FirestoreService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _goalsDoc(String uid) =>
      _userDoc(uid).collection('settings').doc('goals');

  DocumentReference<Map<String, dynamic>> _backupDoc(String uid) =>
      _userDoc(uid).collection('settings').doc('backup');

  CollectionReference<Map<String, dynamic>> _moodsCol(String uid) =>
      _userDoc(uid).collection('moods');

  CollectionReference<Map<String, dynamic>> _journalsCol(String uid) =>
      _userDoc(uid).collection('journals');

  CollectionReference<Map<String, dynamic>> _sessionsCol(String uid) =>
      _userDoc(uid).collection('sessions');

  // Safely cap string lengths to stay within Firestore security rule bounds.
  static String _cap(String value, int maxLen) =>
      value.length <= maxLen ? value : value.substring(0, maxLen);

  // ---------- Profile ----------

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile(String uid) =>
      _userDoc(uid).snapshots();

  Future<void> saveProfile(String uid, Map<String, dynamic> profileData) async {
    await _userDoc(uid).set({
      ...profileData,
      'uid': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> ensureProfileExists(
    String uid,
    Map<String, dynamic> initialData,
  ) async {
    final snap = await _userDoc(uid).get();
    if (!snap.exists) {
      await saveProfile(uid, initialData);
    }
  }

  // ---------- Weekly goals ----------

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchGoals(String uid) =>
      _goalsDoc(uid).snapshots();

  Future<void> saveGoals(
    String uid, {
    required int checkInDays,
    required int sessions,
    required int journals,
  }) async {
    await _goalsDoc(uid).set({
      'uid': uid,
      'checkInDays': checkInDays.clamp(1, 7),
      'sessions': sessions.clamp(1, 14),
      'journals': journals.clamp(1, 14),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------- Moods ----------

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMoods(String uid) =>
      _moodsCol(uid).orderBy('time').snapshots();

  Future<void> addMood(
    String uid, {
    required DateTime time,
    required int mood,
    required String note,
  }) async {
    await _moodsCol(uid).add({
      'uid': uid,
      'time': Timestamp.fromDate(time),
      'mood': mood.clamp(0, 4),
      'note': _cap(note.trim(), 500),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------- Journals ----------

  Stream<QuerySnapshot<Map<String, dynamic>>> watchJournals(String uid) =>
      _journalsCol(uid).orderBy('time').snapshots();

  Future<void> addJournal(
    String uid, {
    required DateTime time,
    required String prompt,
    required String text,
  }) async {
    await _journalsCol(uid).add({
      'uid': uid,
      'time': Timestamp.fromDate(time),
      'prompt': _cap(prompt.trim(), 300),
      'text': _cap(text.trim(), 10000),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------- Wellness sessions ----------

  Stream<QuerySnapshot<Map<String, dynamic>>> watchSessions(String uid) =>
      _sessionsCol(uid).orderBy('time').snapshots();

  Future<void> addSession(
    String uid, {
    required DateTime time,
    required String module,
    required int seconds,
  }) async {
    await _sessionsCol(uid).add({
      'uid': uid,
      'time': Timestamp.fromDate(time),
      'module': _cap(module.trim(), 60),
      'seconds': seconds.clamp(0, 86400),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------- Backup status & verification ----------

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchBackupMeta(String uid) =>
      _backupDoc(uid).snapshots();

  /// Waits for any queued local Firestore writes to reach the server and
  /// records a backup verification receipt under `users/{uid}/settings/backup`.
  Future<DateTime> recordBackupSnapshot(
    String uid, {
    required int moodCount,
    required int journalCount,
    required int sessionCount,
  }) async {
    await _backupDoc(uid).set({
      'uid': uid,
      'moodCount': moodCount.clamp(0, 100000),
      'journalCount': journalCount.clamp(0, 100000),
      'sessionCount': sessionCount.clamp(0, 100000),
      'lastBackupAt': FieldValue.serverTimestamp(),
    });
    await _db.waitForPendingWrites();
    return DateTime.now();
  }

  // ---------- Account deletion cleanup ----------

  /// Deletes all subcollection documents and the user profile document.
  /// Must be called while the user is still authenticated (before user.delete()).
  Future<void> deleteAllUserData(String uid) async {
    await _deleteCollection(_moodsCol(uid));
    await _deleteCollection(_journalsCol(uid));
    await _deleteCollection(_sessionsCol(uid));
    await _goalsDoc(uid).delete();
    await _backupDoc(uid).delete();
    await _userDoc(uid).delete();
  }

  Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> col,
  ) async {
    const batchLimit = 400;
    while (true) {
      final snap = await col.limit(batchLimit).get();
      if (snap.docs.isEmpty) break;
      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (snap.docs.length < batchLimit) break;
    }
  }
}
