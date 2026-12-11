import 'package:flutter/material.dart';

/// Everything the app knows about the signed-in user, in ONE place.
/// Screens read from it, and when it changes they redraw automatically.
/// (Later, your database will fill this in when the user logs in.)
class UserSession extends ChangeNotifier {
  // About you
  String _name = '';
  String _email = '';
  String _pronouns = 'Prefer not to say';
  String _ageRange = 'Prefer not to say';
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

  /// Background colors the user can pick for their avatar.
  static const List<Color> avatarColors = [
    Color(0xFFD9D0F0),
    Color(0xFFF5D5C8),
    Color(0xFFCDEBDD),
    Color(0xFFCFE3F5),
    Color(0xFFF2CFE0),
    Color(0xFFF0E2B8),
  ];

  String get name => _name;
  String get email => _email;
  String get pronouns => _pronouns;
  String get ageRange => _ageRange;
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

  /// What to show on screen. Falls back to "Friend" if no name is set yet.
  String get displayName => _name.isEmpty ? 'Friend' : _name;

  /// First letter, used in the round avatar.
  String get initial => displayName.characters.first.toUpperCase();

  // Small helper: trim a new text value, or keep the old one if none given.
  String _text(String? value, String current) =>
      value == null ? current : value.trim();

  /// Change any of the values. Pass only what changed.
  void update({
    String? name,
    String? email,
    String? pronouns,
    String? ageRange,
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
  }) {
    _name = _text(name, _name);
    _email = _text(email, _email);
    _pronouns = pronouns ?? _pronouns;
    _ageRange = ageRange ?? _ageRange;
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
    notifyListeners(); // tell every listening screen to redraw
  }

  /// Used by Log out and Delete account: forget everything.
  void clear() {
    _name = '';
    _email = '';
    _pronouns = 'Prefer not to say';
    _ageRange = 'Prefer not to say';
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
    notifyListeners();
  }
}

/// One shared object for the whole app (simplest approach for now).
final UserSession userSession = UserSession();