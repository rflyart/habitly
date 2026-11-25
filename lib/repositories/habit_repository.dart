// Fungsi: Menghubungkan provider dengan database SQLite.
// Halaman: Mendukung data habit; tidak menampilkan halaman secara langsung.
import 'package:sqflite/sqflite.dart';

import '../core/date_utils.dart';
import '../core/habit_validator.dart';
import '../database/app_database.dart';
import '../models/habit.dart';
import '../models/habit_day_status.dart';
import '../models/habit_log.dart';
import '../models/habit_statistics.dart';

class HabitRepository {
  HabitRepository(this._appDatabase, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _appDatabase;
  final DateTime Function() _clock;

  Future<List<Habit>> getHabits({bool includeArchived = false}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'habits',
      where: includeArchived ? null : 'is_archived = 0',
      orderBy: 'name COLLATE NOCASE',
    );
    final result = <Habit>[];
    for (final row in rows) {
      final days = await db.query(
        'habit_schedules',
        columns: ['weekday'],
        where: 'habit_id = ?',
        whereArgs: [row['id']],
      );
      result.add(
        Habit.fromMap(row, days.map((day) => day['weekday']! as int).toSet()),
      );
    }
    return result;
  }

  Future<void> saveHabit(Habit habit) async {
    final nameError = HabitValidator.name(habit.name);
    final descriptionError = HabitValidator.description(habit.description);
    final scheduleError = HabitValidator.schedule(habit.weekdays);
    if (nameError != null) {
      throw ArgumentError.value(habit.name, 'name', nameError);
    }
    if (descriptionError != null) {
      throw ArgumentError.value(
        habit.description,
        'description',
        descriptionError,
      );
    }
    if (scheduleError != null) {
      throw ArgumentError.value(habit.weekdays, 'weekdays', scheduleError);
    }
    final db = await _appDatabase.database;
    final now = _clock().toIso8601String();
    await db.transaction((txn) async {
      final values = habit.toMap(now: now)..remove('id');
      final id = habit.id == null
          ? await txn.insert('habits', values)
          : habit.id!;
      if (habit.id != null) {
        await txn.update('habits', values, where: 'id = ?', whereArgs: [id]);
      }
      await txn.delete(
        'habit_schedules',
        where: 'habit_id = ?',
        whereArgs: [id],
      );
      final batch = txn.batch();
      for (final weekday in habit.weekdays) {
        batch.insert('habit_schedules', {'habit_id': id, 'weekday': weekday});
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> setArchived(int id, bool archived) async {
    final db = await _appDatabase.database;
    await db.update(
      'habits',
      {
        'is_archived': archived ? 1 : 0,
        'updated_at': _clock().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteHabit(int id) async {
    final db = await _appDatabase.database;
    await db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAllData() => _appDatabase.deleteAllData();

  Future<List<HabitLog>> getLogs(DateTime from, DateTime to) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'habit_logs',
      where: 'completion_date BETWEEN ? AND ?',
      whereArgs: [HabitDates.key(from), HabitDates.key(to)],
      orderBy: 'completion_date',
    );
    return rows.map(HabitLog.fromMap).toList();
  }

  Future<bool> setCompleted(int habitId, DateTime date, bool completed) async {
    final target = HabitDates.day(date);
    if (target.isAfter(HabitDates.day(_clock()))) return false;
    final matches = (await getHabits()).where((item) => item.id == habitId);
    if (matches.isEmpty || !matches.first.isScheduled(target)) return false;
    final db = await _appDatabase.database;
    if (completed) {
      await db.insert('habit_logs', {
        'habit_id': habitId,
        'completion_date': HabitDates.key(target),
        'completed_at': _clock().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db.delete(
        'habit_logs',
        where: 'habit_id = ? AND completion_date = ?',
        whereArgs: [habitId, HabitDates.key(target)],
      );
    }
    return true;
  }

  Future<HabitStatistics> getStatistics({DateTime? today}) async {
    final date = HabitDates.day(today ?? _clock());
    final habits = await getHabits();
    if (habits.isEmpty) {
      return const HabitStatistics(
        completed: 0,
        due: 0,
        currentStreak: 0,
        bestStreak: 0,
        weeklyRates: [],
        monthlyRates: [],
      );
    }
    final firstDay = habits
        .map((h) => HabitDates.day(h.startDate))
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final logs = await getLogs(firstDay, date);
    final done = logs
        .map((log) => '${log.habitId}:${HabitDates.key(log.date)}')
        .toSet();
    var due = 0;
    var completed = 0;
    for (
      var day = firstDay;
      !day.isAfter(date);
      day = day.add(const Duration(days: 1))
    ) {
      for (final habit in habits) {
        if (!habit.isScheduled(day)) continue;
        due++;
        if (done.contains('${habit.id}:${HabitDates.key(day)}')) completed++;
      }
    }
    final weekly = [
      for (var offset = 6; offset >= 0; offset--)
        _rateForRange(
          date.subtract(Duration(days: offset)),
          date.subtract(Duration(days: offset)),
          habits,
          done,
          date,
        ),
    ];
    final monthly = [
      for (var offset = 5; offset >= 0; offset--)
        _monthRate(date, offset, habits, done),
    ];
    final currentStreak = _currentStreak(date, firstDay, habits, done);
    final bestStreak = _bestStreak(firstDay, date, habits, done);
    String? bestName;
    var bestRate = -1.0;
    for (final habit in habits) {
      var count = 0;
      var total = 0;
      for (
        var day = firstDay;
        !day.isAfter(date);
        day = day.add(const Duration(days: 1))
      ) {
        if (!habit.isScheduled(day)) continue;
        total++;
        if (done.contains('${habit.id}:${HabitDates.key(day)}')) count++;
      }
      final rate = total == 0 ? 0.0 : count / total;
      if (rate > bestRate) {
        bestRate = rate;
        bestName = habit.name;
      }
    }
    return HabitStatistics(
      completed: completed,
      due: due,
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      weeklyRates: weekly,
      monthlyRates: monthly,
      mostConsistentHabit: bestName,
    );
  }

  Future<HabitDayStatus> getDayStatus(DateTime date) async {
    final day = HabitDates.day(date);
    return (await getStatusesForRange(day, day))[HabitDates.key(day)]!;
  }

  Future<Map<String, HabitDayStatus>> getStatusesForRange(
    DateTime from,
    DateTime to,
  ) async {
    final start = HabitDates.day(from);
    final end = HabitDates.day(to);
    final habits = await getHabits();
    final logs = await getLogs(start, end);
    final completedByDate = <String, Set<int>>{};
    for (final log in logs) {
      completedByDate
          .putIfAbsent(HabitDates.key(log.date), () => <int>{})
          .add(log.habitId);
    }
    final statuses = <String, HabitDayStatus>{};
    for (
      var day = start;
      !day.isAfter(end);
      day = day.add(const Duration(days: 1))
    ) {
      final key = HabitDates.key(day);
      final due = habits.where((habit) => habit.isScheduled(day)).toList();
      if (due.isEmpty) {
        statuses[key] = HabitDayStatus.none;
        continue;
      }
      if (day.isAfter(HabitDates.day(_clock()))) {
        statuses[key] = HabitDayStatus.scheduled;
        continue;
      }
      final done = completedByDate[key] ?? const <int>{};
      final count = due.where((habit) => done.contains(habit.id)).length;
      if (count == due.length) {
        statuses[key] = HabitDayStatus.allComplete;
      } else if (count > 0) {
        statuses[key] = HabitDayStatus.partial;
      } else if (day.isBefore(HabitDates.day(_clock()))) {
        statuses[key] = HabitDayStatus.missed;
      } else {
        statuses[key] = HabitDayStatus.scheduled;
      }
    }
    return statuses;
  }

  double _monthRate(
    DateTime today,
    int offset,
    List<Habit> habits,
    Set<String> done,
  ) {
    final month = DateTime(today.year, today.month - offset);
    final end = DateTime(
      month.year,
      month.month + 1,
    ).subtract(const Duration(days: 1));
    return _rateForRange(month, end, habits, done, today);
  }

  double _rateForRange(
    DateTime from,
    DateTime to,
    List<Habit> habits,
    Set<String> done,
    DateTime today,
  ) {
    var due = 0;
    var completed = 0;
    for (
      var day = from;
      !day.isAfter(to) && !day.isAfter(today);
      day = day.add(const Duration(days: 1))
    ) {
      for (final habit in habits) {
        if (!habit.isScheduled(day)) continue;
        due++;
        if (done.contains('${habit.id}:${HabitDates.key(day)}')) completed++;
      }
    }
    return due == 0 ? 0 : completed / due;
  }

  int _currentStreak(
    DateTime today,
    DateTime earliestDate,
    List<Habit> habits,
    Set<String> done,
  ) {
    var streak = 0;
    for (
      var day = today;
      !day.isBefore(earliestDate);
      day = day.subtract(const Duration(days: 1))
    ) {
      final scheduled = habits
          .where((habit) => habit.isScheduled(day))
          .toList();
      if (scheduled.isEmpty) continue;
      final complete = scheduled.every(
        (habit) => done.contains('${habit.id}:${HabitDates.key(day)}'),
      );
      if (complete) {
        streak++;
      } else if (streak == 0 && HabitDates.key(day) == HabitDates.key(today)) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  int _bestStreak(
    DateTime from,
    DateTime to,
    List<Habit> habits,
    Set<String> done,
  ) {
    var best = 0;
    var streak = 0;
    for (
      var day = from;
      !day.isAfter(to);
      day = day.add(const Duration(days: 1))
    ) {
      final scheduled = habits.where((habit) => habit.isScheduled(day));
      if (scheduled.isEmpty) continue;
      if (scheduled.every(
        (habit) => done.contains('${habit.id}:${HabitDates.key(day)}'),
      )) {
        streak++;
        if (streak > best) best = streak;
      } else {
        streak = 0;
      }
    }
    return best;
  }
}
