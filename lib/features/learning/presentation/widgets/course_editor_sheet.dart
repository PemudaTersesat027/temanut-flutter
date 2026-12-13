import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/status_card.dart';
import '../../application/learning_controller.dart';

Future<bool> showCourseEditorSheet(BuildContext context) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const CourseEditorSheet(),
  );
  return saved ?? false;
}

class CourseEditorSheet extends ConsumerStatefulWidget {
  const CourseEditorSheet({super.key});

  @override
  ConsumerState<CourseEditorSheet> createState() => _CourseEditorSheetState();
}

class _CourseEditorSheetState extends ConsumerState<CourseEditorSheet> {
  static const _typeOptions = <String, String>{
    'tuton': 'Tuton',
    'praktik': 'Praktik',
    'berpraktik': 'Berpraktik',
  };

  static const _typeHints = <String, String>{
    'tuton': 'Delapan sesi mingguan dengan deadline diskusi dan tugas dibuat '
        'otomatis dari tanggal mulai.',
    'praktik': 'Mata kuliah praktik. Tidak ada jadwal sesi otomatis.',
    'berpraktik': 'Mata kuliah dengan komponen praktik. Tidak ada jadwal sesi '
        'otomatis.',
  };

  final _name = TextEditingController();
  final _code = TextEditingController();
  final _description = TextEditingController();
  String _type = 'tuton';
  DateTime _startDate = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _description.dispose();
    super.dispose();
  }

  String _dateLabel() {
    final localizations = MaterialLocalizations.of(context);
    return localizations.formatMediumDate(_startDate);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(_startDate.year - 1),
      lastDate: DateTime(_startDate.year + 5),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null && mounted) {
      setState(() => _startDate = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final code = _code.text.trim().toUpperCase();
    if (name.isEmpty) {
      setState(() => _error = 'Nama mata kuliah wajib diisi.');
      return;
    }
    if (name.length > 200) {
      setState(() => _error = 'Nama mata kuliah maksimal 200 karakter.');
      return;
    }
    if (code.isEmpty) {
      setState(() => _error = 'Kode mata kuliah wajib diisi.');
      return;
    }
    if (code.length > 50) {
      setState(() => _error = 'Kode mata kuliah maksimal 50 karakter.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final message = await ref.read(coursesControllerProvider.notifier).create(
          name: name,
          code: code,
          type: _type,
          description: _description.text,
          startDate: _type == 'tuton' ? _startDate : null,
        );

    if (!mounted) return;
    if (message != null) {
      setState(() {
        _saving = false;
        _error = message;
      });
      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tambah mata kuliah',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Daftarkan mata kuliah yang sedang kamu ikuti.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LabeledField(
                      label: 'Nama mata kuliah',
                      controller: _name,
                      hint: 'Contoh: Bahasa Indonesia',
                      enabled: !_saving,
                    ),
                    const SizedBox(height: 14),
                    LabeledField(
                      label: 'Kode mata kuliah',
                      controller: _code,
                      hint: 'Contoh: MKDU4110',
                      helperText: 'Kode unik untuk mata kuliah ini.',
                      enabled: !_saving,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Jenis mata kuliah',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 7),
                    DropdownButtonFormField<String>(
                      initialValue: _type,
                      decoration: const InputDecoration(
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      ),
                      items: [
                        for (final entry in _typeOptions.entries)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(
                              entry.value,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _type = value);
                              }
                            },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _typeHints[_type] ?? '',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.mutedLight,
                      ),
                    ),
                    if (_type == 'tuton') ...[
                      const SizedBox(height: 14),
                      _DateField(
                        label: 'Tanggal mulai sesi',
                        value: _dateLabel(),
                        icon: Icons.calendar_today_outlined,
                        helper: 'Jadwal sesi dan deadline dibuat dari tanggal '
                            'ini.',
                        onTap: _saving ? null : _pickDate,
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'Deskripsi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _description,
                      enabled: !_saving,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 2000,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(fontSize: 13.5, height: 1.6),
                      decoration: const InputDecoration(
                        hintText: 'Opsional. Ringkas isi mata kuliah...',
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      StatusCard(
                        variant: StatusCardVariant.error,
                        message: _error!,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan mata kuliah'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.helper,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? helper;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 7),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 47,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.lineDark),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(icon, size: 16, color: AppColors.mutedLight),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 6),
          Text(
            helper!,
            style: const TextStyle(fontSize: 11, color: AppColors.mutedLight),
          ),
        ],
      ],
    );
  }
}
