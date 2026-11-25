// Fungsi: Menyimpan hasil perhitungan statistik kebiasaan.
// Halaman: Datanya ditampilkan pada StatsScreen.
class HabitStatistics {
  const HabitStatistics({
    required this.completed,
    required this.due,
    required this.currentStreak,
    required this.bestStreak,
    required this.weeklyRates,
    required this.monthlyRates,
    this.mostConsistentHabit,
  });

  final int completed;
  final int due;
  final int currentStreak;
  final int bestStreak;
  final List<double> weeklyRates;
  final List<double> monthlyRates;
  final String? mostConsistentHabit;

  double get successRate => due == 0 ? 0 : completed / due;
}
