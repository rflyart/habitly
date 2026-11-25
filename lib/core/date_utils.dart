// Fungsi: Mengubah dan menormalkan tanggal untuk pengolahan data.
// Halaman: Digunakan oleh model, provider, dan repository; bukan tampilan langsung.
class HabitDates {
  const HabitDates._();

  static String key(DateTime date) {
    final local = DateTime(date.year, date.month, date.day);
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  static DateTime fromKey(String value) {
    final parts = value.split('-').map(int.parse).toList();
    return DateTime(parts[0], parts[1], parts[2]);
  }

  static DateTime day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
