import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/user_log_database.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';

/// A timed session with a slowly growing and shrinking circle.
/// Used for both Breathing (4-second phases) and Meditation (6-second phases).
class GuidedSessionScreen extends StatefulWidget {
  const GuidedSessionScreen({
    super.key,
    required this.moduleName,
    required this.intro,
    required this.durationsMinutes,
    required this.phaseSeconds,
  });

  final String moduleName;
  final String intro;
  final List<int> durationsMinutes; // choices shown to the user
  final int phaseSeconds; // seconds to breathe in, and the same to breathe out

  @override
  State<GuidedSessionScreen> createState() => _GuidedSessionScreenState();
}

class _GuidedSessionScreenState extends State<GuidedSessionScreen> {
  Timer? _timer;
  late int _minutes = widget.durationsMinutes.first;
  int _remaining = 0; // seconds left
  bool _started = false; // a session has begun (running or paused)
  bool _running = false;
  bool _completed = false;

  int get _total => _minutes * 60;
  int get _elapsed => _total - _remaining;

  @override
  void dispose() {
    _timer?.cancel(); // always stop the timer when leaving the screen
    super.dispose();
  }

  void _start() {
    setState(() {
      _remaining = _total;
      _started = true;
      _running = true;
      _completed = false;
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _finish();
      } else {
        setState(() => _remaining--);
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
  }

  void _resume() {
    setState(() => _running = true);
    _startTimer();
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _started = false;
      _running = false;
      _remaining = 0;
    });
  }

  void _finish() {
    _timer?.cancel();
    // Only finished sessions are saved to the log.
    UserLogDatabase.instance
        .addSession(module: widget.moduleName, seconds: _total);
    setState(() {
      _remaining = 0;
      _started = false;
      _running = false;
      _completed = true;
    });
  }

  bool get _inhaling => (_elapsed ~/ widget.phaseSeconds).isEven;

  // The circle's size one second from now. AnimatedScale glides to it
  // over one second, so it moves smoothly and stays in step with the label.
  double _scale(bool reduceMotion) {
    if (!_started) return 0.75;
    if (reduceMotion) return 0.85;
    final progress =
        ((_elapsed % widget.phaseSeconds) + 1) / widget.phaseSeconds;
    return _inhaling ? 0.6 + 0.4 * progress : 1.0 - 0.4 * progress;
  }

  String _format(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final label = !_started ? 'Ready' : (_inhaling ? 'Breathe in' : 'Breathe out');

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            WaveHeader(
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: HeaderText(
                        small: 'Guided session', big: widget.moduleName),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: AppCard(
                      child: Text(widget.intro,
                          style: const TextStyle(fontSize: 15, height: 1.5)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    children: widget.durationsMinutes.map((m) {
                      final on = m == _minutes;
                      return ChoiceChip(
                        label: Text('$m min'),
                        selected: on,
                        showCheckmark: false,
                        backgroundColor: Colors.white,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                            color: on ? Colors.white : AppColors.textDark),
                        side: BorderSide(
                            color: on
                                ? AppColors.primary
                                : const Color(0xFFCDBDEB)),
                        // Can only change the length before starting.
                        onSelected:
                            _started ? null : (_) => setState(() => _minutes = m),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 240,
                    height: 240,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 230,
                          height: 230,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: const Color(0xFFD5C9EE), width: 2),
                          ),
                        ),
                        AnimatedScale(
                          scale: _scale(reduceMotion),
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(seconds: 1),
                          curve: Curves.linear,
                          child: Container(
                            width: 200,
                            height: 200,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        Semantics(
                          liveRegion: true,
                          child: Text(label,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                  ),
                  Text(_format(_started ? _remaining : _total),
                      style: const TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  if (_completed) ...[
                    SizedBox(
                      width: double.infinity,
                      child: AppCard(
                        color: AppColors.lavender,
                        borderColor: AppColors.lavender,
                        child: const Text(
                            'Well done. Your session was saved.',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w500)),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!_started)
                    PrimaryButton(
                      label: _completed ? 'Start again' : 'Start',
                      icon: Icons.play_arrow_rounded,
                      onPressed: _start,
                    )
                  else ...[
                    PrimaryButton(
                      label: _running ? 'Pause' : 'Resume',
                      icon: _running ? Icons.pause : Icons.play_arrow_rounded,
                      outlined: _running,
                      onPressed: _running ? _pause : _resume,
                    ),
                    TextButton(onPressed: _reset, child: const Text('Reset')),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
