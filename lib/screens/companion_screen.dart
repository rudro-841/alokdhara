import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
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

/// What the companion is doing while in voice mode.
enum _VoiceState { idle, listening, thinking, speaking }

class CompanionScreen extends StatefulWidget {
  const CompanionScreen({super.key});

  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen>
    with SingleTickerProviderStateMixin {
  static const _greeting =
      'I am here. What is on your mind? You can type, or tap the microphone to talk with me.';

  late final AnimationController _pulse; // drives the rings and breathing
  final SpeechToText _speech = SpeechToText(); // the phone's listener
  final FlutterTts _tts = FlutterTts(); // the phone's voice
  final _input = TextEditingController();
  final _scroll = ScrollController();

  bool _speechReady = false;
  bool _voiceMode = false; // false = chat view, true = voice conversation
  _VoiceState _voiceState = _VoiceState.idle;
  bool _handling = false; // true once the current spoken message is taken
  String _heard = ''; // words recognized so far in the current turn

  final List<_Message> _messages = [const _Message(_greeting, false)];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _setupTts();
  }

  @override
  void dispose() {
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
    if (!mounted || !_voiceMode || _voiceState != _VoiceState.speaking) return;
    _listen();
  }

  // ------------------------- Voice: listening ------------------------------

  Future<void> _startVoiceMode() async {
    FocusScope.of(context).unfocus(); // hide the keyboard
    if (!_speechReady) {
      // First time: this is when Android asks for microphone permission.
      _speechReady = await _speech.initialize(
        onStatus: _onSpeechStatus,
        onError: _onSpeechError,
      );
    }
    if (!_speechReady) {
      _snack('Microphone or speech recognition is not available. '
          'Check the app\'s microphone permission in your phone settings.');
      return;
    }
    setState(() {
      _voiceMode = true;
      _heard = '';
    });
    await _listen();
  }

  Future<void> _listen() async {
    if (!_voiceMode || !mounted) return;
    _handling = false;
    _heard = '';
    _setVoiceState(_VoiceState.listening);
    await _speech.listen(
      onResult: _onSpeechResult,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3), // 3 seconds of silence = finished
      localeId: 'en_US',
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!_voiceMode || _voiceState != _VoiceState.listening) return;
    setState(() => _heard = result.recognizedWords);
    if (result.finalResult) _handleFinal(result.recognizedWords);
  }

  void _onSpeechStatus(String status) {
    if (!_voiceMode || _voiceState != _VoiceState.listening || _handling) return;
    if (status == 'done' || status == 'notListening') {
      if (_heard.trim().isEmpty) {
        _setVoiceState(_VoiceState.idle); // heard nothing, wait for a tap
      } else {
        _handleFinal(_heard);
      }
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!_voiceMode || _handling) return;
    _setVoiceState(_VoiceState.idle);
    if (error.errorMsg == 'error_no_match' ||
        error.errorMsg == 'error_speech_timeout') {
      _snack('I did not catch that. Tap the circle to speak again.');
    } else {
      _snack('Speech recognition problem (${error.errorMsg}). '
          'You can go back to chat and type instead.');
    }
  }

  // A full spoken sentence is ready: send it, get a reply, say it out loud.
  Future<void> _handleFinal(String words) async {
    if (_handling || !_voiceMode) return;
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
    if (!mounted || !_voiceMode) return;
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
        await _speech.stop();
        _setVoiceState(_VoiceState.idle); // pause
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

  Future<void> _exitVoiceMode() async {
    setState(() => _voiceMode = false); // first, so handlers stop reacting
    await _speech.stop();
    await _tts.stop();
    _setVoiceState(_VoiceState.idle);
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
    if (text.isEmpty) return;
    setState(() => _messages.add(_Message(text, true)));
    _input.clear();
    _scrollToEnd();
    final reply = await _getReply(text);
    if (!mounted) return;
    setState(() => _messages.add(_Message(reply, false)));
    _scrollToEnd();
  }

  Future<void> _endChat() async {
    if (_voiceMode) await _exitVoiceMode();
    setState(() {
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
                label: 'Get help',
                width: 112,
                color: AppColors.dangerBg,
                textColor: AppColors.dangerText,
                onPressed: () => showHelpSheet(context),
              ),
            ],
          ),
        ),
        Expanded(child: _voiceMode ? _buildVoice(reduceMotion) : _buildChat()),
      ],
    );
  }

  // ----- Chat view: messages first, then the text box with the mic beside it.

  Widget _buildChat() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            itemCount: _messages.length,
            itemBuilder: (context, i) => _bubble(_messages[i]),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(onPressed: _endChat, child: const Text('End chat')),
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
                    hintText: 'Type here, or tap the mic to talk',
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
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // The mic switches to VOICE MODE (a spoken conversation).
              Semantics(
                button: true,
                label: 'Talk with your companion by voice',
                excludeSemantics: true,
                child: Material(
                  color: AppColors.lavender,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _startVoiceMode,
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(Icons.mic, color: AppColors.primaryDark),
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

  // ----- Voice view: a spoken conversation.

  String get _statusLabel {
    switch (_voiceState) {
      case _VoiceState.listening:
        return 'Listening...';
      case _VoiceState.thinking:
        return 'Thinking...';
      case _VoiceState.speaking:
        return 'Speaking... tap the circle to interrupt';
      case _VoiceState.idle:
        return 'Paused';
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
            ? "I'm listening. Take your time, and tell me what is on your mind."
            : _heard;
      case _VoiceState.thinking:
        return _heard.isEmpty ? 'Thinking...' : _heard;
      case _VoiceState.speaking:
        return _lastCompanionMessage;
      case _VoiceState.idle:
        return 'Tap the circle when you want to speak.';
    }
  }

  Widget _buildVoice(bool reduceMotion) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(_cardText, style: const TextStyle(fontSize: 17, height: 1.4)),
          ),
          const SizedBox(height: 12),
          _orb(reduceMotion),
          Semantics(
            liveRegion: true,
            child: Text(_statusLabel,
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PrimaryButton(
                label: 'Back to chat',
                width: 160,
                outlined: true,
                onPressed: _exitVoiceMode,
              ),
              PrimaryButton(label: 'End chat', width: 130, onPressed: _endChat),
            ],
          ),
        ],
      ),
    );
  }

  Widget _orb(bool reduceMotion) {
    return SizedBox(
      width: 240,
      height: 240,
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
                  label: 'Voice circle. Tap to ${listening ? 'pause' : 'speak'}',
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
        return Icons.mic;
      case _VoiceState.thinking:
        return Icons.more_horiz;
      case _VoiceState.speaking:
        return Icons.volume_up_rounded;
      case _VoiceState.idle:
        return Icons.mic_off;
    }
  }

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
  }
}