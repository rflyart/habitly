import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/database/app_database.dart';
import 'package:habit_tracker/models/habit.dart';
import 'package:habit_tracker/models/habit_day_status.dart';
import 'package:habit_tracker/repositories/habit_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as path;

void main() {
  late AppDatabase appDatabase;
  late HabitRepository repository;
  final now = DateTime(2026, 11, 23, 12);

  setUpAll(sqfliteFfiInit);

  setUp(() {
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    repository = HabitRepository(appDatabase, clock: () => now);
  });

  tearDown(() async => appDatabase.close());

  test(
    'creates and reads a habit with its schedule in one transaction',
    () async {
      final habit = Habit(
        name: 'Minum air',
        startDate: DateTime(2026, 11, 1),
        weekdays: const {1, 3, 5},
      );
      await repository.saveHabit(habit);

      final saved = (await repository.getHabits()).single;
      expect(saved.name, 'Minum air');
      expect(saved.weekdays, {1, 3, 5});
      final db = await appDatabase.database;
      await expectLater(
        db.insert('habit_schedules', {'habit_id': saved.id, 'weekday': 1}),
        throwsA(isA<DatabaseException>()),
      );
    },
  );

  test(
    'ignores duplicate daily logs and cascading delete removes logs',
    () async {
      await repository.saveHabit(
        Habit(
          name: 'Membaca',
          startDate: DateTime(2026, 11, 1),
          weekdays: const {1, 2, 3, 4, 5, 6, 7},
        ),
      );
      final habit = (await repository.getHabits()).single;
      await repository.setCompleted(habit.id!, now, true);
      await repository.setCompleted(habit.id!, now, true);
      expect(await repository.getLogs(now, now), hasLength(1));
      final db = await appDatabase.database;
      await expectLater(
        db.insert('habit_logs', {
          'habit_id': habit.id,
          'completion_date': '2026-11-23',
          'completed_at': now.toIso8601String(),
        }),
        throwsA(isA<DatabaseException>()),
      );

      await repository.deleteHabit(habit.id!);
      expect(await repository.getLogs(now, now), isEmpty);
    },
  );

  test('prevents completion for a future date', () async {
    await repository.saveHabit(
      Habit(
        name: 'Berjalan',
        startDate: DateTime(2026, 11, 1),
        weekdays: const {1, 2, 3, 4, 5, 6, 7},
      ),
    );
    final habit = (await repository.getHabits()).single;
    expect(
      await repository.setCompleted(
        habit.id!,
        now.add(const Duration(days: 1)),
        true,
      ),
      false,
    );
    expect(
      await repository.getLogs(now, now.add(const Duration(days: 1))),
      isEmpty,
    );
  });

  test('prevents completion on days outside the habit schedule', () async {
    await repository.saveHabit(
      Habit(
        name: 'Belajar',
        startDate: DateTime(2026, 11, 23),
        weekdays: const {DateTime.tuesday},
      ),
    );
    final habit = (await repository.getHabits()).single;
    expect(await repository.setCompleted(habit.id!, now, true), isFalse);
    expect(await repository.getLogs(now, now), isEmpty);
  });

  test('database enables foreign keys', () async {
    final db = await appDatabase.database;
    expect(await db.getVersion(), 1);
    final result = await db.rawQuery('PRAGMA foreign_keys');
    expect(result.single.values.single, 1);
    final indexes = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index'",
    );
    expect(
      indexes.map((row) => row['name']),
      contains('idx_habit_logs_completion_date'),
    );
    expect(
      indexes.map((row) => row['name']),
      contains('idx_habit_schedules_habit_id'),
    );
    await expectLater(
      db.insert('habit_schedules', {'habit_id': 999, 'weekday': 1}),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('concurrent database requests share one open connection', () async {
    final databases = await Future.wait([
      appDatabase.database,
      appDatabase.database,
      appDatabase.database,
    ]);

    expect(identical(databases[0], databases[1]), isTrue);
    expect(identical(databases[1], databases[2]), isTrue);
  });

  test(
    'reopening the current schema preserves saved habits and logs',
    () async {
      final directory = await Directory.systemTemp.createTemp('habitly-db-');
      final databasePath = path.join(directory.path, 'habitly.db');
      final firstDatabase = AppDatabase(
        factory: databaseFactoryFfi,
        databasePath: databasePath,
      );
      final firstRepository = HabitRepository(firstDatabase, clock: () => now);
      await firstRepository.saveHabit(
        Habit(
          name: 'Minum air',
          startDate: DateTime(2026, 11, 1),
          weekdays: const {1, 2, 3, 4, 5, 6, 7},
        ),
      );
      final habit = (await firstRepository.getHabits()).single;
      await firstRepository.setCompleted(habit.id!, now, true);
      await firstDatabase.close();

      final reopenedDatabase = AppDatabase(
        factory: databaseFactoryFfi,
        databasePath: databasePath,
      );
      final reopenedRepository = HabitRepository(
        reopenedDatabase,
        clock: () => now,
      );
      expect((await reopenedRepository.getHabits()).single.name, 'Minum air');
      expect(await reopenedRepository.getLogs(now, now), hasLength(1));

      await reopenedDatabase.close();
      await directory.delete(recursive: true);
    },
  );

  test('rejects weekdays outside the Monday-to-Sunday range', () async {
    await repository.saveHabit(
      Habit(
        name: 'Menulis',
        startDate: DateTime(2026, 11, 1),
        weekdays: const {1},
      ),
    );
    final habit = (await repository.getHabits()).single;
    final db = await appDatabase.database;
    await expectLater(
      db.insert('habit_schedules', {'habit_id': habit.id, 'weekday': 8}),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('calculates due rate and consecutive completion streaks', () async {
    await repository.saveHabit(
      Habit(
        name: 'Peregangan',
        startDate: DateTime(2026, 11, 22),
        weekdays: const {1, 2, 3, 4, 5, 6, 7},
      ),
    );
    final habit = (await repository.getHabits()).single;
    await repository.setCompleted(habit.id!, DateTime(2026, 11, 22), true);
    await repository.setCompleted(habit.id!, DateTime(2026, 11, 23), true);

    final stats = await repository.getStatistics(today: now);
    expect(stats.due, 2);
    expect(stats.completed, 2);
    expect(stats.successRate, 1);
    expect(stats.currentStreak, 2);
    expect(stats.bestStreak, 2);
  });

  test('calendar status excludes dates before the habit starts', () async {
    await repository.saveHabit(
      Habit(
        name: 'Tidur cukup',
        startDate: DateTime(2026, 11, 23),
        weekdays: const {1, 2, 3, 4, 5, 6, 7},
      ),
    );

    expect(
      await repository.getDayStatus(DateTime(2026, 11, 22)),
      HabitDayStatus.none,
    );
    expect(await repository.getDayStatus(now), HabitDayStatus.scheduled);
    expect(
      await repository.getDayStatus(DateTime(2026, 11, 24)),
      HabitDayStatus.scheduled,
    );
  });
}
