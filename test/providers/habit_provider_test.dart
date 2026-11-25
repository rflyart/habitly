import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/database/app_database.dart';
import 'package:habit_tracker/models/habit.dart';
import 'package:habit_tracker/providers/habit_provider.dart';
import 'package:habit_tracker/repositories/habit_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late HabitRepository repository;
  late HabitProvider provider;
  final today = DateTime(2026, 11, 23, 12);

  setUpAll(sqfliteFfiInit);

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    repository = HabitRepository(database, clock: () => today);
    provider = HabitProvider(repository: repository, clock: () => today);
  });

  tearDown(() async {
    provider.dispose();
    await database.close();
  });

  test('updates today progress immediately when checklist changes', () async {
    await provider.save(
      Habit(
        name: 'Minum air',
        startDate: DateTime(2026, 11, 1),
        weekdays: const {1, 2, 3, 4, 5, 6, 7},
      ),
    );
    final habit = provider.habits.single;
    expect(provider.completedCount, 0);
    expect(provider.dailyProgress, 0);

    expect(await provider.toggle(habit, true), isTrue);
    expect(provider.completedCount, 1);
    expect(provider.dailyProgress, 1);
    expect(provider.isCompleted(habit), isTrue);

    expect(await provider.toggle(habit, false), isTrue);
    expect(provider.completedCount, 0);
    expect(provider.isCompleted(habit), isFalse);
  });

  test('archives habits out of the active list and restores them', () async {
    await provider.save(
      Habit(
        name: 'Membaca',
        startDate: DateTime(2026, 11, 1),
        weekdays: const {1},
      ),
    );
    final id = provider.habits.single.id!;
    await provider.archive(id);
    expect(provider.habits, isEmpty);
    expect(provider.archivedHabits, hasLength(1));

    await provider.restore(id);
    expect(provider.habits, hasLength(1));
    expect(provider.archivedHabits, isEmpty);
  });
}
