import 'package:flutter/material.dart';
import '../screens/guided_session_screen.dart';
import '../screens/journal_screen.dart';

/// The kinds of wellness module the app can create.
enum WellnessType { breathing, meditation, journaling }

/// The "product" every module must provide.
/// The Home screen only knows about THIS class, not the three below.
abstract class WellnessModule {
  const WellnessModule();

  String get title; // also used to record that it was done today
  String get durationLabel;
  IconData get icon;

  /// The screen that opens when the user taps the module.
  Widget buildScreen();
}

class BreathingModule extends WellnessModule {
  const BreathingModule();

  @override
  String get title => 'Breathing exercise';
  @override
  String get durationLabel => '3 min';
  @override
  IconData get icon => Icons.air;
  @override
  Widget buildScreen() => const GuidedSessionScreen(
        moduleName: 'Breathing exercise',
        intro: 'Breathe in slowly as the circle grows, and out as it shrinks.',
        durationsMinutes: [1, 3, 5],
        phaseSeconds: 4,
      );
}

class MeditationModule extends WellnessModule {
  const MeditationModule();

  @override
  String get title => 'Meditation';
  @override
  String get durationLabel => '10 min';
  @override
  IconData get icon => Icons.spa_outlined;
  @override
  Widget buildScreen() => const GuidedSessionScreen(
        moduleName: 'Meditation',
        intro:
            'Sit comfortably, close your eyes if you like, and follow the slow rhythm of the circle.',
        durationsMinutes: [5, 10, 15],
        phaseSeconds: 6,
      );
}

class JournalingModule extends WellnessModule {
  const JournalingModule();

  @override
  String get title => 'Journaling prompt';
  @override
  String get durationLabel => '5 min';
  @override
  IconData get icon => Icons.menu_book_outlined;
  @override
  Widget buildScreen() => const JournalScreen();
}

/// FACTORY PATTERN: one place that decides WHICH module object to create.
/// To add a new module later (for example "Gratitude"), add one enum value,
/// one class, and one line in create(). The Home screen needs no change.
class WellnessModuleFactory {
  WellnessModuleFactory._();

  static WellnessModule create(WellnessType type) {
    switch (type) {
      case WellnessType.breathing:
        return const BreathingModule();
      case WellnessType.meditation:
        return const MeditationModule();
      case WellnessType.journaling:
        return const JournalingModule();
    }
  }

  static List<WellnessModule> get all =>
      WellnessType.values.map(create).toList();
}
