import 'package:flutter/material.dart';

abstract final class DesignColors {
  static const green = Color(0xFF356B50);
  static const deepGreen = Color(0xFF234A37);
  static const softGreen = Color(0xFFE8F1E9);
  static const cream = Color(0xFFFAF8F1);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF24332A);
  static const mutedInk = Color(0xFF68766D);
  static const outline = Color(0xFFDCE4DC);
  static const error = Color(0xFFB3261E);
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

abstract final class AppRadii {
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const pill = 100.0;
}

abstract final class AppShadows {
  static const card = [
    BoxShadow(
      color: Color(0x140E3824),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}
