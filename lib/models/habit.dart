// Fungsi: Menyimpan data kebiasaan dan jadwal hari aktifnya.
// Halaman: Datanya digunakan oleh daftar dan formulir kebiasaan.
import '../core/date_utils.dart';

class Habit {
  const Habit({
    this.id,
    required this.name,
    this.description = '',
    this.category = 'Umum',
    this.iconCode = 0xe3a5,
    this.colorValue = 0xff6fcf97,
    required this.startDate,
    this.isArchived = false,
    this.weekdays = const {1, 2, 3, 4, 5, 6, 7},
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String name;
  final String description;
  final String category;
  final int iconCode;
  final int colorValue;
  final DateTime startDate;
  final bool isArchived;
  final Set<int> weekdays;
  final String? createdAt;
  final String? updatedAt;

  bool isScheduled(DateTime date) =>
      !isArchived &&
      !HabitDates.day(date).isBefore(HabitDates.day(startDate)) &&
      weekdays.contains(date.weekday);

  Habit copyWith({
    int? id,
    String? name,
    String? description,
    String? category,
    int? iconCode,
    int? colorValue,
    DateTime? startDate,
    bool? isArchived,
    Set<int>? weekdays,
    String? createdAt,
    String? updatedAt,
  }) => Habit(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    category: category ?? this.category,
    iconCode: iconCode ?? this.iconCode,
    colorValue: colorValue ?? this.colorValue,
    startDate: startDate ?? this.startDate,
    isArchived: isArchived ?? this.isArchived,
    weekdays: weekdays ?? this.weekdays,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory Habit.fromMap(Map<String, Object?> row, Set<int> weekdays) => Habit(
    id: row['id'] as int,
    name: row['name'] as String,
    description: row['description'] as String? ?? '',
    category: row['category'] as String,
    iconCode: row['icon_code'] as int,
    colorValue: row['color_value'] as int,
    startDate: HabitDates.fromKey(row['start_date'] as String),
    isArchived: row['is_archived'] == 1,
    weekdays: weekdays,
    createdAt: row['created_at'] as String,
    updatedAt: row['updated_at'] as String,
  );

  Map<String, Object?> toMap({required String now}) => {
    if (id != null) 'id': id,
    'name': name.trim(),
    'description': description.trim(),
    'category': category,
    'icon_code': iconCode,
    'color_value': colorValue,
    'start_date': HabitDates.key(startDate),
    'is_archived': isArchived ? 1 : 0,
    'created_at': createdAt ?? now,
    'updated_at': now,
  };
}
