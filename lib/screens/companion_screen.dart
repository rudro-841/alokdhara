import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/help_sheet.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';

/// One chat message. "fromUser" decides which side it appears on.
class _Message {
  const _Message(this.text, this.fromUser);
  final String text;
  final bool fromUser;
}

class CompanionScreen extends StatefulWidget {
  const CompanionScreen({super.key});

  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

// SingleTickerProviderStateMixin is what lets this screen run animations.
class _CompanionScreenState extends State<CompanionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final _input = TextEditingController();
  bool _typing = false; // false = voice view, true = text chat view
  bool _listening = true;
  final List<_Message> _messages = [
    const _Message('I am here. What is on your mind?', false),
  ];

  @override
  void initState() {
    super.initState();
    // A value that loops from 0 to 1 every 6 seconds. The rings use it.
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 6))
          ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add(_Message(text, true));
      // Placeholder reply. The real AI answer will replace this later.
      _messages.add(const _Message(
          'Thank you for sharing. (The real AI reply will appear here once it is connected.)',
          false));
    });
    _input.clear();
  }

  void _endChat() {
    setState(() {
      _typing = false;
      _listening = true;
      _messages
        ..clear()
        ..add(const _Message('I am here. What is on your mind?', false));
    });
  }

  @override
  Widget build(BuildContext context) {
    // Respect the phone setting "reduce motion".
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Column(
      children: [
        WaveHeader(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: HeaderText(
                    small: 'AI support, not a doctor', big: 'Companion'),
              ),
              PrimaryButton(
                label: 'Get help now',
                width: 140,
                color: AppColors.dangerBg,
                textColor: AppColors.dangerText,
                onPressed: () => showHelpSheet(context),
              ),
            ],
          ),
        ),
        Expanded(
          child: _typing ? _buildChat() : _buildVoice(reduceMotion),
        ),
      ],
    );
  }

  Widget _buildVoice(bool reduceMotion) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              "I'm listening. Take your time, and tell me what is on your mind.",
              style: TextStyle(fontSize: 17, height: 1.4),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 240,
            height: 240,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_listening && !reduceMotion)
                      for (int i = 0; i < 3; i++) _ring((t + i / 3) % 1),
                    // The center circle "breathes" slightly.
                    Transform.scale(
                      scale: reduceMotion ? 1 : 1 + 0.05 * math.sin(t * 2 * math.pi),
                      child: Semantics(
                        button: true,
                        label: _listening ? 'Pause listening' : 'Start listening',
                        excludeSemantics: true,
                        child: Material(
                          color: AppColors.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => setState(() => _listening = !_listening),
                            child: SizedBox(
                              width: 110,
                              height: 110,
                              child: Icon(
                                _listening ? Icons.mic : Icons.mic_off,
                                color: Colors.white,
                                size: 44,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Text(_listening ? 'Listening...' : 'Paused',
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PrimaryButton(
                label: 'Type instead',
                width: 160,
                outlined: true,
                onPressed: () => setState(() => _typing = true),
              ),
              PrimaryButton(label: 'End chat', width: 130, onPressed: _endChat),
            ],
          ),
        ],
      ),
    );
  }

  // One expanding, fading circle line.
  Widget _ring(double progress) {
    final size = 120 + 120 * progress;
    return Opacity(
      opacity: (1 - progress) * 0.6,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.softAccent, width: 2),
        ),
      ),
    );
  }

  Widget _buildChat() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            itemCount: _messages.length,
            itemBuilder: (context, i) {
              final m = _messages[i];
              return Align(
                alignment:
                    m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: const BoxConstraints(maxWidth: 270),
                  decoration: BoxDecoration(
                    color: m.fromUser ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: m.fromUser ? AppColors.primary : AppColors.border),
                  ),
                  child: Text(
                    m.text,
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: m.fromUser ? Colors.white : AppColors.textDark),
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: () => setState(() => _typing = false),
              child: const Text('Use voice'),
            ),
            TextButton(onPressed: _endChat, child: const Text('End chat')),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Write how you feel...',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide:
                          const BorderSide(color: Color(0xFFCDBDEB), width: 1.5),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide:
                          const BorderSide(color: Color(0xFFCDBDEB), width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Send',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  fixedSize: const Size(48, 48),
                ),
                onPressed: _send,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
