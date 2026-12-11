import 'dart:async';
import 'package:flutter/material.dart';

/// Shows the current date and time and keeps it up to date by itself.
class LiveClock extends StatefulWidget {
  const LiveClock({super.key, this.color = Colors.white});

  final Color color; // text color (white fits the purple header)

  @override
  State<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<LiveClock> {
  static const _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December'
  ];

  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now(); // the phone's own date and time
    // Every second, check the clock. We only redraw when the MINUTE changes,
    // so the app does not do needless work (and no stressful ticking seconds).
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      if (now.minute != _now.minute || now.day != _now.day) {
        setState(() => _now = now);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // IMPORTANT: stop the timer when the widget disappears
    super.dispose();
  }

  String _time(bool use24Hour) {
    final m = _now.minute.toString().padLeft(2, '0');
    if (use24Hour) {
      return '${_now.hour.toString().padLeft(2, '0')}:$m';
    }
    final h = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    final suffix = _now.hour < 12 ? 'AM' : 'PM';
    return '$h:$m $suffix';
  }

  @override
  Widget build(BuildContext context) {
    // Follow the phone's setting: 24-hour or 12-hour clock.
    final use24Hour = MediaQuery.of(context).alwaysUse24HourFormat;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _time(use24Hour),
          style: TextStyle(
              color: widget.color, fontSize: 20, fontWeight: FontWeight.w600),
        ),
        Text(
          '${_days[_now.weekday - 1]}, ${_now.day} ${_months[_now.month - 1]}',
          style: TextStyle(color: widget.color, fontSize: 13),
        ),
      ],
    );
  }
}