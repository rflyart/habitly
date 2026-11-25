// Fungsi: Menyiapkan aplikasi, tema, database, dan provider utama.
// Halaman: Membuka HabitsScreen sebagai halaman awal.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_colors.dart';
import 'database/app_database.dart';
import 'providers/habit_provider.dart';
import 'providers/stats_provider.dart';
import 'repositories/habit_repository.dart';
import 'screens/habits_screen.dart';

final ThemeData habitlyTheme = _buildHabitlyTheme();

final TextTheme _habitlyTextTheme = const TextTheme(
  displaySmall: TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    height: 1.12,
  ),
  headlineMedium: TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
  ),
  titleLarge: TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.25,
  ),
  titleMedium: TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
  ),
  titleSmall: TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.35,
  ),
  bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.45),
  bodyMedium: TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
  ),
  bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.4),
  labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.3),
  labelMedium: TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
  ),
  labelSmall: TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.25,
  ),
).apply(fontFamily: 'Inter');

ThemeData _buildHabitlyTheme() {
  final scheme = AppColors.lightScheme();
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: scheme.outline),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.lightBackground,
    fontFamily: 'Inter',
    textTheme: _habitlyTextTheme,
    visualDensity: VisualDensity.standard,
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: border.copyWith(borderSide: BorderSide(color: scheme.error)),
      focusedErrorBorder: border.copyWith(
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 76,
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outline.withValues(alpha: .55),
    ),
  );
}

void main() => runApp(const HabitlyApp());

class HabitlyApp extends StatefulWidget {
  const HabitlyApp({super.key});

  @override
  State<HabitlyApp> createState() => _HabitlyAppState();
}

class _HabitlyAppState extends State<HabitlyApp> {
  late final AppDatabase _database;
  late final HabitRepository _repository;
  late final HabitProvider _habits;
  late final StatsProvider _stats;

  @override
  void initState() {
    super.initState();
    _database = AppDatabase();
    _repository = HabitRepository(_database);
    _habits = HabitProvider(repository: _repository);
    _stats = StatsProvider(_repository);
    _habits.load();
  }

  @override
  void dispose() {
    _habits.dispose();
    _stats.dispose();
    _database.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _habits),
        ChangeNotifierProvider.value(value: _stats),
      ],
      child: MaterialApp(
        title: 'Habitly',
        debugShowCheckedModeBanner: false,
        theme: habitlyTheme,
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const HabitsScreen(),
      ),
    );
  }
}
