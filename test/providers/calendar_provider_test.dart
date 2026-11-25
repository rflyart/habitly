import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/database/app_database.dart';
import 'package:habit_tracker/models/habit.dart';
import 'package:habit_tracker/models/habit_day_status.dart';
import 'package:habit_tracker/providers/calendar_provider.dart';
import 'package:habit_tracker/repositories/habit_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late HabitRepository repository;
  final today = DateTime(2026, 11, 23, 12);

  setUpAll(sqfliteFfiInit);

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    repository = HabitRepository(database, clock: () => today);
  });

  tearDown(() async => database.close());

  test(
    'uses Monday as the first day and includes adjacent calendar dates',
    () async {
      final calendar = CalendarProvider(
        repository: repository,
        clock: () => today,
      );
      await repository.saveHabit(
        Habit(
          name: 'Jalan pagi',
          startDate: DateTime(2026, 11, 23),
          weekdays: const {1, 2, 3, 4, 5, 6, 7},
        ),
      );
      await calendar.load();

      expect(calendar.gridStart, DateTime(2026, 10, 26));
      expect(calendar.statusFor(DateTime(2026, 11, 22)), HabitDayStatus.none);
      expect(calendar.statusFor(today), HabitDayStatus.scheduled);
      expect(calendar.selectedHabits, hasLength(1));
      await calendar.nextMonth();
      expect(calendar.displayedMonth, DateTime(2026, 12));
      expect(calendar.selectedDate, DateTime(2026, 12, 23));
      await calendar.showToday();
      expect(calendar.displayedMonth, DateTime(2026, 11));
      calendar.dispose();
    },
  );
}
