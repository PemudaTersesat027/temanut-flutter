import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_snack.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_card.dart';
import '../application/learning_controller.dart';
import '../domain/course.dart';
import 'widgets/course_editor_sheet.dart';
import 'widgets/note_editor_sheet.dart';

class LearningScreen extends ConsumerWidget {
  const LearningScreen({super.key});

  Future<void> _addCourse(BuildContext context) async {
    final saved = await showCourseEditorSheet(context);
    if (saved && context.mounted) {
      showAppSnack(context, 'Mata kuliah berhasil ditambahkan');
    }
  }

  Future<void> _addNote(BuildContext context, WidgetRef ref) async {
    final saved = await showNoteEditorSheet(context, courseId: '');
    if (saved && context.mounted) {
      showAppSnack(context, 'Catatan berhasil disimpan');
    }
  }


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(coursesControllerProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isPhone = width <= 700;
    final horizontal = width > 950 ? 36.0 : (isPhone ? 14.0 : 25.0);

    return RefreshIndicator(
      color: AppColors.blue,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        await ref.read(coursesControllerProvider.notifier).refresh();
        await ref.read(notesControllerProvider('').notifier).refresh();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(horizontal, isPhone ? 14 : 26, horizontal, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LearningHeading(
                  onAddNote: () => _addNote(context, ref),
                ),
                const SizedBox(height: 18),
                _LearningHero(courseCount: courses.courses.length),
                const SizedBox(height: 22),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KELAS KAMU',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              color: AppColors.blue,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Mata kuliah yang diikuti',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          ref.read(coursesControllerProvider.notifier).refresh(),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Muat ulang'),
                    ),
                  ],
                ),
                if (!isPhone) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () => _addCourse(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.blue,
                        minimumSize: const Size(0, 42),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Tambah mata kuliah'),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (courses.status == LearningStatus.loading)
                  const StatusCard(
                    message: 'Memuat mata kuliah...',
                    showSpinner: true,
                  )
                else if (courses.status == LearningStatus.error)
                  StatusCard(
                    variant: StatusCardVariant.error,
                    message: courses.error ?? 'Gagal memuat mata kuliah.',
                    actionLabel: 'Coba lagi',
                    onAction: () =>
                        ref.read(coursesControllerProvider.notifier).retry(),
                  )
                else if (courses.courses.isEmpty)
                  const EmptyState(
                    icon: Icons.menu_book_outlined,
                    title: 'Belum ada mata kuliah',
                    message: 'Tambahkan mata kuliah yang kamu ikuti untuk '
                        'mencatat materi, tugas, dan catatan belajar di sini.',
                  )
                else ...[
                  _CourseGrid(courses: courses.courses),
                  if (courses.hasMore) ...[
                    const SizedBox(height: 14),
                    Center(
                      child: OutlinedButton(
                        onPressed: courses.loadingMore
                            ? null
                            : () async {
                                final message = await ref
                                    .read(coursesControllerProvider.notifier)
                                    .loadMore();
                                if (message != null && context.mounted) {
                                  showAppSnack(context, message, isError: true);
                                }
                              },
                        child: courses.loadingMore
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Muat mata kuliah lainnya'),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LearningHeading extends StatelessWidget {
  const _LearningHeading({required this.onAddNote});

  final VoidCallback onAddNote;

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width <= 700;

    return LayoutBuilder(
      builder: (context, constraints) {
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'LANGKAH KECIL SETIAP HARI',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: AppColors.blue,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ruang belajar.',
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
              'Atur fokusmu, tanpa terburu-buru.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: copy),
            const SizedBox(width: 18),
          ],
        );
      },
    );
  }
}

class _LearningHero extends StatelessWidget {
  const _LearningHero({required this.courseCount});

  final int courseCount;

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
        padding: EdgeInsets.all(compact ? 20 : 30),
        child: Stack(
          children: [
            Positioned(
              right: -36,
              top: -60,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 20,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 90,
              bottom: -70,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                    width: 16,
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RUANG BELAJAR PRIBADI',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.6,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  courseCount > 0
                      ? 'Lanjutkan langkah belajarmu.'
                      : 'Mulai bangun ruang belajarmu.',
                  style: TextStyle(
                    fontSize: compact ? 21 : 26,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Text(
                    courseCount > 0
                        ? 'Pilih mata kuliah untuk membuka materi, tugas, dan catatanmu.'
                        : 'Mata kuliah yang terdaftar di server akan tersusun rapi di sini, '
                            'lengkap dengan catatan pribadimu.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.65,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_stories_outlined,
                        size: 14,
                        color: AppColors.yellow,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '$courseCount mata kuliah terdaftar',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseGrid extends StatelessWidget {
  const _CourseGrid({required this.courses});

  final List<Course> courses;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 3
            : constraints.maxWidth >= 640
                ? 2
                : 1;
        const gap = 14.0;
        final cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final course in courses)
              SizedBox(
                width: cardWidth,
                child: _CourseCard(course: course),
              ),
          ],
        );
      },
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: course.id.isEmpty
          ? null
          : () => context.push('/belajar/${course.id}'),
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 20,
                  color: AppColors.blue,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  course.code.isEmpty ? 'MATA KULIAH' : course.code.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.mutedLight,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: AppColors.mutedLight,
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            course.name.isEmpty ? 'Mata kuliah' : course.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              height: 1.35,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: course.progressFraction,
              minHeight: 6,
              backgroundColor: AppColors.canvas,
              valueColor: const AlwaysStoppedAnimation(AppColors.blue),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Text(
                '${course.progressPercent}% selesai',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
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
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.mutedLight,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
