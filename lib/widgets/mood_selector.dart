import 'package:flutter/material.dart';
import '../core/app_colors.dart';

/// Five tappable mood faces. The parent screen remembers which one is picked.
class MoodSelector extends StatelessWidget {
  const MoodSelector({super.key, required this.selected, required this.onChanged});

  final int? selected; // index 0-4, or null if nothing is picked yet
  final ValueChanged<int> onChanged; // called with the tapped index

  static const _icons = [
    Icons.sentiment_very_dissatisfied,
    Icons.sentiment_dissatisfied,
    Icons.sentiment_neutral,
    Icons.sentiment_satisfied,
    Icons.sentiment_very_satisfied,
  ];
  static const _labels = ['Low', 'Meh', 'Okay', 'Good', 'Great'];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(_icons.length, (i) {
        final isSelected = selected == i;
        return Semantics(
          button: true,
          selected: isSelected,
          label: 'Mood: ${_labels[i]}',
          excludeSemantics: true,
          child: Material(
            color: isSelected ? AppColors.primary : AppColors.lavender,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onChanged(i),
              child: SizedBox(
                width: 56,
                height: 72,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_icons[i],
                        size: 28,
                        color: isSelected ? Colors.white : AppColors.primaryDark),
                    const SizedBox(height: 4),
                    Text(
                      _labels[i],
                      style: TextStyle(
                          fontSize: 12,
                          color: isSelected ? Colors.white : AppColors.textDark),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
