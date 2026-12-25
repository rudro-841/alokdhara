import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart'
    show FirebaseFirestore, Settings;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'core/user_log_database.dart';
import 'core/user_session.dart';
import 'firebase_options.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/signup_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/auth_service.dart';

// Every Flutter app starts at main().
Future<void> main() async {
  // Ensure Flutter is initialized before Firebase.
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase using the generated configuration.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Keep offline cache enabled so mood logs and journals stay backed up
  // locally even when offline and sync automatically once reconnected.
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (_) {
    // Ignore on platforms where settings are already locked.
  }

  // Start the application.
  runApp(const AlokdharaApp());
}

class AlokdharaApp extends StatelessWidget {
  const AlokdharaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alokdhara',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),

      // Named routes for navigation.
      initialRoute: '/',
      routes: {
        '/': (context) => const AuthGate(),
        '/welcome': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/home': (context) => const MainShell(),
        '/edit-profile': (context) => const EditProfileScreen(),
      },
    );
  }
}

/// Decides whether to show the app (signed in) or the Welcome screen
/// (signed out), and keeps [userSession] in sync with Firebase Auth.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _authSub;
  User? _user;
  String? _lastUid;

  @override
  void initState() {
    super.initState();

    // In widget tests Firebase is not initialized; fall back to WelcomeScreen.
    if (Firebase.apps.isEmpty) {
      return;
    }

    _applyUser(AuthService.instance.currentUser, notifyUi: false);
    _authSub = AuthService.instance.authStateChanges.listen((user) {
      _applyUser(user, notifyUi: true);
    });
  }

  void _applyUser(User? user, {required bool notifyUi}) {
    final uid = user?.uid;

    if (user != null) {
      // If switching to a different account, clear stale local data first.
      if (_lastUid != null && _lastUid != uid) {
        userSession.clear();
        UserLogDatabase.instance.clear();
      }
      userSession.bindToUser(
        user.uid,
        authName: user.displayName,
        authEmail: user.email,
      );
      UserLogDatabase.instance.bindToUser(user.uid);
    } else if (_lastUid != null) {
      userSession.clear();
      UserLogDatabase.instance.clear();
    }

    _lastUid = uid;
    _user = user;

    if (notifyUi && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _user == null ? const WelcomeScreen() : const MainShell();
  }
}