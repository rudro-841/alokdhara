import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/date_helpers.dart';

/// A bar chart of mood per day. Taller and darker = better mood.
/// A small hollow dot means nothing was logged that day.
class MoodTrendChart extends StatelessWidget {
  const MoodTrendChart({super.key, required this.days, required this.values});

  final List<DateTime> days; // oldest first
  final List<double?> values; // 0 (Low) to 4 (Great), or null for no data

  static const _moodColors = [
    Color(0xFFE8E0F6),
    Color(0xFFD5C9EE),
    Color(0xFFC3B2E6),
    Color(0xFFA78FDA),
    Color(0xFF6A56A5),
  ];
  static const _chartHeight = 110.0;

  @override
  Widget build(BuildContext context) {
    final many = days.length > 10; // 30-day view: thinner bars, fewer labels

    return SizedBox(
      height: _chartHeight + 24,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(days.length, (i) {
          final value = values[i];
          final showLabel = !many || i % 5 == 0 || i == days.length - 1;
          final label = many
              ? '${days[i].day}'
              : weekdayShort[days[i].weekday - 1].substring(0, 1);

          return Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: many ? 1 : 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (value == null)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.textMuted),
                      ),
                    )
                  else
                    Container(
                      height: 14 + (_chartHeight - 14) * (value / 4),
                      decoration: BoxDecoration(
                        color: _moodColors[value.round()],
                        borderRadius: BorderRadius.circular(many ? 3 : 8),
                        border: Border.all(color: AppColors.primary, width: 0.8),
                      ),
                    ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 16,
                    child: showLabel
                        ? Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.visible,
                            softWrap: false,
                            style: const TextStyle(
                                fontSize: 10, color: AppColors.textMuted))
                        : null,
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
