import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firestore_service.dart';

/// Everything the app knows about the signed-in user, in ONE place.
/// Screens read from it, and when it changes they redraw automatically.
/// Synced with Cloud Firestore under `users/{uid}` when a user is signed in.
class UserSession extends ChangeNotifier {
  static const List<String> _validPronouns = [
    'Prefer not to say',
    'she/her',
    'he/him',
    'they/them',
  ];
  static const List<String> _validTones = ['Gentle', 'Balanced', 'Direct'];
  static const Set<String> _validHelps = {
    'Breathing',
    'Music',
    'Walking',
    'Journaling',
    'Talking to a friend',
    'Sleep',
  };

  String? _uid;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;

  // About you
  String _name = '';
  String _email = '';
  String _pronouns = 'Prefer not to say';
  String _age = '';
  int _avatarIndex = 0;

  // Emergency contact
  String _emergencyName = '';
  String _emergencyPhone = '';
  String _emergencyRelationship = '';

  // Care team
  String _doctorName = '';
  String _doctorContact = '';

  // Preferences
  String _language = 'English';
  String _tone = 'Gentle';
  Set<String> _helpsMe = {};
  bool _reminderOn = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 21, minute: 0);
  bool _shareMoodLogs = true;

  /// Background colors the user can pick for their avatar.
  static const List<Color> avatarColors = [
    Color(0xFFD9D0F0),
    Color(0xFFF5D5C8),
    Color(0xFFCDEBDD),
    Color(0xFFCFE3F5),
    Color(0xFFF2CFE0),
    Color(0xFFF0E2B8),
  ];

  String? get uid => _uid;
  String get name => _name;
  String get email => _email;
  String get pronouns => _pronouns;
  String get age => _age;
  int get avatarIndex => _avatarIndex;
  Color get avatarColor => avatarColors[_avatarIndex % avatarColors.length];

  String get emergencyName => _emergencyName;
  String get emergencyPhone => _emergencyPhone;
  String get emergencyRelationship => _emergencyRelationship;
  bool get hasEmergencyContact =>
      _emergencyName.isNotEmpty && _emergencyPhone.isNotEmpty;

  String get doctorName => _doctorName;
  String get doctorContact => _doctorContact;

  String get language => _language;
  String get tone => _tone;
  Set<String> get helpsMe => Set<String>.unmodifiable(_helpsMe);
  bool get reminderOn => _reminderOn;
  TimeOfDay get reminderTime => _reminderTime;
  bool get shareMoodLogs => _shareMoodLogs;

  /// What to show on screen. Falls back to "Friend" if no name is set yet.
  String get displayName => _name.isEmpty ? 'Friend' : _name;

  /// First letter, used in the round avatar.
  String get initial => displayName.characters.first.toUpperCase();

  // Small helper: trim a new text value, or keep the old one if none given.
  String _text(String? value, String current) =>
      value == null ? current : value.trim();

  static String _cap(String value, int maxLen) =>
      value.length <= maxLen ? value : value.substring(0, maxLen);

  /// Change any of the values. Pass only what changed.
  void update({
    String? name,
    String? email,
    String? pronouns,
    String? age,
    int? avatarIndex,
    String? emergencyName,
    String? emergencyPhone,
    String? emergencyRelationship,
    String? doctorName,
    String? doctorContact,
    String? language,
    String? tone,
    Set<String>? helpsMe,
    bool? reminderOn,
    TimeOfDay? reminderTime,
    bool? shareMoodLogs,
  }) {
    _name = _text(name, _name);
    _email = _text(email, _email);
    _pronouns = pronouns ?? _pronouns;
    _age = _text(age, _age);
    _avatarIndex = avatarIndex ?? _avatarIndex;
    _emergencyName = _text(emergencyName, _emergencyName);
    _emergencyPhone = _text(emergencyPhone, _emergencyPhone);
    _emergencyRelationship = _text(emergencyRelationship, _emergencyRelationship);
    _doctorName = _text(doctorName, _doctorName);
    _doctorContact = _text(doctorContact, _doctorContact);
    _language = language ?? _language;
    _tone = tone ?? _tone;
    if (helpsMe != null) _helpsMe = {...helpsMe};
    _reminderOn = reminderOn ?? _reminderOn;
    _reminderTime = reminderTime ?? _reminderTime;
    _shareMoodLogs = shareMoodLogs ?? _shareMoodLogs;
    notifyListeners(); // tell every listening screen to redraw
  }

  /// Sync basic identity fields from Firebase Auth without wiping other fields.
  void syncFromAuth({String? name, String? email}) {
    final trimmedName = name?.trim() ?? '';
    final trimmedEmail = email?.trim() ?? '';
    if (trimmedName.isNotEmpty) {
      _name = trimmedName;
    }
    if (trimmedEmail.isNotEmpty) {
      _email = trimmedEmail;
    }
    notifyListeners();
  }

  /// Serialize profile fields for Cloud Firestore (matching `firestore.rules`).
  Map<String, dynamic> toFirestoreMap() {
    final safePronouns = _validPronouns.contains(_pronouns)
        ? _pronouns
        : _validPronouns.first;
    final parsedAge = int.tryParse(_age.trim());
    final safeAge =
        (parsedAge != null && parsedAge >= 5 && parsedAge <= 120)
            ? '$parsedAge'
            : '';
    final safeTone = _validTones.contains(_tone) ? _tone : _validTones.first;
    final safeLanguage = _language.trim().isEmpty ? 'English' : _language.trim();
    final safeHelps = _helpsMe.where(_validHelps.contains).toList();

    return {
      'name': _cap(_name.trim(), 60),
      'email': _cap(_email.trim(), 254),
      'pronouns': safePronouns,
      'age': safeAge,
      'avatarIndex': _avatarIndex.clamp(0, avatarColors.length - 1),
      'emergencyName': _cap(_emergencyName.trim(), 60),
      'emergencyPhone': _cap(_emergencyPhone.trim(), 30),
      'emergencyRelationship': _cap(_emergencyRelationship.trim(), 50),
      'doctorName': _cap(_doctorName.trim(), 80),
      'doctorContact': _cap(_doctorContact.trim(), 100),
      'language': _cap(safeLanguage, 40),
      'tone': safeTone,
      'helpsMe': safeHelps,
      'reminderOn': _reminderOn,
      'reminderHour': _reminderTime.hour.clamp(0, 23),
      'reminderMinute': _reminderTime.minute.clamp(0, 59),
      'shareMoodLogs': _shareMoodLogs,
    };
  }

  /// Load profile fields from a Firestore document snapshot map.
  void applyFirestoreMap(Map<String, dynamic> data) {
    final remoteName = (data['name'] as String?)?.trim() ?? '';
    if (remoteName.isNotEmpty) {
      _name = remoteName;
    }
    final remoteEmail = (data['email'] as String?)?.trim() ?? '';
    if (remoteEmail.isNotEmpty) {
      _email = remoteEmail;
    }

    final pronouns = data['pronouns'];
    if (pronouns is String && _validPronouns.contains(pronouns)) {
      _pronouns = pronouns;
    }
    final ageVal = data['age'];
    if (ageVal is String) {
      final parsed = int.tryParse(ageVal.trim());
      _age = (parsed != null && parsed >= 5 && parsed <= 120) ? '$parsed' : '';
    } else if (ageVal is int && ageVal >= 5 && ageVal <= 120) {
      _age = '$ageVal';
    } else {
      _age = '';
    }
    final avatarIndex = data['avatarIndex'];
    if (avatarIndex is int &&
        avatarIndex >= 0 &&
        avatarIndex < avatarColors.length) {
      _avatarIndex = avatarIndex;
    }

    _emergencyName = (data['emergencyName'] as String?)?.trim() ?? '';
    _emergencyPhone = (data['emergencyPhone'] as String?)?.trim() ?? '';
    _emergencyRelationship =
        (data['emergencyRelationship'] as String?)?.trim() ?? '';
    _doctorName = (data['doctorName'] as String?)?.trim() ?? '';
    _doctorContact = (data['doctorContact'] as String?)?.trim() ?? '';

    final language = (data['language'] as String?)?.trim() ?? '';
    if (language.isNotEmpty) _language = language;

    final tone = data['tone'];
    if (tone is String && _validTones.contains(tone)) {
      _tone = tone;
    }

    final helps = data['helpsMe'];
    if (helps is List) {
      _helpsMe = helps
          .whereType<String>()
          .where(_validHelps.contains)
          .toSet();
    }

    final reminderOn = data['reminderOn'];
    if (reminderOn is bool) _reminderOn = reminderOn;

    final hour = data['reminderHour'];
    final minute = data['reminderMinute'];
    if (hour is int &&
        hour >= 0 &&
        hour <= 23 &&
        minute is int &&
        minute >= 0 &&
        minute <= 59) {
      _reminderTime = TimeOfDay(hour: hour, minute: minute);
    }

    final shareMoodLogs = data['shareMoodLogs'];
    if (shareMoodLogs is bool) _shareMoodLogs = shareMoodLogs;

    notifyListeners();
  }

  /// Start syncing this session live with `users/{uid}` in Cloud Firestore.
  void bindToUser(String uid, {String? authName, String? authEmail}) {
    if (_uid == uid && _profileSub != null) {
      syncFromAuth(name: authName, email: authEmail);
      return;
    }

    _profileSub?.cancel();
    _uid = uid;
    syncFromAuth(name: authName, email: authEmail);

    var ensuredDoc = false;
    _profileSub = FirestoreService.instance.watchProfile(uid).listen(
      (snap) {
        if (snap.exists && snap.data() != null) {
          applyFirestoreMap(snap.data()!);
        } else if (!ensuredDoc) {
          ensuredDoc = true;
          FirestoreService.instance
              .ensureProfileExists(uid, toFirestoreMap())
              .catchError((Object e) {
            debugPrint('Failed to create initial Firestore profile: $e');
          });
        }
      },
      onError: (Object e) {
        debugPrint('Firestore profile listener error: $e');
      },
    );
  }

  /// Persist the current profile state to Cloud Firestore.
  Future<void> saveToCloud() async {
    final uid = _uid;
    if (uid == null) return;
    await FirestoreService.instance.saveProfile(uid, toFirestoreMap());
  }

  /// Used by Log out and Delete account: detach listener and forget everything.
  void clear() {
    _profileSub?.cancel();
    _profileSub = null;
    _uid = null;
    _name = '';
    _email = '';
    _pronouns = 'Prefer not to say';
    _age = '';
    _avatarIndex = 0;
    _emergencyName = '';
    _emergencyPhone = '';
    _emergencyRelationship = '';
    _doctorName = '';
    _doctorContact = '';
    _language = 'English';
    _tone = 'Gentle';
    _helpsMe = {};
    _reminderOn = false;
    _reminderTime = const TimeOfDay(hour: 21, minute: 0);
    _shareMoodLogs = true;
    notifyListeners();
  }
}

/// One shared object for the whole app.
final UserSession userSession = UserSession();