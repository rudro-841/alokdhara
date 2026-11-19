import 'package:flutter/material.dart';
import '../core/app_colors.dart';

/// Cuts a rectangle so its bottom edge becomes a wave.
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.80);
    path.quadraticBezierTo(
        size.width * 0.25, size.height * 1.0, size.width * 0.5, size.height * 0.86);
    path.quadraticBezierTo(
        size.width * 0.75, size.height * 0.72, size.width, size.height * 0.90);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// The purple wavy area at the top of most screens.
/// Put whatever you want inside it using [child].
class WaveHeader extends StatelessWidget {
  const WaveHeader({super.key, required this.child, this.height = 150});

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    // The phone's status bar height, so text does not hide under the clock.
    final topPadding = MediaQuery.of(context).padding.top;
    return ClipPath(
      clipper: WaveClipper(),
      child: Container(
        width: double.infinity,
        height: height + topPadding,
        color: AppColors.primary,
        padding: EdgeInsets.fromLTRB(20, topPadding + 16, 20, 0),
        alignment: Alignment.topLeft,
        child: child,
      ),
    );
  }
}

/// Small white line above a big white title, shown inside the wave.
class HeaderText extends StatelessWidget {
  const HeaderText({super.key, required this.small, required this.big});

  final String small;
  final String big;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(small, style: const TextStyle(color: Colors.white, fontSize: 13)),
        const SizedBox(height: 2),
        Text(
          big,
          style: const TextStyle(
              color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
