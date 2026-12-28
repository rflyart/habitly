// Fungsi: Menyediakan warna dan skema tema Habitly.
// Halaman: Warna digunakan pada tema aplikasi dan formulir habit.
import 'package:material_ui/material_ui.dart';

class AppColors {
  const AppColors._();

  static const brand = Color(0xFF6FCF97);
  static const chartBlue = Color(0xFF2D9CDB);
  static const chartRed = Color(0xFFD9534F);
  static const statusPartial = Color(0xFFF2A93B);
  static const statusMissed = Color(0xFFB3261E);
  static const statusComplete = Color(0xFF17794D);
  static const statusScheduled = chartBlue;
  static const lightBackground = Color(0xFFF9FFFB);
  static const darkBackground = Color(0xFF0F1511);

  static const habitPalette = <Color>[
    Color(0xFF6FCF97),
    Color(0xFF2D9CDB),
    Color(0xFF9B8AE6),
    Color(0xFFF2A93B),
    Color(0xFFEB7E8C),
    Color(0xFF56C2C6),
    Color(0xFFA3C95A),
    Color(0xFF8D99AE),
  ];

  static ColorScheme lightScheme() =>
      ColorScheme.fromSeed(
        seedColor: brand,
        brightness: Brightness.light,
      ).copyWith(
        primary: const Color(0xFF17794D),
        onPrimary: const Color(0xFFFFFFFF),
        primaryContainer: brand,
        onPrimaryContainer: const Color(0xFF00210F),
        secondary: const Color(0xFF4D6357),
        secondaryContainer: const Color(0xFFC7F5D9),
        onSecondaryContainer: const Color(0xFF0B2015),
        tertiary: const Color(0xFF1A73A8),
        surface: const Color(0xFFFFFFFF),
        surfaceContainer: const Color(0xFFEEF7F1),
        onSurface: const Color(0xFF2E2E2E),
        onSurfaceVariant: const Color(0xFF5F5F5F),
        outline: const Color(0xFFC4D3C9),
        error: const Color(0xFFB3261E),
      );

  static ColorScheme darkScheme() =>
      ColorScheme.fromSeed(
        seedColor: brand,
        brightness: Brightness.dark,
      ).copyWith(
        primary: const Color(0xFF7FDBA6),
        onPrimary: const Color(0xFF00391F),
        primaryContainer: const Color(0xFF005233),
        onPrimaryContainer: const Color(0xFF9AF5C0),
        secondary: const Color(0xFFB3CCBD),
        secondaryContainer: const Color(0xFF364B3F),
        tertiary: const Color(0xFF8FCDFF),
        surface: const Color(0xFF161D18),
        surfaceContainer: const Color(0xFF1B231E),
        onSurface: const Color(0xFFE0E4DF),
        onSurfaceVariant: const Color(0xFFBFC9C0),
        outline: const Color(0xFF404943),
        error: const Color(0xFFF2B8B5),
      );
}
