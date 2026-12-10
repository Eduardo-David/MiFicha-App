import 'package:flutter/material.dart';

abstract final class TicketPalette {
  static const navy = Color(0xFF1E3246);
  static const emerald = Color(0xFF437C68);
  static const emeraldDeep = Color(0xFF2B5446);
  static const mint = Color(0xFFA7F3D0);
  static const slate = Color(0xFF64748B);
  static const bgLight = Color(0xFFF7F9F8);
  static const card = Color(0xFFFFFFFF);

  static const danger = Color(0xFFDC2626);
  static const dangerDark = Color(0xFF991B1B);
  static const dangerText = Color(0xFFB91C1C);
  static const dangerBg = Color(0xFFFEF2F2);
  static const dangerBorder = Color(0xFFFCA5A5);

  static Color navyA(double a) => navy.withValues(alpha: a);
  static Color emeraldA(double a) => emerald.withValues(alpha: a);
  static Color whiteA(double a) => Colors.white.withValues(alpha: a);
}