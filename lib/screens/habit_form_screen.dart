// Fungsi: Mengisi data untuk membuat atau mengubah kebiasaan.
// Halaman: Halaman formulir yang dibuka dari HabitsScreen.
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/date_utils.dart';
import '../core/habit_icons.dart';
import '../core/habit_validator.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';

class HabitFormScreen extends StatefulWidget {
  const HabitFormScreen({this.habit, super.key});

  final Habit? habit;

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  static const _categories = [
    'Kesehatan',
    'Belajar',
    'Produktivitas',
    'Perawatan diri',
    'Spiritual',
    'Umum',
  ];
  static const _weekdayLabels = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late String _category;
  late DateTime _startDate;
  late Set<int> _weekdays;
  late int _iconCode;
  late int _colorValue;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    _nameController = TextEditingController(text: habit?.name ?? '');
    _descriptionController = TextEditingController(
      text: habit?.description ?? '',
    );
    _category = habit?.category ?? _categories.first;
    _startDate = habit?.startDate ?? HabitDates.day(DateTime.now());
    _weekdays = {...?habit?.weekdays};
    if (habit == null) _weekdays = {1, 2, 3, 4, 5, 6, 7};
    _iconCode = habit?.iconCode ?? HabitIcons.values.first.codePoint;
    _colorValue = habit?.colorValue ?? AppColors.habitPalette.first.toARGB32();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _chooseStartDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: 'Pilih tanggal mulai',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (selected != null) setState(() => _startDate = HabitDates.day(selected));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final scheduleError = HabitValidator.schedule(_weekdays);
    if (scheduleError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(scheduleError)));
      return;
    }
    setState(() => _saving = true);
    try {
      final habit = Habit(
        id: widget.habit?.id,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _category,
        iconCode: _iconCode,
        colorValue: _colorValue,
        startDate: _startDate,
        isArchived: widget.habit?.isArchived ?? false,
        weekdays: _weekdays,
        createdAt: widget.habit?.createdAt,
      );
      await context.read<HabitProvider>().save(habit);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kebiasaan belum tersimpan. $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.habit == null ? 'Kebiasaan baru' : 'Ubah kebiasaan'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            constraints.maxWidth < 360 ? 12 : 16,
            8,
            constraints.maxWidth < 360 ? 12 : 16,
            28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          autofocus: widget.habit == null,
                          textCapitalization: TextCapitalization.sentences,
                          maxLength: 50,
                          decoration: const InputDecoration(
                            labelText: 'Nama kebiasaan',
                            hintText: 'Contoh: Membaca 10 menit',
                            helperText: 'Gunakan nama yang mudah diingat.',
                          ),
                          validator: (value) => value == null
                              ? 'Nama kebiasaan wajib diisi.'
                              : HabitValidator.name(value),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descriptionController,
                          textCapitalization: TextCapitalization.sentences,
                          maxLength: 200,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Catatan (opsional)',
                            hintText: 'Tambahkan detail jika diperlukan',
                          ),
                          validator: (value) => value == null
                              ? null
                              : HabitValidator.description(value),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _category,
                          decoration: const InputDecoration(
                            labelText: 'Kategori',
                          ),
                          items: _categories
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category,
                                  child: Text(category),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _category = value);
                            }
                          },
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Hari jadwal',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: List.generate(_weekdayLabels.length, (
                            index,
                          ) {
                            final weekday = index + 1;
                            final selected = _weekdays.contains(weekday);
                            return Semantics(
                              label:
                                  '${_weekdayLabels[index]}${selected ? ', dipilih' : ''}',
                              child: FilterChip(
                                label: Text(_weekdayLabels[index]),
                                selected: selected,
                                showCheckmark: false,
                                onSelected: (value) => setState(() {
                                  if (value) {
                                    _weekdays.add(weekday);
                                  } else {
                                    _weekdays.remove(weekday);
                                  }
                                }),
                              ),
                            );
                          }),
                        ),
                        if (_weekdays.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Pilih minimal satu hari.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: colors.error),
                            ),
                          ),
                        const SizedBox(height: 24),
                        Text(
                          'Tanggal mulai',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _chooseStartDate,
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text(
                            MaterialLocalizations.of(context)
                                .formatMediumDate(_startDate),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Ikon',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final icon in HabitIcons.values)
                              Semantics(
                                button: true,
                                selected: icon.codePoint == _iconCode,
                                label: 'Pilih ikon ${_iconName(icon)}',
                                child: SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: IconButton.filledTonal(
                                    tooltip: 'Pilih ikon ${_iconName(icon)}',
                                    onPressed: () => setState(
                                      () => _iconCode = icon.codePoint,
                                    ),
                                    style: IconButton.styleFrom(
                                      backgroundColor:
                                          icon.codePoint == _iconCode
                                          ? colors.primaryContainer
                                          : colors.surfaceContainer,
                                      foregroundColor: colors.onSurface,
                                    ),
                                    icon: Icon(icon),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Warna',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final color in AppColors.habitPalette)
                              Semantics(
                                button: true,
                                selected: color.toARGB32() == _colorValue,
                                label: 'Pilih warna ${_colorName(color)}',
                                child: SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: IconButton(
                                    tooltip: 'Pilih warna ${_colorName(color)}',
                                    onPressed: () => setState(
                                      () => _colorValue = color.toARGB32(),
                                    ),
                                    style: IconButton.styleFrom(
                                      backgroundColor: color,
                                      side: BorderSide(
                                        color: color.toARGB32() == _colorValue
                                            ? colors.onSurface
                                            : colors.outline,
                                        width: color.toARGB32() == _colorValue
                                            ? 2
                                            : 1,
                                      ),
                                    ),
                                    icon: color.toARGB32() == _colorValue
                                        ? Icon(
                                            Icons.check,
                                            color: colors.onSurface,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: Text(
                            _saving ? 'Menyimpan…' : 'Simpan kebiasaan',
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).maybePop(),
                          child: const Text('Batal'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _iconName(IconData icon) => switch (HabitIcons.values.indexOf(icon)) {
    0 => 'air',
    1 => 'buku',
    2 => 'jalan',
    3 => 'meditasi',
    4 => 'istirahat',
    5 => 'olahraga',
    6 => 'alam',
    _ => 'catatan',
  };

  String _colorName(Color color) =>
      switch (AppColors.habitPalette.indexOf(color)) {
        0 => 'hijau',
        1 => 'biru',
        2 => 'ungu',
        3 => 'jingga',
        4 => 'merah muda',
        5 => 'toska',
        6 => 'hijau limau',
        _ => 'abu-abu',
      };
}
