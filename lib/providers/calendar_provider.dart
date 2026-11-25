// Fungsi: Mengelola tanggal dan status habit untuk kalender.
// Halaman: Belum digunakan oleh screen yang dipasang di main.dart.
import 'package:flutter/foundation.dart';

import '../core/date_utils.dart';
import '../models/habit.dart';
import '../models/habit_day_status.dart';
import '../repositories/habit_repository.dart';

class CalendarProvider extends ChangeNotifier {
  CalendarProvider({
    required this.repository,
    DateTime Function()? clock,
    this.firstWeekday = DateTime.monday,
  }) : _clock = clock ?? DateTime.now,
       _selectedDate = HabitDates.day((clock ?? DateTime.now)()),
       _displayedMonth = DateTime(
         (clock ?? DateTime.now)().year,
         (clock ?? DateTime.now)().month,
       );

  final HabitRepository repository;
  final DateTime Function() _clock;
  int firstWeekday;
  DateTime _selectedDate;
  DateTime _displayedMonth;
  List<Habit> _habits = [];
  Map<String, HabitDayStatus> _statuses = {};
  bool _loading = false;
  String? _error;

  DateTime get selectedDate => _selectedDate;
  DateTime get today => HabitDates.day(_clock());
  DateTime get displayedMonth => _displayedMonth;
  List<Habit> get selectedHabits => List.unmodifiable(
    _habits.where((habit) => habit.isScheduled(_selectedDate)),
  );
  Map<String, HabitDayStatus> get statuses => Map.unmodifiable(_statuses);
  bool get loading => _loading;
  String? get error => _error;

  DateTime get gridStart {
    final first = DateTime(_displayedMonth.year, _displayedMonth.month);
    final offset = (first.weekday - firstWeekday + 7) % 7;
    return first.subtract(Duration(days: offset));
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _habits = await repository.getHabits();
      final start = gridStart;
      _statuses = await repository.getStatusesForRange(
        start,
        start.add(const Duration(days: 41)),
      );
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> selectDate(DateTime date) async {
    _selectedDate = HabitDates.day(date);
    if (_selectedDate.month != _displayedMonth.month ||
        _selectedDate.year != _displayedMonth.year) {
      _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
    }
    await load();
  }

  Future<void> previousMonth() async {
    await _shiftMonth(-1);
  }

  Future<void> nextMonth() async {
    await _shiftMonth(1);
  }

  Future<void> showToday() async {
    _selectedDate = HabitDates.day(_clock());
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
    await load();
  }

  Future<void> setFirstWeekday(int weekday) async {
    if (weekday < DateTime.monday || weekday > DateTime.sunday) return;
    firstWeekday = weekday;
    await load();
  }

  Future<void> _shiftMonth(int offset) async {
    final month = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + offset,
    );
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    final day = _selectedDate.day > lastDay ? lastDay : _selectedDate.day;
    _displayedMonth = month;
    _selectedDate = DateTime(month.year, month.month, day);
    await load();
  }

  HabitDayStatus statusFor(DateTime date) =>
      _statuses[HabitDates.key(date)] ?? HabitDayStatus.none;
}
