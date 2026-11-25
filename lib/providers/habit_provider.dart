// Fungsi: Memuat dan mengubah data kebiasaan melalui repository.
// Halaman: Menyediakan data untuk HabitsScreen dan HabitFormScreen.
import 'package:flutter/foundation.dart';

import '../core/date_utils.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import '../repositories/habit_repository.dart';

class HabitProvider extends ChangeNotifier {
  HabitProvider({required this.repository, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _selectedDate = HabitDates.day((clock ?? DateTime.now)());

  final HabitRepository repository;
  final DateTime Function() _clock;

  static const _motivations = [
    'Langkah kecil yang diulang akan terasa besar.',
    'Konsisten lebih penting daripada sempurna.',
    'Satu kebiasaan baik dimulai hari ini.',
    'Berikan waktu untuk perubahan tumbuh.',
    'Kemajuanmu layak dirayakan.',
  ];

  List<Habit> _habits = [];
  List<Habit> _archivedHabits = [];
  List<HabitLog> _logs = [];
  DateTime _selectedDate;
  bool _loading = false;
  String? _error;

  DateTime get today => HabitDates.day(_clock());
  DateTime get selectedDate => _selectedDate;
  List<Habit> get habits => List.unmodifiable(_habits);
  List<Habit> get archivedHabits => List.unmodifiable(_archivedHabits);
  List<HabitLog> get logs => List.unmodifiable(_logs);
  bool get loading => _loading;
  String? get error => _error;

  String get greeting {
    final hour = _clock().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  String get motivation =>
      _motivations[today.difference(DateTime(2000)).inDays %
          _motivations.length];

  List<Habit> get scheduledForSelectedDate => _habits
      .where((habit) => habit.isScheduled(_selectedDate))
      .toList(growable: false);

  Set<int> get completedHabitIds => _logs
      .where((log) => HabitDates.key(log.date) == HabitDates.key(_selectedDate))
      .map((log) => log.habitId)
      .toSet();

  int get completedCount => scheduledForSelectedDate
      .where((habit) => completedHabitIds.contains(habit.id))
      .length;

  double get dailyProgress {
    final total = scheduledForSelectedDate.length;
    return total == 0 ? 0 : completedCount / total;
  }

  bool isCompleted(Habit habit, [DateTime? date]) {
    final target = HabitDates.key(date ?? _selectedDate);
    return _logs.any(
      (log) => log.habitId == habit.id && HabitDates.key(log.date) == target,
    );
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _habits = await repository.getHabits();
      _archivedHabits = (await repository.getHabits(includeArchived: true))
          .where((habit) => habit.isArchived)
          .toList();
      await _reloadLogs();
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> selectDate(DateTime date) async {
    _selectedDate = HabitDates.day(date);
    await _reloadLogs();
    notifyListeners();
  }

  Future<void> loadLogsForDate(DateTime date) async {
    final key = HabitDates.key(date);
    final logs = await repository.getLogs(date, date);
    _logs.removeWhere((log) => HabitDates.key(log.date) == key);
    _logs.addAll(logs);
    notifyListeners();
  }

  Future<void> save(Habit habit) async {
    await repository.saveHabit(habit);
    await load();
  }

  Future<void> archive(int id) async {
    await repository.setArchived(id, true);
    await load();
  }

  Future<void> restore(int id) async {
    await repository.setArchived(id, false);
    await load();
  }

  Future<void> deletePermanently(int id) async {
    await repository.deleteHabit(id);
    await load();
  }

  Future<bool> toggle(Habit habit, bool completed, {DateTime? date}) async {
    final target = HabitDates.day(date ?? _selectedDate);
    if (target.isAfter(today)) return false;
    final accepted = await repository.setCompleted(
      habit.id!,
      target,
      completed,
    );
    if (accepted) {
      await loadLogsForDate(target);
    }
    return accepted;
  }

  Future<void> deleteAllData() async {
    await repository.deleteAllData();
    await load();
  }

  Future<void> _reloadLogs() async {
    _logs = await repository.getLogs(_selectedDate, _selectedDate);
  }
}
