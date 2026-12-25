import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/app_colors.dart';
import '../core/user_session.dart';
import '../widgets/app_card.dart';
import '../widgets/help_sheet.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';

/// One chat message. "fromUser" decides which side it appears on.
class _Message {
  const _Message(this.text, this.fromUser);
  final String text;
  final bool fromUser;
}

/// Which experience the user picked on the Companion tab.
enum _CompanionMode { choose, chat, talk }

/// What the companion is doing while in Talk (voice) mode.
enum _VoiceState { idle, listening, thinking, speaking }

class CompanionScreen extends StatefulWidget {
  const CompanionScreen({super.key});

  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen>
    with SingleTickerProviderStateMixin {
  static const _greeting =
      'I am here with you. Take your time and share whatever is on your mind.';

  // Generous listening window so the user can speak comfortably and pause
  // to gather their thoughts without getting cut off early.
  static const _maxListenDuration = Duration(minutes: 3);
  static const _pauseDuration = Duration(seconds: 8);

  late final AnimationController _pulse; // drives the rings and breathing
  final SpeechToText _speech = SpeechToText(); // the phone's listener
  final FlutterTts _tts = FlutterTts(); // the phone's voice
  final _input = TextEditingController();
  final _scroll = ScrollController();

  _CompanionMode _mode = _CompanionMode.choose;
  bool _speechReady = false;
  _VoiceState _voiceState = _VoiceState.idle;
  bool _handling = false; // true once the current spoken message is taken
  bool _chatThinking = false;
  String _heard = ''; // words recognized so far in the current turn

  Timer? _listenTimer;
  int _listenSeconds = 0;

  final List<_Message> _messages = [const _Message(_greeting, false)];

  bool get _inTalkMode => _mode == _CompanionMode.talk;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _setupTts();
  }

