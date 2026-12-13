import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/status_card.dart';
import '../../application/agenda_controller.dart';
import '../../domain/agenda_event.dart';

Future<bool> showAgendaEditorSheet(
  BuildContext context, {
  required String monthKey,
  AgendaEvent? event,
  DateTime? initialDate,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => AgendaEditorSheet(
      monthKey: monthKey,
      event: event,
      initialDate: initialDate,
    ),
  );
  return saved ?? false;
}

class AgendaEditorSheet extends ConsumerStatefulWidget {
  const AgendaEditorSheet({
    super.key,
    required this.monthKey,
    this.event,
    this.initialDate,
  });

  final String monthKey;
  final AgendaEvent? event;
  final DateTime? initialDate;

  @override
  ConsumerState<AgendaEditorSheet> createState() => _AgendaEditorSheetState();
}

class _AgendaEditorSheetState extends ConsumerState<AgendaEditorSheet> {
  late final TextEditingController _title =
      TextEditingController(text: widget.event?.title ?? '');
  late final TextEditingController _notes =
      TextEditingController(text: widget.event?.notes ?? '');

  late DateTime _date;
  late TimeOfDay _time;
  late String _type;
  bool _saving = false;
  String? _error;

  static const _typeOptions = <String, String>{
    'study': 'Belajar',
    'deadline': 'Deadline',
    'personal': 'Agenda pribadi',
  };

  @override
  void initState() {
    super.initState();
    final start = widget.event?.startsAt ??
        widget.initialDate ??
        DateTime.now();
    _date = DateTime(start.year, start.month, start.day);
    _time = TimeOfDay(hour: start.hour, minute: start.minute);
    _type = _typeOptions.containsKey(widget.event?.type)
        ? widget.event!.type
        : 'personal';
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  String _dateLabel() {
    final localizations = MaterialLocalizations.of(context);
    return localizations.formatMediumDate(_date);
  }

  String _timeLabel() {
    final localizations = MaterialLocalizations.of(context);
    return localizations.formatTimeOfDay(_time, alwaysUse24HourFormat: true);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 5),
      lastDate: DateTime(_date.year + 5),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null && mounted) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _time = picked);
    }
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Judul agenda wajib diisi.');
      return;
    }

    final startsAt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );

    setState(() {
      _saving = true;
      _error = null;
    });

    final notifier = ref.read(agendaControllerProvider(widget.monthKey).notifier);
    final notes = _notes.text.trim();
    final event = widget.event;
    final message = event == null
        ? await notifier.create(
            title: title,
            type: _type,
            startsAt: startsAt,
            notes: notes.isEmpty ? null : notes,
          )
        : await notifier.update(
            event,
            title: title,
            type: _type,
            startsAt: startsAt,
            notes: notes.isEmpty ? null : notes,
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.event == null
                              ? 'Tambah agenda'
                              : 'Edit agenda',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.event == null
                              ? 'Rencanakan satu langkah ke depan.'
                              : 'Perbarui detail kegiatanmu.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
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
                      label: 'Nama agenda',
                      controller: _title,
                      hint: 'Contoh: Baca Modul 5',
                      enabled: !_saving,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _PickerButton(
                            label: 'Tanggal',
                            value: _dateLabel(),
                            icon: Icons.calendar_today_outlined,
                            onTap: _saving ? null : _pickDate,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: _PickerButton(
                            label: 'Waktu',
                            value: _timeLabel(),
                            icon: Icons.schedule_rounded,
                            onTap: _saving ? null : _pickTime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Jenis agenda',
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
                    const SizedBox(height: 14),
                    const Text(
                      'Catatan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _notes,
                      enabled: !_saving,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 10000,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(fontSize: 13.5, height: 1.6),
                      decoration: const InputDecoration(
                        hintText: 'Tambahkan detail...',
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
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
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
                        : Text(
                            widget.event == null
                                ? 'Simpan agenda'
                                : 'Simpan perubahan',
                          ),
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

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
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
      ],
    );
  }
}
