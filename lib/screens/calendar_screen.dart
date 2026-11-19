import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _dayNames = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December'
  ];

  final DateTime _today = DateTime.now();
  late int _selected = _today.weekday - 1; // 0 = Monday ... 6 = Sunday

  @override
  Widget build(BuildContext context) {
    // Find this week's Monday, then add days to it.
    final weekStart = DateTime(_today.year, _today.month, _today.day)
        .subtract(Duration(days: _today.weekday - 1));
    final isToday = _selected == _today.weekday - 1;
    final selectedDate = weekStart.add(Duration(days: _selected));

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WaveHeader(
            child: HeaderText(
              small: 'Week of ${weekStart.day} ${_months[weekStart.month - 1]}',
              big: 'Your week',
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (i) {
                      final date = weekStart.add(Duration(days: i));
                      final selected = i == _selected;
                      return Semantics(
                        button: true,
                        selected: selected,
                        label: '${_dayNames[i]} ${date.day}',
                        excludeSemantics: true,
                        child: Material(
                          color: selected ? AppColors.primary : Colors.white,
                          shape: StadiumBorder(
                            side: BorderSide(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.border),
                          ),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () => setState(() => _selected = i),
                            child: SizedBox(
                              width: 38,
                              height: 60,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(_letters[i],
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: selected
                                              ? Colors.white
                                              : AppColors.textMuted)),
                                  Text('${date.day}',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: selected
                                              ? Colors.white
                                              : AppColors.textDark)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  isToday
                      ? 'Today'
                      : '${_dayNames[_selected]} ${selectedDate.day}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                // Sample data for today only. Later this comes from the database.
                if (isToday) ...const [
                  _EntryCard('8:10', 'Morning check-in', 'Mood: Good'),
                  SizedBox(height: 10),
                  _EntryCard('12:30', 'Breathing exercise', '3 min, completed'),
                  SizedBox(height: 10),
                  _EntryCard('21:00', 'Evening journal', 'Planned'),
                ] else
                  const AppCard(
                    child: Text('Nothing planned for this day.',
                        style: TextStyle(color: AppColors.textMuted)),
                  ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Add entry',
                  icon: Icons.add,
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Adding entries will work once the database is connected')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard(this.time, this.title, this.subtitle);

  final String time;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(time,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: AppColors.primaryDark)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15)),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
