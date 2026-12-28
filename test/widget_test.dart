import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/date_utils.dart';
import 'package:habit_tracker/database/app_database.dart';
import 'package:habit_tracker/models/habit.dart';
import 'package:habit_tracker/models/habit_day_status.dart';
import 'package:habit_tracker/models/habit_log.dart';
import 'package:habit_tracker/models/habit_statistics.dart';
import 'package:habit_tracker/main.dart' show habitlyTheme;
import 'package:habit_tracker/providers/habit_provider.dart';
import 'package:habit_tracker/repositories/habit_repository.dart';
import 'package:habit_tracker/screens/habits_screen.dart';
import 'package:provider/provider.dart';

class MemoryHabitRepository extends HabitRepository {
  MemoryHabitRepository() : super(AppDatabase());

  final _habits = <Habit>[];
  int _nextId = 1;

  @override
  Future<List<Habit>> getHabits({bool includeArchived = false}) async =>
      _habits.where((habit) => includeArchived || !habit.isArchived).toList();

  @override
  Future<void> saveHabit(Habit habit) async {
    final saved = habit.copyWith(id: habit.id ?? _nextId++);
    final index = _habits.indexWhere((item) => item.id == saved.id);
    if (index == -1) {
      _habits.add(saved);
    } else {
      _habits[index] = saved;
    }
  }

  @override
  Future<void> setArchived(int id, bool archived) async {
    final index = _habits.indexWhere((habit) => habit.id == id);
    if (index != -1) {
      _habits[index] = _habits[index].copyWith(isArchived: archived);
    }
  }

  @override
  Future<void> deleteHabit(int id) async {
    _habits.removeWhere((habit) => habit.id == id);
  }

  @override
  Future<List<HabitLog>> getLogs(DateTime from, DateTime to) async => [];

  @override
  Future<bool> setCompleted(int habitId, DateTime date, bool completed) async =>
      true;

  @override
  Future<HabitStatistics> getStatistics({DateTime? today}) async =>
      const HabitStatistics(
        completed: 0,
        due: 0,
        currentStreak: 0,
        bestStreak: 0,
        weeklyRates: [],
        monthlyRates: [],
      );

  @override
  Future<HabitDayStatus> getDayStatus(DateTime date) async =>
      HabitDayStatus.none;

  @override
  Future<Map<String, HabitDayStatus>> getStatusesForRange(
    DateTime from,
    DateTime to,
  ) async => {
    for (
      var day = HabitDates.day(from);
      !day.isAfter(HabitDates.day(to));
      day = day.add(const Duration(days: 1))
    )
      HabitDates.key(day): HabitDayStatus.none,
  };
}

void main() {
  late HabitProvider provider;

  setUp(() async {
    provider = HabitProvider(repository: MemoryHabitRepository());
    await provider.load();
  });

  tearDown(() => provider.dispose());

  Future<void> waitForData(
    bool Function() condition,
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (!condition() && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
    expect(condition(), isTrue);
  }

  testWidgets('creates, edits, and deletes a habit', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(theme: habitlyTheme, home: const HabitsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum ada kebiasaan'), findsOneWidget);

    await tester.tap(find.text('Tambah kebiasaan').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Membaca buku');
    await tester.ensureVisible(find.text('Simpan kebiasaan'));
    await tester.tap(find.text('Simpan kebiasaan'));
    await waitForData(
      () =>
          !provider.loading &&
          provider.habits.any((habit) => habit.name == 'Membaca buku'),
      tester,
    );
    expect(find.text('Membaca buku'), findsOneWidget);

    await tester.tap(find.text('Membaca buku'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Membaca rutin');
    await tester.ensureVisible(find.text('Simpan kebiasaan'));
    await tester.tap(find.text('Simpan kebiasaan'));
    await waitForData(
      () =>
          !provider.loading &&
          provider.habits.any((habit) => habit.name == 'Membaca rutin'),
      tester,
    );
    expect(find.text('Membaca rutin'), findsOneWidget);
    expect(find.text('Membaca buku'), findsNothing);

    await tester.tap(find.byTooltip('Hapus Membaca rutin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus').last);
    await waitForData(
      () => !provider.loading && provider.habits.isEmpty,
      tester,
    );
    expect(find.text('Belum ada kebiasaan'), findsOneWidget);
  });
}
