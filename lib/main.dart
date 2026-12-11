import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/signup_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/edit_profile_screen.dart';
// Every Flutter app starts at main().
void main() => runApp(const AlokdharaApp());

class AlokdharaApp extends StatelessWidget {
  const AlokdharaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alokdhara',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Named routes: a list of "address -> screen" so we can say
      // Navigator.pushNamed(context, '/login') instead of building screens by hand.
      initialRoute: '/',
      routes: {
        '/': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/home': (context) => const MainShell(),
        '/edit-profile': (context) => const EditProfileScreen(),
      },
    );
  }
}
