import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_snack.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_card.dart';
import '../application/agenda_controller.dart';
import '../domain/agenda_event.dart';
import 'widgets/agenda_editor_sheet.dart';

const _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const _weekdays = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key});

  @override
  ConsumerState<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncComposerTarget();
    });
  }

  String get _monthKey => agendaMonthKey(_visibleMonth);

  void _syncComposerTarget() {
    ref.read(agendaComposerTargetProvider.notifier).update(
          monthKey: _monthKey,
          date: _selectedDate,
        );
  }

  void _changeMonth(int offset) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + offset, 1);
    setState(() {
      _visibleMonth = next;
      _selectedDate = next;
    });
    _syncComposerTarget();
  }

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _visibleMonth = DateTime(now.year, now.month, 1);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
    _syncComposerTarget();
  }

  void _selectDay(DateTime day) {
    setState(() {
      _selectedDate = DateTime(day.year, day.month, day.day);
      if (day.month != _visibleMonth.month ||
          day.year != _visibleMonth.year) {
        _visibleMonth = DateTime(day.year, day.month, 1);
      }
    });
    _syncComposerTarget();
  }

  Future<void> _openEditor({AgendaEvent? event}) async {
    final saved = await showAgendaEditorSheet(
      context,
      monthKey: _monthKey,
      event: event,
      initialDate: _selectedDate,
    );
    if (saved && mounted) {
      showAppSnack(
        context,
        event == null ? 'Agenda berhasil disimpan' : 'Agenda berhasil diperbarui',
      );
    }
  }

  Future<void> _openDetail(AgendaEvent event) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AgendaDetailSheet(event: event),
    );
    if (!mounted) return;
    if (action == 'edit') {
      await _openEditor(event: event);
    } else if (action == 'delete') {
      await _deleteEvent(event);
    }
  }

  Future<void> _deleteEvent(AgendaEvent event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus agenda?'),
        content: Text('Agenda “${event.title}” akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Ya, hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final message =
        await ref.read(agendaControllerProvider(_monthKey).notifier).delete(
              event.id,
            );
    if (!mounted) return;
    if (message != null) {
      showAppSnack(context, message, isError: true);
    } else {
      showAppSnack(context, 'Agenda berhasil dihapus');
    }
  }

  bool _sameDay(DateTime? value, DateTime day) {
    if (value == null) return false;
    return value.year == day.year &&
        value.month == day.month &&
        value.day == day.day;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(agendaControllerProvider(_monthKey));
    final width = MediaQuery.sizeOf(context).width;
    final isPhone = width <= 700;
    final horizontal = width > 950 ? 36.0 : (isPhone ? 14.0 : 25.0);

    final dayEvents = state.events
        .where((event) => _sameDay(event.startsAt, _selectedDate))
        .toList()
      ..sort((a, b) {
        final left = a.startsAt;
        final right = b.startsAt;
        if (left == null && right == null) return 0;
        if (left == null) return 1;
        if (right == null) return -1;
        return left.compareTo(right);
      });

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        horizontal,
        isPhone ? 14 : 26,
        horizontal,
        48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AgendaHeading(onCreate: () => _openEditor()),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final calendar = _CalendarCard(
                    visibleMonth: _visibleMonth,
                    selectedDate: _selectedDate,
                    events: state.events,
                    onPrevious: () => _changeMonth(-1),
                    onNext: () => _changeMonth(1),
                    onToday: _goToToday,
                    onSelectDay: _selectDay,
                  );
                  final list = _AgendaDayList(
                    selectedDate: _selectedDate,
                    events: dayEvents,
                    status: state.status,
                    error: state.error,
                    hasMore: state.hasMore,
                    loadingMore: state.loadingMore,
                    onRetry: () =>
                        ref.read(agendaControllerProvider(_monthKey).notifier).retry(),
                    onLoadMore: () async {
                      final message = await ref
                          .read(agendaControllerProvider(_monthKey).notifier)
                          .loadMore();
                      if (message != null && context.mounted) {
                        showAppSnack(context, message, isError: true);
                      }
                    },
                    onOpen: _openDetail,
                    onCreate: () => _openEditor(),
                  );

                  if (!wide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        calendar,
                        const SizedBox(height: 16),
                        list,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: calendar),
                      const SizedBox(width: 20),
                      Expanded(flex: 6, child: list),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgendaHeading extends StatelessWidget {
  const _AgendaHeading({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width <= 700;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 560;
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RITME YANG KAMU ATUR',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: AppColors.blue,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Agenda.',
              style: TextStyle(
                fontSize: phone ? 24 : 29,
                height: 1.15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ruang sederhana untuk rencana dan tenggatmu.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        );

        final action = FilledButton.icon(
          onPressed: onCreate,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Tambah agenda'),
        );

        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              copy,
              const SizedBox(height: 14),
              action,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: copy),
            const SizedBox(width: 18),
            action,
          ],
        );
      },
    );
  }
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({
    required this.visibleMonth,
    required this.selectedDate,
    required this.events,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    required this.onSelectDay,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final List<AgendaEvent> events;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(visibleMonth.year, visibleMonth.month, 1);
    final leading = firstOfMonth.weekday % 7;
    final gridStart = firstOfMonth.subtract(Duration(days: leading));
    final days = List<DateTime>.generate(
      42,
      (index) => DateTime(
        gridStart.year,
        gridStart.month,
        gridStart.day + index,
      ),
    );

    final eventDays = <String>{
      for (final event in events)
        if (event.startsAt != null) _dayKey(event.startsAt!),
    };

    final today = DateTime.now();

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Bulan sebelumnya',
                onPressed: onPrevious,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                color: AppColors.text,
              ),
              Expanded(
                child: Text(
                  '${_monthNames[visibleMonth.month - 1]} ${visibleMonth.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Bulan berikutnya',
                onPressed: onNext,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                color: AppColors.text,
              ),
              const SizedBox(width: 2),
              TextButton(
                onPressed: onToday,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Hari ini'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final day in _weekdays)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.mutedLight,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          for (var row = 0; row < 6; row++)
            Row(
              children: [
                for (var column = 0; column < 7; column++)
                  Expanded(
                    child: _CalendarDay(
                      day: days[row * 7 + column],
                      inMonth: days[row * 7 + column].month ==
                          visibleMonth.month,
                      selected: _isSameDay(
                        days[row * 7 + column],
                        selectedDate,
                      ),
                      today: _isSameDay(days[row * 7 + column], today),
                      hasEvent: eventDays
                          .contains(_dayKey(days[row * 7 + column])),
                      onTap: () => onSelectDay(days[row * 7 + column]),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppColors.blue,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              const Text(
                'Agenda tersimpan',
                style: TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dayKey(DateTime date) =>
      '${date.year}-${date.month}-${date.day}';
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.day,
    required this.inMonth,
    required this.selected,
    required this.today,
    required this.hasEvent,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool selected;
  final bool today;
  final bool hasEvent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = selected
        ? Colors.white
        : (inMonth ? AppColors.ink : AppColors.mutedLight);

    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: selected ? AppColors.blue : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: !selected && today
                ? Border.all(color: AppColors.blue, width: 1.2)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      selected || today ? FontWeight.w800 : FontWeight.w500,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 2),
              if (hasEvent)
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.yellow : AppColors.blue,
                    shape: BoxShape.circle,
                  ),
                )
              else
                const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgendaDayList extends StatelessWidget {
  const _AgendaDayList({
    required this.selectedDate,
    required this.events,
    required this.status,
    required this.error,
    required this.hasMore,
    required this.loadingMore,
    required this.onRetry,
    required this.onLoadMore,
    required this.onOpen,
    required this.onCreate,
  });

  final DateTime selectedDate;
  final List<AgendaEvent> events;
  final AgendaStatus status;
  final String? error;
  final bool hasMore;
  final bool loadingMore;
  final VoidCallback onRetry;
  final Future<void> Function() onLoadMore;
  final ValueChanged<AgendaEvent> onOpen;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final weekday = _weekdays[selectedDate.weekday % 7];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weekday.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                      color: AppColors.blue,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${selectedDate.day} ${_monthNames[selectedDate.month - 1]}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.blueSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${events.length} agenda',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.blue,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (status == AgendaStatus.loading)
          const StatusCard(
            message: 'Memuat agenda...',
            showSpinner: true,
          )
        else if (status == AgendaStatus.error)
          StatusCard(
            variant: StatusCardVariant.error,
            message: error ?? 'Gagal memuat agenda.',
            actionLabel: 'Coba lagi',
            onAction: onRetry,
          )
        else if (events.isEmpty)
          EmptyState(
            icon: Icons.event_note_outlined,
            title: 'Belum ada agenda',
            message:
                'Belum ada kegiatan pada tanggal ini. Tambahkan agenda agar rencanamu tersimpan.',
            actionLabel: 'Tambahkan agenda',
            onAction: onCreate,
          )
        else ...[
          for (final event in events) ...[
            _AgendaEventCard(
              event: event,
              onTap: () => onOpen(event),
            ),
            const SizedBox(height: 11),
          ],
          if (hasMore)
            Center(
              child: OutlinedButton(
                onPressed: loadingMore ? null : onLoadMore,
                child: loadingMore
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Muat agenda lainnya'),
              ),
            ),
        ],
        if (status != AgendaStatus.loading) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onCreate,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.blue,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 38),
              ),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text(
                'Tambahkan agenda',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AgendaEventCard extends StatelessWidget {
  const _AgendaEventCard({required this.event, required this.onTap});

  final AgendaEvent event;
  final VoidCallback onTap;

  String _timeLabel(BuildContext context, DateTime? value) {
    if (value == null) return '--.--';
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(value),
      alwaysUse24HourFormat: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final start = event.startsAt;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 42,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _timeLabel(context, start),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ),
        ),
        Column(
          children: [
            const SizedBox(height: 17),
            Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: AppColors.blue,
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 1.5,
              height: 58,
              color: AppColors.line,
            ),
          ],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AppCard(
            onTap: onTap,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.typeLabel.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: AppColors.blue,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  event.title.isEmpty ? 'Agenda' : event.title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.notes.isEmpty
                      ? 'Ruang belajar pribadimu'
                      : event.notes,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.55,
                    color: AppColors.muted,
                  ),
                ),
                if (event.endsAt != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    'Sampai ${_timeLabel(context, event.endsAt)}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.mutedLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AgendaDetailSheet extends StatelessWidget {
  const _AgendaDetailSheet({required this.event});

  final AgendaEvent event;

  String _timeLabel(BuildContext context, DateTime? value) {
    if (value == null) return '--.--';
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(value),
      alwaysUse24HourFormat: true,
    );
  }

  String _dateLabel(BuildContext context, DateTime? value) {
    if (value == null) return 'Tanggal belum diatur';
    return MaterialLocalizations.of(context)
        .formatFullDate(value)
        .replaceFirst('pukul', '·');
  }

  @override
  Widget build(BuildContext context) {
    final start = event.startsAt;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.typeLabel.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.blue,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.of(context).pop(),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 20),
                color: AppColors.muted,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            event.title.isEmpty ? 'Agenda' : event.title,
            style: const TextStyle(
              fontSize: 19,
              height: 1.3,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            event.notes.isEmpty ? 'Tidak ada catatan untuk agenda ini.' : event.notes,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.7,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 16),
          _DetailRow(
            icon: Icons.calendar_today_outlined,
            label: _dateLabel(context, start),
          ),
          _DetailRow(
            icon: Icons.schedule_rounded,
            label: event.endsAt == null
                ? _timeLabel(context, start)
                : '${_timeLabel(context, start)} – ${_timeLabel(context, event.endsAt)}',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop('edit'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop('delete'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: Color(0xFFE9C4C4)),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Hapus'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.mutedLight),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
