// Fungsi: Menampilkan ringkasan hasil dan konsistensi kebiasaan.
// Halaman: Dibuka melalui tombol grafik pada HabitsScreen.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../models/habit_statistics.dart';
import '../providers/stats_provider.dart';
import '../widgets/state_message.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<StatsProvider>().load();
  }

  @override
  Widget build(BuildContext context) => Consumer<StatsProvider>(
    builder: (context, provider, _) {
      final statistics = provider.statistics;
      return Scaffold(
        appBar: AppBar(title: const Text('Statistik')),
        body: _buildBody(context, provider, statistics),
      );
    },
  );

  Widget _buildBody(
    BuildContext context,
    StatsProvider provider,
    HabitStatistics? statistics,
  ) {
    if (provider.loading && statistics == null) {
      return const LoadingMessage();
    }
    if (provider.error != null && statistics == null) {
      return StateMessage(
        icon: Icons.storage_outlined,
        title: 'Statistik belum dapat dimuat',
        message: 'Periksa penyimpanan lalu coba lagi.',
        actionLabel: 'Coba lagi',
        onAction: provider.load,
      );
    }
    if (statistics == null) {
      return const StateMessage(
        icon: Icons.bar_chart_outlined,
        title: 'Statistik belum tersedia',
        message: 'Data statistik akan muncul setelah kebiasaan dimuat.',
      );
    }
    if (statistics.due == 0) {
      return StateMessage(
        icon: Icons.bar_chart_outlined,
        title: 'Belum ada jadwal untuk dihitung',
        message:
            'Statistik akan muncul setelah jadwal kebiasaan mulai berjalan.',
        actionLabel: 'Kembali ke kebiasaan',
        onAction: () {
          Navigator.of(context).maybePop();
        },
      );
    }

    final weeklyLabels = _weeklyLabels(statistics.weeklyRates.length);
    final monthlyLabels = _monthlyLabels(statistics.monthlyRates.length);
    return RefreshIndicator(
      onRefresh: provider.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Ringkasan berdasarkan jadwal kebiasaan yang sudah jatuh tempo.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  _CompletionSummary(statistics: statistics),
                  const SizedBox(height: 12),
                  _StreakSummary(statistics: statistics),
                  const SizedBox(height: 24),
                  _RateSection(
                    title: 'Penyelesaian harian',
                    description: 'Jadwal yang selesai dalam 7 hari terakhir',
                    rates: statistics.weeklyRates,
                    labels: weeklyLabels,
                  ),
                  const SizedBox(height: 12),
                  _RateSection(
                    title: 'Perkembangan bulanan',
                    description: 'Rasio penyelesaian selama 6 bulan terakhir',
                    rates: statistics.monthlyRates,
                    labels: monthlyLabels,
                  ),
                  if (statistics.mostConsistentHabit != null &&
                      statistics.completed > 0) ...[
                    const SizedBox(height: 12),
                    _MostConsistentHabit(name: statistics.mostConsistentHabit!),
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _weeklyLabels(int count) {
    const weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final today = DateTime.now();
    return List.generate(count, (index) {
      final daysAgo = count - index - 1;
      final weekday = today.subtract(Duration(days: daysAgo)).weekday;
      return weekdays[weekday - 1];
    });
  }

  List<String> _monthlyLabels(int count) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final today = DateTime.now();
    return List.generate(count, (index) {
      final monthsAgo = count - index - 1;
      final month = DateTime(today.year, today.month - monthsAgo);
      return months[month.month - 1];
    });
  }
}

class _CompletionSummary extends StatelessWidget {
  const _CompletionSummary({required this.statistics});

  final HabitStatistics statistics;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final percent = (statistics.successRate * 100).round();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tingkat penyelesaian',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$percent%',
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(color: colors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${statistics.completed} dari ${statistics.due} jadwal selesai',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              label: 'Tingkat penyelesaian $percent persen',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: statistics.successRate,
                  minHeight: 10,
                  backgroundColor: colors.surfaceContainerHighest,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakSummary extends StatelessWidget {
  const _StreakSummary({required this.statistics});

  final HabitStatistics statistics;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        children: [
          Expanded(
            child: _StreakValue(
              label: 'Rangkaian saat ini',
              value: statistics.currentStreak,
            ),
          ),
          Container(
            width: 1,
            height: 44,
            color: Theme.of(context).dividerColor,
          ),
          Expanded(
            child: _StreakValue(
              label: 'Rangkaian terbaik',
              value: statistics.bestStreak,
            ),
          ),
        ],
      ),
    ),
  );
}

class _StreakValue extends StatelessWidget {
  const _StreakValue({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('$value hari', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}

class _RateSection extends StatelessWidget {
  const _RateSection({
    required this.title,
    required this.description,
    required this.rates,
    required this.labels,
  });

  final String title;
  final String description;
  final List<double> rates;
  final List<String> labels;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(description, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          _RateChart(rates: rates, labels: labels),
        ],
      ),
    ),
  );
}

class _RateChart extends StatelessWidget {
  const _RateChart({required this.rates, required this.labels});

  final List<double> rates;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      height: 140,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.generate(rates.length, (index) {
          final rate = rates[index].clamp(0.0, 1.0).toDouble();
          final percent = (rate * 100).round();
          final label = labels[index];
          return Expanded(
            child: Semantics(
              label: '$label: $percent persen',
              child: Tooltip(
                message: '$label: $percent%',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    children: [
                      Text('$percent%', style: textTheme.labelSmall),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 16,
                            height: (rate * 82).clamp(4.0, 82.0).toDouble(),
                            decoration: BoxDecoration(
                              color: AppColors.chartBlue,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(label, style: textTheme.labelSmall),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _MostConsistentHabit extends StatelessWidget {
  const _MostConsistentHabit({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Icon(
            Icons.star_outline,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paling konsisten',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(name, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
