# Alokdhara (আলোকধারা)

**A calm mental health companion app, built with Flutter.**

Alokdhara ("stream of light" in Bangla) is a mobile app concept that helps people check in with their mood, build small wellness habits, and reach support quickly when they need it. This repository currently contains the **complete user interface**. The backend, database and AI features are planned but **not built yet** (see [Project status](#project-status)).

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

- **Welcome, log in and sign up** with form validation and a show/hide password button
- **Home** with a time-of-day greeting, live date and time, a five-face mood selector, today's wellness list, and a "Get help" banner
- **Calendar** with a week strip and a daily timeline
- **Companion** screen with a voice view (animated listening rings) and a typing chat view. The AI replies are placeholders.
- **Profile** with avatar, care team, emergency contact and settings
- **Edit profile** with avatar color, pronouns, age range, emergency contact, care team, companion tone, "what helps me", daily reminder time, change password and delete account
- **Get help sheet** that shows the user's emergency contact and number
- **Personalised name everywhere:** the name entered at sign-up or in Edit profile appears across the app
- **Calming design:** purple wave headers, floating navigation bar, a silent looping welcome animation, and motion that stops when the phone's "reduce motion" setting is on
- **Custom app icon and app name**

## Screens

| Screen | File |
|---|---|
| Welcome | `lib/screens/welcome_screen.dart` |
| Log in | `lib/screens/login_screen.dart` |
| Sign up | `lib/screens/signup_screen.dart` |
| App shell (4 tabs + bottom bar) | `lib/screens/main_shell.dart` |
| Home | `lib/screens/home_screen.dart` |
| Calendar | `lib/screens/calendar_screen.dart` |
| Companion | `lib/screens/companion_screen.dart` |
| Profile | `lib/screens/profile_screen.dart` |
| Edit profile | `lib/screens/edit_profile_screen.dart` |

_Add screenshots to `docs/screenshots/` and link them here._

## Project status

| Area | Status |
|---|---|
| UI for all main screens | Done |
| Navigation and form validation | Done |
| Shared user data (in memory) | Done |
| Database and real authentication | **Not started** |
| Saving data between app launches | **Not started** |
| AI companion | **Not started** (replies are placeholders) |
| Real phone calls from the help sheet | **Not started** (the number is shown, but not dialed) |
| Reminder notifications | **Not started** (the time is stored only) |
| Translation to Bangla | **Not started** |
| Doctor / care team view | **Not started** |

What this means today: signing up or editing your profile updates the app while it is running, but **everything is lost when the app closes**, and any valid-looking email and password will log you in.

## Tech stack

- [Flutter](https://flutter.dev) and Dart (Dart SDK 3.5 or newer, see `pubspec.yaml`)
- [`video_player`](https://pub.dev/packages/video_player) for the welcome animation
- [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) (dev dependency) for the app icon
- Material 3 with a custom theme
- No state management package. A small shared `UserSession` object (`ChangeNotifier`) is used instead.

## Getting started

### Requirements
- Flutter SDK installed and on your PATH (check with `flutter doctor`)
- Android Studio or VS Code with the Flutter plugin
- An Android phone, an emulator, or Chrome

### Run the app
```bash
git clone https://github.com/rudro-841/alokdhara.git
cd alokdhara
flutter pub get
flutter run
```

To run in Chrome instead of a phone:
```bash
flutter run -d chrome
```

### Useful commands
```bash
flutter analyze        # check the code for problems
flutter test           # run the tests
dart run flutter_launcher_icons   # regenerate the app icon
```

### Tip: skip login while developing
If `lib/main.dart` contains the `kSkipLogin` switch, set it to `true` to open straight on the Home screen with test data. **Set it back to `false` before committing.**

## Project structure

```
lib/
├── main.dart                 App entry point, theme and routes
├── core/
│   ├── app_assets.dart       Paths of images and videos
│   ├── app_colors.dart       All colors in one place
│   ├── app_theme.dart        Global look of the app
│   ├── user_session.dart     Shared user data (name, contacts, preferences)
│   └── validators.dart       Form checks (email, password, phone, name)
├── screens/                  One file per full page
└── widgets/                  Reusable building blocks
    ├── app_card.dart         White rounded card
    ├── app_text_field.dart   Labeled text box with password toggle
    ├── brand_header.dart     Logo, name and tagline
    ├── help_sheet.dart       "Get help" bottom sheet
    ├── live_clock.dart       Self-updating date and time
    ├── mood_selector.dart    Five mood faces
    ├── pill_nav_bar.dart     Floating bottom navigation
    ├── primary_button.dart   Pill-shaped button
    ├── wave_header.dart      Purple wavy page header
    └── welcome_video.dart    Silent looping welcome animation
assets/
├── images/                   Illustrations
├── videos/                   Welcome animation (no audio)
└── icon/                     App icon source images
```

## How the app works

- **Navigation:** named routes in `main.dart` (`/`, `/login`, `/signup`, `/home`, `/edit-profile`). After login, `MainShell` shows four tabs (Home, Calendar, Companion, Profile) using an `IndexedStack`, so each tab keeps its state.
- **Shared data:** `userSession` (in `core/user_session.dart`) holds the user's details. It extends `ChangeNotifier`, and screens that show user data wrap that part in a `ListenableBuilder`. When Edit profile calls `userSession.update(...)`, every listening screen redraws.
- **Reusable widgets:** colors, buttons, cards and headers live in `core/` and `widgets/`, so a visual change is made once.
- **Accessibility:** touch targets are at least 44 px, controls have semantic labels, and animations pause when the device asks to reduce motion.

## Troubleshooting

- **Android build fails with "Could not close incremental caches":** add `kotlin.incremental=false` to `android/gradle.properties` (not `gradle-wrapper.properties`), then run `flutter clean` and `flutter run`. If the project and Flutter's package cache are on different drives, try setting the `PUB_CACHE` environment variable to a folder on the same drive as the project.
- **Edge fails to launch:** use `flutter run -d web-server` and open the printed address in your browser, or use Chrome.
- **New package or asset is not found:** stop the app completely and run it again. Hot reload does not pick these up.
- **Old app icon still showing:** uninstall the app from the phone and run it again.
- **`pubspec.yaml` error "Unexpected child":** check indentation. Top-level sections such as `flutter:` and `flutter_launcher_icons:` start at the left edge, and their contents use two spaces.

## Roadmap

- [ ] Database and real authentication (sign up, log in, password reset, email verification)
- [ ] Save mood check-ins and show them in the calendar
- [ ] Keep the profile between launches
- [ ] Real emergency calling (`url_launcher`) with verified local numbers
- [ ] Reminder notifications
- [ ] AI companion chat, with safeguards and professional review of its questions and crisis behavior
- [ ] Emergency contact setup flow and crisis screen
- [ ] Care team / doctor view, with explicit and revocable sharing
- [ ] Wellness modules (breathing, meditation, journaling)
- [ ] Bangla translation
- [ ] Empty, loading and error states
- [ ] Automated tests for the main flows

## Privacy and safety notes

- The app asks only for a name or nickname, an email and a password. Optional fields such as pronouns and age range can be left as "Prefer not to say".
- The app does not collect diagnoses, medications or medical history. This is deliberate, so it does not hold more sensitive data than it needs.
- When a database is added, each user's data must be readable only by that user, and data shared with a care team must be opt-in, specific and revocable. The emergency contact's phone number is another person's personal data and needs the same care.
- The emergency numbers in `help_sheet.dart` are marked `[NUMBER]` and must be replaced with real, verified numbers. Test any calling feature before anyone relies on it.
- Do not commit secrets such as API keys, passwords or `.env` files.

## Author

**Rudro** — Computer Science student, Eastern University, Bangladesh.
Built as a Software Engineering project.

## License

See the [LICENSE](LICENSE) file.