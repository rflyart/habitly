// Fungsi: Menyediakan ikon yang dapat dipilih untuk habit.
// Halaman: Ikon dipilih pada HabitFormScreen dan ditampilkan di HabitTile.
import 'package:material_ui/material_ui.dart';

abstract final class HabitIcons {
  static const values = <IconData>[
    Icons.water_drop_outlined,
    Icons.menu_book_outlined,
    Icons.directions_walk_outlined,
    Icons.self_improvement_outlined,
    Icons.bedtime_outlined,
    Icons.fitness_center_outlined,
    Icons.eco_outlined,
    Icons.edit_note_outlined,
  ];

  static IconData fromCode(int code) => values.firstWhere(
    (icon) => icon.codePoint == code,
    orElse: () => values.first,
  );
}
