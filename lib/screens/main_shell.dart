import 'package:flutter/material.dart';
import '../widgets/pill_nav_bar.dart';
import 'calendar_screen.dart';
import 'companion_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// The "frame" shown after login: the 4 tab screens + the bottom bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0; // which tab is open

  final _pages = const [
    HomeScreen(),
    CalendarScreen(),
    CompanionScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps all tabs alive, so a half-typed chat is not lost
      // when you switch tabs.
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar:
          PillNavBar(currentIndex: _index, onTap: (i) => setState(() => _index = i)),
    );
  }
}
