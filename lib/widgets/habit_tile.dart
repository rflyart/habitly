// Fungsi: Menampilkan ringkasan habit beserta tombol aksinya.
// Halaman: Digunakan pada daftar di HabitsScreen.
import 'package:material_ui/material_ui.dart';

import '../core/habit_icons.dart';
import '../models/habit.dart';

enum HabitAction { edit, archive, restore, delete }

class HabitTile extends StatelessWidget {
  const HabitTile({
    required this.habit,
    required this.completed,
    this.readOnly = false,
    this.disabled = false,
    this.onChanged,
    this.onAction,
    this.onTap,
    this.onDelete,
    super.key,
  });

  final Habit habit;
  final bool completed;
  final bool readOnly;
  final bool disabled;
  final ValueChanged<bool>? onChanged;
  final ValueChanged<HabitAction>? onAction;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        minLeadingWidth: 48,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Semantics(
          label: 'Ikon ${habit.category}',
          image: true,
          child: CircleAvatar(
            backgroundColor: Color(habit.colorValue).withValues(alpha: .2),
            foregroundColor: colors.onSurface,
            child: Icon(HabitIcons.fromCode(habit.iconCode)),
          ),
        ),
        title: Text(
          habit.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            decoration: completed ? TextDecoration.lineThrough : null,
            color: completed ? colors.onSurfaceVariant : colors.onSurface,
          ),
        ),
        subtitle: Text(
          habit.description.isEmpty
              ? habit.category
              : '${habit.category} · ${habit.description}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: onTap,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!readOnly)
              SizedBox(
                width: 48,
                height: 48,
                child: Checkbox(
                  value: completed,
                  onChanged: disabled || onChanged == null
                      ? null
                      : (value) => onChanged!(value ?? false),
                  semanticLabel:
                      '${completed ? 'Batalkan' : 'Tandai'} ${habit.name}',
                ),
              ),
            if (onAction != null)
              PopupMenuButton<HabitAction>(
                tooltip: 'Aksi untuk ${habit.name}',
                onSelected: onAction,
                itemBuilder: (context) => [
                  if (!habit.isArchived)
                    const PopupMenuItem(
                      value: HabitAction.edit,
                      child: Text('Ubah'),
                    ),
                  PopupMenuItem(
                    value: habit.isArchived
                        ? HabitAction.restore
                        : HabitAction.archive,
                    child: Text(habit.isArchived ? 'Pulihkan' : 'Arsipkan'),
                  ),
                  const PopupMenuItem(
                    value: HabitAction.delete,
                    child: Text('Hapus permanen'),
                  ),
                ],
              ),
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                tooltip: 'Hapus ${habit.name}',
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
      ),
    );
  }
}
