import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_snack.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_card.dart';
import '../application/learning_controller.dart';
import '../domain/course.dart';
import '../domain/study_note.dart';
import 'widgets/note_card.dart';
import 'widgets/note_editor_sheet.dart';

class CourseDetailScreen extends ConsumerStatefulWidget {
  const CourseDetailScreen({super.key, required this.courseId});

  final String courseId;

  @override
  ConsumerState<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends ConsumerState<CourseDetailScreen> {
  String _tab = 'Ringkasan';

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/belajar');
    }
  }

  Future<void> _addNote() async {
    final saved = await showNoteEditorSheet(
      context,
      courseId: widget.courseId,
    );
    if (saved && mounted) showAppSnack(context, 'Catatan berhasil disimpan');
  }

  Future<void> _editNote(StudyNote note) async {
    final saved = await showNoteEditorSheet(
      context,
      courseId: widget.courseId,
      note: note,
    );
    if (saved && mounted) {
      showAppSnack(context, 'Catatan berhasil diperbarui');
    }
  }

  Future<void> _deleteNote(StudyNote note) async {
    final confirmed = await confirmDeleteNote(context, note);
    if (!confirmed || !mounted) return;
    final message = await ref
        .read(notesControllerProvider(widget.courseId).notifier)
        .delete(note.id);
    if (!mounted) return;
    if (message != null) {
      showAppSnack(context, message, isError: true);
    } else {
      showAppSnack(context, 'Catatan berhasil dihapus');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = courseDetailControllerProvider(widget.courseId);
    final state = ref.watch(provider);
    final notes = ref.watch(notesControllerProvider(widget.courseId));
    final notifier = ref.read(provider.notifier);
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width > 950 ? 36.0 : (width <= 700 ? 14.0 : 25.0);

    return RefreshIndicator(
      color: AppColors.blue,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        await notifier.refresh();
        await ref
            .read(notesControllerProvider(widget.courseId).notifier)
            .refresh();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 46),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _back,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 34),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: const Text(
                      'Kembali ke mata kuliah',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (state.status == CourseDetailStatus.loading)
                  const StatusCard(
                    message: 'Memuat mata kuliah...',
                    showSpinner: true,
                  )
                else if (state.status == CourseDetailStatus.error)
                  StatusCard(
                    variant: StatusCardVariant.error,
                    message: state.error ?? 'Gagal memuat mata kuliah.',
                    actionLabel: 'Coba lagi',
                    onAction: notifier.retry,
                  )
                else if (state.course != null) ...[
                  _CourseHero(course: state.course!),
                  const SizedBox(height: 14),
                  _CourseTabs(
                    active: _tab,
                    onSelected: (value) => setState(() => _tab = value),
                  ),
                  const SizedBox(height: 14),
                  _buildTab(state, notes),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(CourseDetailState state, NotesState notes) {
    switch (_tab) {
      case 'Materi':
        if (state.materials.isEmpty) {
          return const EmptyState(
            icon: Icons.auto_stories_outlined,
            title: 'Materi belum tersedia',
            message: 'Belum ada materi yang dibagikan untuk mata kuliah ini.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final material in state.materials) ...[
              AppCard(
                padding: EdgeInsets.zero,
                child: Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 2,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    iconColor: AppColors.blue,
                    collapsedIconColor: AppColors.mutedLight,
                    title: Text(
                      material.title.isEmpty ? 'Materi' : material.title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          material.body.isEmpty
                              ? 'Materi ini belum memiliki isi.'
                              : material.body,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.7,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 11),
            ],
          ],
        );

      case 'Tugas':
        if (state.tasks.isEmpty) {
          return const EmptyState(
            icon: Icons.checklist_rtl_rounded,
            title: 'Belum ada tugas',
            message: 'Belum ada tugas untuk mata kuliah ini.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final task in state.tasks) ...[
              _TaskCard(task: task),
              const SizedBox(height: 11),
            ],
          ],
        );

      case 'Catatan':
        if (notes.status == NotesStatus.loading) {
          return const StatusCard(
            message: 'Memuat catatan...',
            showSpinner: true,
          );
        }
        if (notes.status == NotesStatus.error) {
          return StatusCard(
            variant: StatusCardVariant.error,
            message: notes.error ?? 'Gagal memuat catatan.',
            actionLabel: 'Coba lagi',
            onAction: () =>
                ref.read(notesControllerProvider(widget.courseId).notifier).retry(),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Catatan mata kuliah ini',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _addNote,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    textStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Tambah catatan'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (notes.notes.isEmpty)
              EmptyState(
                icon: Icons.sticky_note_2_outlined,
                title: 'Belum ada catatan',
                message:
                    'Buat catatan pertamamu untuk mata kuliah ini.',
                actionLabel: 'Buat catatan',
                onAction: _addNote,
              )
            else ...[
              for (final note in notes.notes) ...[
                NoteCard(
                  key: ValueKey('course-note-${note.id}'),
                  note: note,
                  onEdit: () => _editNote(note),
                  onDelete: () => _deleteNote(note),
                ),
                const SizedBox(height: 11),
              ],
              if (notes.hasMore)
                Center(
                  child: OutlinedButton(
                    onPressed: notes.loadingMore
                        ? null
                        : () async {
                            final message = await ref
                                .read(notesControllerProvider(widget.courseId).notifier)
                                .loadMore();
                            if (message != null && mounted) {
                              showAppSnack(context, message, isError: true);
                            }
                          },
                    child: notes.loadingMore
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Muat catatan lainnya'),
                  ),
                ),
            ],
          ],
        );

      default:
        return _CourseSummary(state: state);
    }
  }
}

class _CourseHero extends StatelessWidget {
  const _CourseHero({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 700;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.blue, AppColors.blueDeep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.all(Radius.circular(AppColors.radiusCard)),
        ),
        padding: EdgeInsets.all(compact ? 19 : 26),
        child: Stack(
          children: [
            Positioned(
              right: -40,
              top: -50,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 18,
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        size: 22,
                        color: AppColors.blueDeep,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        course.code.isEmpty
                            ? 'MATA KULIAH'
                            : course.code.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  course.name.isEmpty ? 'Mata kuliah' : course.name,
                  style: TextStyle(
                    fontSize: compact ? 20 : 24,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: course.progressFraction,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.yellow),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '${course.progressPercent}% selesai',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    const Spacer(),
                    if (course.nextItem.isNotEmpty)
                      Flexible(
                        child: Text(
                          'Berikutnya: ${course.nextItem}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseTabs extends StatelessWidget {
  const _CourseTabs({required this.active, required this.onSelected});

  static const _tabs = ['Ringkasan', 'Materi', 'Tugas', 'Catatan'];

  final String active;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        children: [
          for (final tab in _tabs)
            Expanded(
              child: InkWell(
                onTap: () => onSelected(tab),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                        active == tab ? AppColors.blueSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tab,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight:
                          active == tab ? FontWeight.w700 : FontWeight.w500,
                      color: active == tab ? AppColors.blue : AppColors.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CourseSummary extends StatelessWidget {
  const _CourseSummary({required this.state});

  final CourseDetailState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PROGRES MATA KULIAH',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.3,
                  color: AppColors.blue,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${state.course?.progressPercent ?? 0}%',
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Text(
                      'selesai',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              if ((state.course?.nextItem ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.flag_outlined,
                      size: 15,
                      color: AppColors.mutedLight,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Langkah berikutnya: ${state.course!.nextItem}',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.55,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (state.modules.isEmpty)
          const EmptyState(
            icon: Icons.view_module_outlined,
            title: 'Belum ada modul',
            message: 'Modul mata kuliah akan muncul di sini.',
          )
        else
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Modul',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                for (final module in state.modules)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.blueSoft,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            '${module.position}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.blue,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            module.title,
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.5,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        const StatusCard(
          icon: Icons.timer_outlined,
          message:
              'Timer sesi belajar dan riwayat belajar belum tersedia di server. '
              'Catat progresmu lewat catatan dan materi yang tersedia.',
        ),
      ],
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task});

  final CourseTask task;

  @override
  Widget build(BuildContext context) {
    final due = Formatters.timestamp(task.dueAt);
    final parsed = DateTime.tryParse(task.dueAt)?.toLocal();
    final overdue =
        parsed != null && parsed.isBefore(DateTime.now());

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.chipYellow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.assignment_outlined,
              size: 18,
              color: Color(0xFF826500),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title.isEmpty ? 'Tugas' : task.title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    task.description,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: AppColors.text,
                    ),
                  ),
                ],
                if (due.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 13,
                        color:
                            overdue ? AppColors.danger : AppColors.mutedLight,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Tenggat $due',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color:
                              overdue ? AppColors.danger : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
