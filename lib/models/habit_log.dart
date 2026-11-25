// Fungsi: Menyimpan catatan penyelesaian kebiasaan per tanggal.
// Halaman: Datanya dikelola provider; belum ditampilkan langsung di UI.
import '../core/date_utils.dart';

class HabitLog {
  const HabitLog({
    this.id,
    required this.habitId,
    required this.date,
    required this.completedAt,
  });

  final int? id;
  final int habitId;
  final DateTime date;
  final String completedAt;

  factory HabitLog.fromMap(Map<String, Object?> row) => HabitLog(
    id: row['id'] as int,
    habitId: row['habit_id'] as int,
    date: HabitDates.fromKey(row['completion_date'] as String),
    completedAt: row['completed_at'] as String,
  );
}
