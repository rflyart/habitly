// Fungsi: Memuat statistik dari repository.
// Halaman: Menyediakan data untuk StatsScreen.
import 'package:flutter/foundation.dart';

import '../models/habit_statistics.dart';
import '../repositories/habit_repository.dart';

class StatsProvider extends ChangeNotifier {
  StatsProvider(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final HabitRepository _repository;
  final DateTime Function() _clock;
  HabitStatistics? _statistics;
  bool _loading = false;
  String? _error;

  HabitStatistics? get statistics => _statistics;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _statistics = await _repository.getStatistics(today: _clock());
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
