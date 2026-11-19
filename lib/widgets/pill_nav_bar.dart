import 'package:flutter/material.dart';
import '../core/app_colors.dart';

class _NavItem {
  const _NavItem(this.icon, this.label);
  final IconData icon;
  final String label;
}

/// The floating purple navigation bar at the bottom.
class PillNavBar extends StatelessWidget {
  const PillNavBar({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    _NavItem(Icons.home_rounded, 'Home'),
    _NavItem(Icons.calendar_month_rounded, 'Calendar'),
    _NavItem(Icons.psychology_rounded, 'Companion'),
    _NavItem(Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_items.length, (i) {
            final selected = i == currentIndex;
            return Semantics(
              button: true,
              selected: selected,
              label: _items[i].label,
              excludeSemantics: true,
              child: InkResponse(
                onTap: () => onTap(i),
                radius: 30,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.whiteSoft : Colors.transparent,
                  ),
                  child: Icon(_items[i].icon, color: Colors.white, size: 24),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