  @override
  void dispose() {
    _stopListenTimer();
    _speech.cancel();
    _tts.stop();
    _pulse.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ------------------------- The reply (replace with real AI later) -------

  /// This is the ONE place to connect the real AI. For now it returns a
  /// placeholder after a short pause.
  Future<String> _getReply(String userText) async {
    await Future.delayed(const Duration(milliseconds: 800));
    return 'Thank you for sharing. The real AI reply will come here once it is connected.';
  }

  // ------------------------- Mode switching --------------------------------

  void _openChatMode() {
    setState(() => _mode = _CompanionMode.chat);
    _scrollToEnd();
  }

  Future<void> _returnToChooser() async {
    FocusScope.of(context).unfocus();
    if (_inTalkMode) {
      await _stopVoiceHardware();
    }
    if (!mounted) return;
    setState(() {
      _mode = _CompanionMode.choose;
      _heard = '';
    });
  }

  // ------------------------- Voice: speaking out loud ---------------------

  Future<void> _setupTts() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(_onSpeakDone);
      _tts.setErrorHandler((message) => _onSpeakDone());
    } catch (_) {
      // If the phone has no voice engine, voice mode will just stay silent.
    }
  }

  // When the companion finishes talking, it listens again (a real conversation).
  void _onSpeakDone() {
    if (!mounted || !_inTalkMode || _voiceState != _VoiceState.speaking) return;
    _listen();
  }

  // ------------------------- Voice: listening ------------------------------

  void _startListenTimer() {
    _stopListenTimer();
    _listenSeconds = 0;
    _listenTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _voiceState != _VoiceState.listening) {
        _stopListenTimer();
        return;
      }
      setState(() => _listenSeconds++);
    });
  }

  void _stopListenTimer() {
    _listenTimer?.cancel();
    _listenTimer = null;
  }

  String _formatDuration(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _startTalkMode() async {
    FocusScope.of(context).unfocus(); // hide the keyboard
    if (!_speechReady) {
      // First time: this is when Android asks for microphone permission.
      _speechReady = await _speech.initialize(
        onStatus: _onSpeechStatus,
        onError: _onSpeechError,
      );
    }
    if (!_speechReady) {
      _snack(
        'Microphone or speech recognition is not available. '
        'Check the app\'s microphone permission in your phone settings.',
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _mode = _CompanionMode.talk;
      _heard = '';
    });
    await _listen();
  }

  Future<void> _listen() async {
    if (!_inTalkMode || !mounted) return;
    _handling = false;
    _heard = '';
    _setVoiceState(_VoiceState.listening);
    _startListenTimer();

    await _speech.listen(
      onResult: _onSpeechResult,
      listenOptions: SpeechListenOptions(
        listenFor: _maxListenDuration,
        pauseFor: _pauseDuration,
        localeId: 'en_US',
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: false,
      ),
    );
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!_inTalkMode || _voiceState != _VoiceState.listening) return;
    setState(() => _heard = result.recognizedWords);
    if (result.finalResult) _handleFinal(result.recognizedWords);
  }

  void _onSpeechStatus(String status) {
    if (!_inTalkMode || _voiceState != _VoiceState.listening || _handling) {
      return;
    }
    if (status == 'done' || status == 'notListening') {
      _stopListenTimer();
      if (_heard.trim().isEmpty) {
        _setVoiceState(_VoiceState.idle); // heard nothing, wait for a tap
      } else {
        _handleFinal(_heard);
      }
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!_inTalkMode || _handling) return;
    _stopListenTimer();
    if (_heard.trim().isNotEmpty) {
      _handleFinal(_heard);
      return;
    }
    _setVoiceState(_VoiceState.idle);
    if (error.errorMsg == 'error_no_match' ||
        error.errorMsg == 'error_speech_timeout') {
      _snack('I did not catch that. Tap the circle whenever you are ready.');
    } else {
      _snack(
        'Speech recognition problem (${error.errorMsg}). '
        'You can switch to chat and type instead.',
      );
    }
  }

  Future<void> _finishSpeakingNow() async {
    if (!_inTalkMode || _voiceState != _VoiceState.listening) return;
    final words = _heard.trim();
    if (words.isEmpty) return;
    _stopListenTimer();
    await _speech.stop();
    await _handleFinal(words);
  }

  // A full spoken sentence is ready: send it, get a reply, say it out loud.
  Future<void> _handleFinal(String words) async {
    if (_handling || !_inTalkMode) return;
    _stopListenTimer();
    final text = words.trim();
    if (text.isEmpty) {
      _setVoiceState(_VoiceState.idle);
      return;
    }
    _handling = true;
    setState(() => _messages.add(_Message(text, true)));
    _scrollToEnd();
    _setVoiceState(_VoiceState.thinking);

    final reply = await _getReply(text);
    if (!mounted || !_inTalkMode) return;
    setState(() => _messages.add(_Message(reply, false)));
    _scrollToEnd();
    _setVoiceState(_VoiceState.speaking);
    try {
      await _tts.speak(reply);
    } catch (_) {
      _onSpeakDone(); // if speaking fails, just listen again
    }
  }

  Future<void> _onOrbTap() async {
    switch (_voiceState) {
      case _VoiceState.idle:
        await _listen();
        break;
      case _VoiceState.listening:
        _stopListenTimer();
        _handling = true; // prevent status callback from auto-sending on pause
        await _speech.stop();
        _setVoiceState(_VoiceState.idle);
        break;
      case _VoiceState.speaking:
        _setVoiceState(_VoiceState.idle);
        await _tts.stop(); // interrupt the companion
        await _listen();
        break;
      case _VoiceState.thinking:
        break;
    }
  }

  Future<void> _stopVoiceHardware() async {
    _stopListenTimer();
    _handling = true;
    await _speech.stop();
    await _tts.stop();
    _setVoiceState(_VoiceState.idle);
  }

  Future<void> _switchToChatFromTalk() async {
    setState(() => _mode = _CompanionMode.chat);
    await _stopVoiceHardware();
    _scrollToEnd();
  }

  void _setVoiceState(_VoiceState state) {
    if (!mounted) return;
    setState(() => _voiceState = state);
    final animate =
        state == _VoiceState.listening || state == _VoiceState.speaking;
    if (animate) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
      _pulse.reset();
    }
  }

  // ------------------------- Typing chat -----------------------------------

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _chatThinking) return;
    setState(() {
      _messages.add(_Message(text, true));
      _chatThinking = true;
    });
    _input.clear();
    _scrollToEnd();

    final reply = await _getReply(text);
    if (!mounted) return;
    setState(() {
      _messages.add(_Message(reply, false));
      _chatThinking = false;
    });
    _scrollToEnd();
  }

  Future<void> _endSession() async {
    FocusScope.of(context).unfocus();
    if (_inTalkMode) {
      await _stopVoiceHardware();
    }
    if (!mounted) return;
    setState(() {
      _mode = _CompanionMode.choose;
      _heard = '';
      _chatThinking = false;
      _messages
        ..clear()
        ..add(const _Message(_greeting, false));
    });
    _input.clear();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  // ------------------------- Screen ----------------------------------------

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final headerTitle = switch (_mode) {
      _CompanionMode.choose => 'Companion',
      _CompanionMode.chat => 'Chat',
      _CompanionMode.talk => 'Talk',
    };

    return Column(
      children: [
        WaveHeader(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_mode != _CompanionMode.choose) ...[
                IconButton(
                  tooltip: 'Choose chat or talk',
                  onPressed: _returnToChooser,
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const SizedBox(width: 2),
              ],
              Expanded(
                child: HeaderText(
                  small: 'AI support, not a doctor',
                  big: headerTitle,
                ),
              ),
              PrimaryButton(
                label: 'Get help',
                width: 112,
                color: AppColors.dangerBg,
                textColor: AppColors.dangerText,
                onPressed: () => showHelpSheet(context),
              ),
            ],
          ),
        ),
        Expanded(
          child: switch (_mode) {
            _CompanionMode.choose => _buildChooser(),
            _CompanionMode.chat => _buildChat(),
            _CompanionMode.talk => _buildVoice(reduceMotion),
          },
        ),
      ],
    );
  }

  // ----- Chooser view: ask the user whether they want to Chat or Talk -----

  Widget _buildChooser() {
    final hasConversation = _messages.length > 1;
    return ListenableBuilder(
      listenable: userSession,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How would you like to connect, ${userSession.displayName}?',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pick whichever feels easier right now. You can switch '
                'between chatting and talking anytime.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              _ModeCard(
                icon: Icons.chat_bubble_outline_rounded,
                title: hasConversation ? 'Continue chatting' : 'Chat',
                subtitle: 'Type your thoughts quietly at your own pace.',
                badge: 'Text',
                onTap: _openChatMode,
              ),
              const SizedBox(height: 14),
              _ModeCard(
                icon: Icons.graphic_eq_rounded,
                title: hasConversation ? 'Continue talking' : 'Talk',
                subtitle:
                    'Speak out loud hands-free — up to 3 minutes per turn '
                    'with relaxed pauses.',
                badge: 'Voice',
                onTap: _startTalkMode,
              ),
              if (hasConversation) ...[
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: _endSession,
                    child: const Text('Start a fresh conversation'),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: AppCard(
                  color: AppColors.lavender,
                  borderColor: AppColors.lavender,
                  child: const Text(
                    'Your companion listens gently and never judges. '
                    'If you are in crisis, tap "Get help" above right away.',
                    style: TextStyle(fontSize: 13, height: 1.45),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ----- Chat view: messages + clean typing input (no mic icon) -----------

  Widget _buildChat() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            itemCount: _messages.length + (_chatThinking ? 1 : 0),
            itemBuilder: (context, i) {
              if (_chatThinking && i == _messages.length) {
                return _bubble(const _Message('Thinking...', false));
              }
              return _bubble(_messages[i]);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: _startTalkMode,
                icon: const Icon(Icons.graphic_eq_rounded, size: 18),
                label: const Text('Switch to talk'),
              ),
              TextButton(
                onPressed: _endSession,
                child: const Text('End chat'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Write what is on your mind...',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(
                        color: Color(0xFFCDBDEB),
                        width: 1.5,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(
                        color: Color(0xFFCDBDEB),
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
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
                onPressed: _chatThinking ? null : _send,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ----- Talk (voice) view: spoken conversation with extended listen time --

  String get _statusLabel {
    switch (_voiceState) {
      case _VoiceState.listening:
        return 'Listening... ${_formatDuration(_listenSeconds)} / '
            '${_formatDuration(_maxListenDuration.inSeconds)}';
      case _VoiceState.thinking:
        return 'Thinking...';
      case _VoiceState.speaking:
        return 'Speaking... tap the circle to interrupt';
      case _VoiceState.idle:
        return 'Paused • tap the circle to speak';
    }
  }

  String get _lastCompanionMessage {
    for (var i = _messages.length - 1; i >= 0; i--) {
      if (!_messages[i].fromUser) return _messages[i].text;
    }
    return '';
  }

  String get _cardText {
    switch (_voiceState) {
      case _VoiceState.listening:
        return _heard.isEmpty
            ? "I'm listening. Take your time — you have up to 3 minutes, "
                'and you can pause to think.'
            : _heard;
      case _VoiceState.thinking:
        return _heard.isEmpty ? 'Thinking...' : _heard;
      case _VoiceState.speaking:
        return _lastCompanionMessage;
      case _VoiceState.idle:
        return _heard.isNotEmpty
            ? _heard
            : 'Tap the circle whenever you want to start speaking.';
    }
  }

  Widget _buildVoice(bool reduceMotion) {
    final canSendSpoken =
        _voiceState == _VoiceState.listening && _heard.trim().isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 96, maxHeight: 200),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: SingleChildScrollView(
              child: Text(
                _cardText,
                style: const TextStyle(fontSize: 16, height: 1.45),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _orb(reduceMotion),
          Semantics(
            liveRegion: true,
            child: Text(
              _statusLabel,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ),
          if (_voiceState == _VoiceState.listening)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Waits 8 seconds of silence before sending',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          if (canSendSpoken) ...[
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Done speaking',
              icon: Icons.check_rounded,
              width: 210,
              onPressed: _finishSpeakingNow,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Switch to chat',
                  outlined: true,
                  onPressed: _switchToChatFromTalk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: 'End session',
                  onPressed: _endSession,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _orb(bool reduceMotion) {
    return SizedBox(
      width: 220,
      height: 220,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          final t = _pulse.value;
          final animate = !reduceMotion;
          final listening = _voiceState == _VoiceState.listening;
          final speaking = _voiceState == _VoiceState.speaking;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (listening && animate)
                for (int i = 0; i < 3; i++) _ring((t + i / 3) % 1),
              Transform.scale(
                scale: (speaking && animate)
                    ? 1 + 0.06 * math.sin(t * 2 * math.pi)
                    : 1,
                child: Semantics(
                  button: true,
                  label:
                      'Voice circle. Tap to ${listening ? 'pause' : 'speak'}',
                  excludeSemantics: true,
                  child: Material(
                    color: AppColors.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _onOrbTap,
                      child: SizedBox(
                        width: 110,
                        height: 110,
                        child: Icon(_orbIcon, color: Colors.white, size: 44),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  IconData get _orbIcon {
    switch (_voiceState) {
      case _VoiceState.listening:
        return Icons.graphic_eq_rounded;
      case _VoiceState.thinking:
        return Icons.more_horiz;
      case _VoiceState.speaking:
        return Icons.volume_up_rounded;
      case _VoiceState.idle:
        return Icons.mic_none_rounded;
    }
  }

  Widget _ring(double progress) {
    final size = 120 + 100 * progress;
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

  Widget _bubble(_Message m) {
    return Align(
      alignment: m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: m.fromUser ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: m.fromUser ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          m.text,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: m.fromUser ? Colors.white : AppColors.textDark,
          ),
        ),
      ),
    );
  }
}

/// Large tappable option card for choosing Chat or Talk.
class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.lavender,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, size: 26, color: AppColors.primaryDark),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lavender,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              badge,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primaryDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
