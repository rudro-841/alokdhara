import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../core/app_assets.dart';

/// Plays the welcome animation: muted, looping, with rounded corners.
class WelcomeVideo extends StatefulWidget {
  const WelcomeVideo({super.key});

  @override
  State<WelcomeVideo> createState() => _WelcomeVideoState();
}

class _WelcomeVideoState extends State<WelcomeVideo> {
  late final VideoPlayerController _controller;
  bool _ready = false; // true once the video has loaded
  bool _reduceMotion = false; // the phone's "reduce motion" setting

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(AppAssets.welcomeVideo);
    _start();
  }

  Future<void> _start() async {
    try {
      await _controller.initialize(); // loads the file, takes a moment
      await _controller.setLooping(true); // repeat forever
      await _controller.setVolume(0); // no sound
      if (!mounted) return;
      setState(() => _ready = true);
      _applyMotionSetting();
    } catch (_) {
      // If loading fails we simply keep showing the still image.
    }
  }

  // Flutter calls this when something like the phone settings changes.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    _applyMotionSetting();
  }

  // If the user asked their phone to reduce motion, we pause the video
  // (it then shows a still frame). Otherwise it plays.
  void _applyMotionSetting() {
    if (!_ready) return;
    _reduceMotion ? _controller.pause() : _controller.play();
  }

  @override
  void dispose() {
    _controller.dispose(); // always free the video when leaving the screen
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Animation of one person sheltering another under an umbrella',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: 18 / 12, // the video is 1280x720
          child: _ready
              ? VideoPlayer(_controller)
          // While loading (or if it fails), show the still image on the
          // same gray as the video background so nothing jumps.
              : ColoredBox(
            color: const Color(0xFFE5E1E0),
            child: Image.asset(
              AppAssets.illustration,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
              const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}