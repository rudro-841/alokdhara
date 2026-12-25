# Alokdhara (আলোকধারা)

**A calm mental health companion app, built with Flutter and Firebase.**

Alokdhara ("stream of light" in Bangla) is a mobile app that helps people check in with their mood, build small wellness habits, keep private journals backed up safely, and reach support quickly when they need it. It includes the full Flutter UI, Firebase Authentication, and live Cloud Firestore persistence with owner-only security rules. Remaining items such as the live AI companion model, real phone dialing, and push reminder notifications are tracked in the [Roadmap](#roadmap).

> **Important:** Alokdhara is a student project. It is not a medical device and is not a substitute for professional care. The emergency numbers in the app are placeholders and must be replaced with verified local numbers before anyone relies on them.

---

## Table of contents
- [Features](#features)
- [Screens](#screens)
- [Project status](#project-status)
- [Tech stack](#tech-stack)
- [Getting started](#getting-started)
- [Project structure](#project-structure)
- [How the app works](#how-the-app-works)
- [Troubleshooting](#troubleshooting)
- [Roadmap](#roadmap)
- [Privacy and safety notes](#privacy-and-safety-notes)
- [Author](#author)

---

## Features

- **Firebase Authentication end-to-end:** Welcome, Log In, Sign Up (full profile setup with fixed numeric age, mandatory emergency contact, and Yes/No doctor/therapist toggle), Forgot Password email reset, persistent sessions via `AuthGate`, Change Password (with re-authentication), Log Out, and permanent Account Deletion (cleaning up Firestore data first).
- **Cloud Firestore persistence & offline cache:** User profile, emergency contact, care team, preferences, mood check-ins, journal entries, wellness sessions, and weekly goals all sync live to Cloud Firestore under `users/{uid}` with unlimited local offline caching.
- **Logs & mood journal backup:** Dedicated **Backup & data** screen with cloud sync verification, last backup timestamp, complete personal JSON backup export (including mood notes and journal text), in-app backup preview, and deduplicated JSON restore.
- **Home:** Time-of-day greeting, live date and time, daily stats (streak, check-ins today, mindful minutes), five-face mood selector with optional note, today's wellness checklist, and a "Get help" banner.
- **Wellness modules:** Guided breathing exercise and meditation timer with animated breathing circle (respects reduce-motion), plus daily journaling prompts with full entry history.
- **Calendar & Insights:** Week strip, month grid, daily timeline, backdated mood check-ins, 7-day / 30-day mood trend chart, and editable weekly goals.
- **Daily, Weekly & Monthly summary previews:** Clean visual summaries across any day, week, or month with a 3-way segmented switcher, date navigation (plus one-tap jump back to today/current period), average mood overview with logged-days progress and a 2×2 metric grid, proportional mood mix bar, structured breakdown showing optional short mood notes beside check-ins, collapsible exact text preview, one-tap copy, and a care team shortcut — while never including private journal text or companion chats.
- **Companion:** Starts with a **Chat or Talk** chooser so you pick your preferred mode up front (with quick switching between modes). Talk mode uses `speech_to_text` (dictation mode with up to 3 minutes per turn, an 8-second pause tolerance, live timer, and animated listening rings) and `flutter_tts` for spoken replies (AI replies are currently placeholders).
- **Profile & Edit Profile:** Calm profile dashboard with journey stats (day streak, check-ins, mindful minutes — keeping private journals separate from the profile screen), fixed numeric age badge, emergency contact, care team (with Yes/No doctor option), comfort preferences, backup & summaries shortcuts, and **section-focused editing** so every edit action opens only that specific section (`About`, `Emergency contact`, `Care team`, `Comfort preferences`, `Daily reminder`, `Language`, or `Account & security`), plus change password and delete account.
- **Calming & accessible design:** Purple wave headers, floating navigation bar, silent looping welcome video, reduce-motion support, and Bangla-safe `.characters` text handling.

## Screens

| Screen | File |
|---|---|
| Welcome | `lib/screens/welcome_screen.dart` |
| Log in | `lib/screens/login_screen.dart` |
| Sign up (full onboarding) | `lib/screens/signup_screen.dart` |
| App shell (4 tabs + bottom bar) | `lib/screens/main_shell.dart` |
| Home | `lib/screens/home_screen.dart` |
| Guided breathing & meditation | `lib/screens/guided_session_screen.dart` |
| Journaling prompt | `lib/screens/journal_screen.dart` |
| Calendar | `lib/screens/calendar_screen.dart` |
| Insights (mood trends & weekly goals) | `lib/screens/insights_view.dart` |
| Daily / Weekly / Monthly summary preview (mood mix, notes & copyable text) | `lib/screens/care_summary_screen.dart` |
| Backup & data (cloud sync + JSON export/restore) | `lib/screens/backup_screen.dart` |
| Companion (Chat/Talk chooser, extended voice & text chat) | `lib/screens/companion_screen.dart` |
| Profile | `lib/screens/profile_screen.dart` |
| Edit profile (section-focused or full view) | `lib/screens/edit_profile_screen.dart` |

_Add screenshots to `docs/screenshots/` and link them here._

## Project status

| Area | Status |
|---|---|
| UI for all main screens | Done |
| Navigation and form validation | Done |
| Firebase Authentication (sign up, log in, reset/change password, delete account) | Done |
| Cloud Firestore persistence & offline cache (`users/{uid}`) | Done |
| Firestore owner-only security rules (`firestore.rules`) | Done (prototype — review before production) |
| Wellness modules (breathing, meditation, journaling) | Done |
| Calendar, Insights, mood trends & weekly goals | Done |
| Daily, Weekly & Monthly visual summary previews (with mood notes) | Done |
| Logs & mood journal backup (cloud verification + JSON export/restore) | Done |
| Companion Chat/Talk chooser, extended voice listening & TTS (`speech_to_text` / `flutter_tts`) | Done |
| AI companion backend (replacing placeholder replies) | **Not started** |
| Real phone calls from the help sheet (`url_launcher`) | **Not started** (number is shown, not dialed) |
| Local/push reminder notifications | **Not started** (time is stored only) |
| Bangla translation | **Not started** |
| Doctor / care team direct portal | **Not started** (summaries can be previewed and copied) |

## Tech stack

- [Flutter](https://flutter.dev) and Dart (Dart SDK 3.5 or newer, see `pubspec.yaml`)
- [Firebase Core](https://pub.dev/packages/firebase_core), [Firebase Auth](https://pub.dev/packages/firebase_auth), and [Cloud Firestore](https://pub.dev/packages/cloud_firestore)
- [`video_player`](https://pub.dev/packages/video_player) for the welcome animation
- [`speech_to_text`](https://pub.dev/packages/speech_to_text) and [`flutter_tts`](https://pub.dev/packages/flutter_tts) for voice companion mode
- [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) (dev dependency) for the app icon
- Material 3 with a custom theme
- Lightweight state management via `ChangeNotifier` (`UserSession` and `UserLogDatabase`) + `ListenableBuilder`

## Getting started

### Requirements
- Flutter SDK installed and on your PATH (check with `flutter doctor`)
- Android Studio or VS Code with the Flutter plugin
- An Android phone or emulator (Firebase is currently configured for Android in `lib/firebase_options.dart`)
- Firebase project with **Email/Password** enabled under Authentication and Cloud Firestore enabled

### Run the app
```bash
git clone https://github.com/rudro-841/alokdhara.git
cd alokdhara
flutter pub get
flutter run
```

### Useful commands
```bash
flutter analyze                                # check the code for problems
flutter test                                   # run unit and widget tests
dart run flutter_launcher_icons                # regenerate the app icon
npx -y firebase-tools@latest deploy --only firestore   # deploy Firestore rules & indexes
```

## Project structure

```
lib/
├── main.dart                     App entry point, Firebase init, offline cache & AuthGate
├── firebase_options.dart         FlutterFire configuration (Android)
├── core/
│   ├── app_assets.dart           Paths of images and videos
│   ├── app_colors.dart           All colors in one place
│   ├── app_theme.dart            Global look of the app
│   ├── date_helpers.dart         Shared date & month helpers
│   ├── user_log_database.dart    Moods, journals, sessions, goals & backup/restore (Firestore-synced)
│   ├── user_session.dart         Signed-in user profile & preferences (Firestore-synced)
│   ├── validators.dart           Form checks (name, email, password, age, optional/required phone)
│   └── week_summary.dart         PeriodSummary for Daily, Weekly & Monthly previews
├── services/
│   ├── auth_service.dart         Firebase Auth operations & friendly error mapping
│   └── firestore_service.dart    Cloud Firestore reads, writes, backup receipt & account cleanup
├── wellness/
│   └── wellness_module.dart      Factory pattern for Breathing, Meditation & Journaling modules
├── screens/                      One file per full page
└── widgets/                      Reusable building blocks
    ├── app_card.dart             White rounded card
    ├── app_text_field.dart       Labeled text box with password toggle & read-only support
    ├── brand_header.dart         Logo, name and tagline
    ├── help_sheet.dart           "Get help" bottom sheet
    ├── live_clock.dart           Self-updating date and time
    ├── mood_selector.dart        Five mood faces
    ├── mood_trend_chart.dart     7-day / 30-day mood chart
    ├── pill_nav_bar.dart         Floating bottom navigation
    ├── primary_button.dart       Pill-shaped button
    ├── wave_header.dart          Purple wavy page header
    └── welcome_video.dart        Silent looping welcome animation
firestore.rules                   Owner-only Cloud Firestore security rules
firestore.indexes.json            Cloud Firestore index configuration
firebase.json                     FlutterFire & Firestore CLI configuration
assets/
├── images/                       Illustrations
├── videos/                       Welcome animation (no audio)
└── icon/                         App icon source images
test/
├── widget_test.dart              Welcome screen smoke test
└── summary_and_backup_test.dart  Unit tests for period summaries & JSON backup/restore
```

## How the app works

- **Auth & Navigation:** `main.dart` initializes Firebase, enables unlimited Firestore offline persistence, and mounts `AuthGate` on `'/'`. Signed-in users go straight to `MainShell` (4 tabs via `IndexedStack`: Home, Calendar, Companion, Profile); signed-out users see `WelcomeScreen`.
- **Cloud Firestore layout:** All user data is isolated under `users/{uid}`:
  - `users/{uid}` — profile, avatar, emergency contact, care team, and preferences
  - `users/{uid}/settings/goals` — weekly check-in, session, and journal goals
  - `users/{uid}/settings/backup` — last verified cloud backup receipt
  - `users/{uid}/moods/{id}`, `journals/{id}`, `sessions/{id}` — time-ordered logs
- **State & Design Patterns:** `UserSession` and `UserLogDatabase` use Singleton + Observer (`ChangeNotifier`) so screens update automatically via `ListenableBuilder`. Wellness modules use the Factory pattern (`WellnessModuleFactory`).
- **Accessibility:** Touch targets are at least 44 px, controls have semantic labels, animations pause when reduce-motion is enabled, and text slicing uses `.characters` for safe Bangla & emoji rendering.

## Troubleshooting

- **Android build fails with "Could not close incremental caches":** add `kotlin.incremental=false` to `android/gradle.properties` (not `gradle-wrapper.properties`), then run `flutter clean` and `flutter run`. If the project and Flutter's package cache are on different drives, try setting the `PUB_CACHE` environment variable to a folder on the same drive as the project.
- **Web / iOS / Windows throws `UnsupportedError` on startup:** `lib/firebase_options.dart` is currently generated for Android only. Run `flutterfire configure` to add other platforms.
- **Firestore permission denied:** make sure you are signed in and have deployed `firestore.rules` with `npx -y firebase-tools@latest deploy --only firestore:rules`.
- **New package or asset is not found:** stop the app completely and run it again. Hot reload does not pick these up.
- **Old app icon still showing:** uninstall the app from the phone and run it again.

## Roadmap

- [x] Firebase Authentication (sign up, log in, password reset, change password, account deletion)
- [x] Cloud Firestore persistence for profile, moods, journals, sessions, and goals
- [x] Wellness modules (breathing, meditation, journaling)
- [x] Calendar, Insights, mood trends, and weekly goals
- [x] Daily, Weekly & Monthly visual summary previews with mood notes
- [x] Companion Chat/Talk chooser and extended voice listening mode
- [x] Profile dashboard with fixed numeric age and section-focused editing
- [x] Logs & mood journal backup (cloud verification + JSON export/restore)
- [ ] Real emergency calling (`url_launcher`) with verified local numbers
- [ ] Reminder notifications (`flutter_local_notifications`)
- [ ] AI companion chat, with safeguards and professional review of its questions and crisis behavior
- [ ] Care team / doctor direct sharing portal, with explicit and revocable consent
- [ ] Bangla translation
- [ ] Multi-platform Firebase configuration (iOS / Web)
- [ ] Expanded automated widget & integration tests

## Privacy and safety notes

- The app does not collect diagnoses, medications, or medical history. Optional fields such as pronouns and care team can be skipped or set to "Prefer not to say".
- **Strict user isolation:** Prototype Firestore security rules (`firestore.rules`) enforce owner-only reads and writes (`request.auth.uid == userId`), default-deny on all other paths, and schema/size validation on all documents. Review and test these rules thoroughly before any public release.
- **Care summaries vs. personal backups:** Shareable Daily/Weekly/Monthly summaries deliberately exclude private journal text and companion chat messages (while showing optional short mood check-in notes). Full JSON backups in **Backup & data** *do* include private journal text and mood notes, so store exported copies securely.
- **Account deletion** re-authenticates the user, deletes all Firestore subcollections and profile documents, and permanently deletes the Firebase Auth account.
- The emergency numbers in `lib/widgets/help_sheet.dart` are marked `[NUMBER]` and must be replaced with real, verified numbers before anyone relies on them.
- Do not commit private secrets such as service account keys or `.env` files.

## Author

**Rudro** — Computer Science student, Eastern University, Bangladesh.
Built as a Android and Web Development project.

## License

See the [LICENSE](LICENSE) file.
