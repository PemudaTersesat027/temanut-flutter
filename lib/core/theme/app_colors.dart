import 'package:material_ui/material_ui.dart';

/// Palette mirrored from the TemanUT web design system (`App.css`).
abstract final class AppColors {
  static const blue = Color(0xFF172A88);
  static const blueDeep = Color(0xFF101E69);
  static const blueSoft = Color(0xFFEEF1FF);
  static const yellow = Color(0xFFFFD228);
  static const yellowSoft = Color(0xFFFFF8DC);
  static const yellowInk = Color(0xFFD6A900);

  static const ink = Color(0xFF20253A);
  static const text = Color(0xFF30364B);
  static const muted = Color(0xFF777D91);
  static const mutedLight = Color(0xFF9DA2B1);

  static const line = Color(0xFFE8E9EF);
  static const lineDark = Color(0xFFDFE1E9);
  static const canvas = Color(0xFFF7F7FA);
  static const surface = Color(0xFFFFFFFF);

  static const success = Color(0xFF237750);
  static const successSoft = Color(0xFFEAF7F0);
  static const danger = Color(0xFFB34545);
  static const dangerSoft = Color(0xFFFFF3F3);

  static const avatarFallback = Color(0xFFE9EBF4);
  static const searchFill = Color(0xFFF8F8FB);
  static const chipBlue = Color(0xFFE9EDFF);
  static const chipYellow = Color(0xFFFFF5D4);

  static const radiusCard = 16.0;
  static const radiusSmall = 11.0;

  static const softShadow = [
    BoxShadow(
      color: Color(0x0A19224A),
      blurRadius: 24,
      offset: Offset(0, 4),
    ),
  ];
}
