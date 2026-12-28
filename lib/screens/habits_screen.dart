// Fungsi: Menampilkan daftar kebiasaan serta navigasi ke formulir dan statistik.
// Halaman: Halaman utama Habitly.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../widgets/confirmation_dialog.dart';
import '../widgets/habit_tile.dart';
import '../widgets/state_message.dart';
import 'habit_form_screen.dart';
import 'stats_screen.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  Future<void> _edit(BuildContext context, Habit habit) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => HabitFormScreen(habit: habit),
        fullscreenDialog: true,
      ),
    );
  }

  Future<void> _delete(BuildContext context, Habit habit) async {
    final confirmed = await confirmAction(
      context,
      title: 'Hapus kebiasaan?',
      message: 'kebiasaan dan seluruh catatannya akan dihapus permanen.',
      confirmLabel: 'Hapus',
    );
    if (!confirmed || !context.mounted) return;
    await context.read<HabitProvider>().deletePermanently(habit.id!);
  }

  @override
  Widget build(BuildContext context) => Consumer<HabitProvider>(
    builder: (context, provider, _) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Habitly'),
          actions: [
            IconButton(
              tooltip: 'Lihat statistik',
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
              ),
              icon: const Icon(Icons.bar_chart_outlined),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => const HabitFormScreen(),
              fullscreenDialog: true,
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Tambah kebiasaan'),
        ),
        body: provider.loading && provider.habits.isEmpty
            ? const LoadingMessage()
            : provider.error != null && provider.habits.isEmpty
            ? StateMessage(
                icon: Icons.storage_outlined,
                title: 'Data belum dapat dimuat',
                message: 'Periksa penyimpanan lalu coba lagi.',
                actionLabel: 'Coba lagi',
                onAction: provider.load,
              )
            : provider.habits.isEmpty
            ? StateMessage(
                icon: Icons.checklist_outlined,
                title: 'Belum ada kebiasaan',
                message: 'Tambahkan kebiasaan pertama untuk memulai.',
                actionLabel: 'Tambah kebiasaan',
                onAction: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const HabitFormScreen(),
                    fullscreenDialog: true,
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: provider.habits.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final habit = provider.habits[index];
                  return HabitTile(
                    habit: habit,
                    completed: false,
                    readOnly: true,
                    onTap: () => _edit(context, habit),
                    onDelete: () => _delete(context, habit),
                  );
                },
              ),
      );
    },
  );
}
