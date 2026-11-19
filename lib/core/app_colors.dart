import 'package:flutter/material.dart';

/// All colors of the app live here, so you change a color in ONE place.
class AppColors {
  AppColors._(); // private constructor: nobody should create an AppColors object

  static const Color primary = Color(0xFF6A56A5); // main purple
  static const Color primaryDark = Color(0xFF4A3880); // darker purple for text
  static const Color softAccent = Color(0xFFA78FDA); // light purple for rings
  static const Color lavender = Color(0xFFEEE9F8); // very light purple
  static const Color background = Color(0xFFFBF9F7); // off-white page color
  static const Color border = Color(0xFFE6E0EF); // thin card borders
  static const Color textDark = Color(0xFF2A2438);
  static const Color textMuted = Color(0xFF5E5870);
  static const Color dangerBg = Color(0xFFFBE9E5); // soft red background
  static const Color danger = Color(0xFFB3402E); // red for help buttons
  static const Color dangerText = Color(0xFF8A2D1F);
  static const Color whiteSoft = Color(0x59FFFFFF); // white at about 35% opacity
}
