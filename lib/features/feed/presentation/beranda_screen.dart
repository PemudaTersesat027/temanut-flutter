import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_snack.dart';
import '../../../core/widgets/status_card.dart';
import '../../auth/application/auth_controller.dart';
import '../application/feed_controller.dart';
import '../data/feed_repository.dart';
import 'widgets/comments_sheet.dart';
import 'widgets/composer_card.dart';
import 'widgets/feed_tabs.dart';
import 'widgets/left_rail.dart';
import 'widgets/post_card.dart';
import 'widgets/right_rail.dart';
import 'widgets/welcome_line.dart';

class BerandaScreen extends ConsumerWidget {
  const BerandaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `App.css` media queries measure the viewport, not the space left over
    // after the navigation rail, so branch on the viewport width too.
    final viewport = MediaQuery.sizeOf(context).width;
    final isPhone = viewport <= 700;
    final isSingleColumn = viewport <= 950;

    // Breakpoints and spacing mirror `.home-layout` in App.css.
    final horizontal = viewport > 950 ? 36.0 : (isPhone ? 14.0 : 25.0);
    final top = viewport > 950 ? 28.0 : (isPhone ? 14.0 : 24.0);
    final bottom = viewport > 950 ? 56.0 : (isPhone ? 38.0 : 45.0);
    final contentMaxWidth = isSingleColumn
        ? (isPhone ? 592.0 : 640.0)
        : (viewport > 1260 ? 1248.0 : 1030.0);

    const feedColumn = _FeedColumn();

    final Widget body;
    if (isSingleColumn) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          feedColumn,
          const SizedBox(height: 12),
          const RightRail(grid: true),
        ],
      );
    } else if (viewport > 1260) {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: 228, child: LeftRail()),
          const SizedBox(width: 24),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 610),
                child: feedColumn,
              ),
            ),
          ),
          const SizedBox(width: 24),
          const SizedBox(width: 270, child: RightRail()),
        ],
      );
    } else {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: 195, child: LeftRail()),
          const SizedBox(width: 20),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 610),
                child: feedColumn,
              ),
            ),
          ),
        ],
      );
    }

    return RefreshIndicator(
      color: AppColors.blue,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.read(feedControllerProvider.notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: contentMaxWidth),
            child: body,
          ),
        ),
      ),
    );
  }
}

class _FeedColumn extends ConsumerWidget {
  const _FeedColumn();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(feedControllerProvider);
    final user = ref.watch(authControllerProvider).user;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width <= 700;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WelcomeLine(
          name: user?.name ?? 'Pengguna',
          compact: compact,
        ),
        const SizedBox(height: 8),
        const ComposerCard(),
        const SizedBox(height: 6),
        FeedTabs(
          active: feed.filter,
          showOfficialNote: width >= 760,
          onSelected: (filter) {
            ref.read(feedControllerProvider.notifier).selectFilter(filter);
          },
        ),
        const SizedBox(height: 13),
        if (feed.status == FeedStatus.loading)
          const StatusCard(
            message: 'Memuat feed...',
            showSpinner: true,
          )
        else if (feed.status == FeedStatus.error)
          StatusCard(
            variant: StatusCardVariant.error,
            message: feed.error ?? 'Gagal memuat feed.',
            actionLabel: 'Coba lagi',
            onAction: () =>
                ref.read(feedControllerProvider.notifier).retry(),
          )
        else if (feed.posts.isEmpty)
          EmptyState(
            icon: Icons.forum_outlined,
            title: 'Belum ada postingan di sini',
            message: switch (feed.filter) {
              FeedFilter.following =>
                'Postingan dari akun yang kamu ikuti akan muncul di sini.',
              FeedFilter.groups =>
                'Postingan dari grup yang kamu ikuti akan muncul di sini.',
              _ => 'Jadilah yang pertama berbagi cerita dengan komunitas.',
            },
            actionLabel: 'Buat postingan',
            onAction: () => openFeedComposer(context, ref),
          )
        else
          for (final post in feed.posts) ...[
            PostCard(
              key: ValueKey('post-${post.id}'),
              post: post,
              onComment: () => showCommentsSheet(context, post),
            ),
            const SizedBox(height: 13),
          ],
        if (feed.status == FeedStatus.ready && feed.hasMore)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: OutlinedButton(
              onPressed: feed.loadingMore
                  ? null
                  : () => _loadMore(context, ref),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                backgroundColor: AppColors.surface,
              ),
              child: feed.loadingMore
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Muat postingan lainnya'),
            ),
          ),
      ],
    );
  }

  Future<void> _loadMore(BuildContext context, WidgetRef ref) async {
    final message =
        await ref.read(feedControllerProvider.notifier).loadMore();
    if (message != null && context.mounted) {
      showAppSnack(context, message, isError: true);
    }
  }
}
