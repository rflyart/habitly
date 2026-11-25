// Fungsi: Memeriksa aturan nama, deskripsi, dan jadwal habit.
// Halaman: Validasi digunakan pada HabitFormScreen dan repository.
class HabitValidator {
  const HabitValidator._();

  static String? name(String value) {
    final length = value.trim().runes.length;
    if (length < 2) return 'Nama kebiasaan minimal 2 karakter.';
    if (length > 50) return 'Nama kebiasaan maksimal 50 karakter.';
    return null;
  }

  static String? description(String value) =>
      value.runes.length > 200 ? 'Deskripsi maksimal 200 karakter.' : null;

  static String? schedule(Set<int> weekdays) => weekdays.isEmpty
      ? 'Pilih minimal satu hari.'
      : weekdays.any((day) => day < 1 || day > 7)
      ? 'Pilihan hari tidak valid.'
      : null;
}
