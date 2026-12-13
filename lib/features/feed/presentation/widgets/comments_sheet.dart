import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_snack.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/application/auth_controller.dart';
import '../../application/comments_controller.dart';
import '../../domain/comment.dart';
import '../../domain/post.dart';

Future<void> showCommentsSheet(BuildContext context, Post post) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    barrierColor: const Color(0x66000000),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => CommentsSheet(post: post),
  );
}

class CommentsSheet extends ConsumerStatefulWidget {
  const CommentsSheet({super.key, required this.post});

  final Post post;

  @override
  ConsumerState<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<CommentsSheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final message = await ref
        .read(commentsControllerProvider(widget.post.id).notifier)
        .send(text);

    if (!mounted) return;

    if (message != null) {
      showAppSnack(context, message, isError: true);
      return;
    }

    _controller.clear();
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(commentsControllerProvider(widget.post.id));
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height * 0.82;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Komentar',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.post.title.isNotEmpty
                              ? widget.post.title
                              : 'Percakapan komunitas',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.mutedLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _CommentsBody(
                post: widget.post,
                state: state,
                onRetry: () =>
                    ref.read(commentsControllerProvider(widget.post.id).notifier).retry(),
              ),
            ),
            _CommentForm(
              controller: _controller,
              focusNode: _focusNode,
              sending: state.sending,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentsBody extends ConsumerWidget {
  const _CommentsBody({
    required this.post,
    required this.state,
    required this.onRetry,
  });

  final Post post;
  final CommentsState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.status == CommentsStatus.loading) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.2),
        ),
      );
    }

    if (state.status == CommentsStatus.error) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: StatusCard(
          message: state.error ?? 'Gagal memuat komentar.',
          variant: StatusCardVariant.error,
          actionLabel: 'Coba lagi',
          onAction: onRetry,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      children: [
        _PostCaption(post: post),
        for (final comment in state.comments) _CommentRow(comment: comment),
        if (state.comments.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 22),
            child: Column(
              children: [
                Icon(
                  Icons.forum_outlined,
                  size: 26,
                  color: AppColors.mutedLight,
                ),
                SizedBox(height: 8),
                Text(
                  'Belum ada komentar. Mulai percakapan!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        if (state.hasMore)
          TextButton(
            onPressed: state.loadingMore
                ? null
                : () async {
                    final message = await ref
                        .read(commentsControllerProvider(post.id).notifier)
                        .loadMore();
                    if (message != null && context.mounted) {
                      showAppSnack(context, message, isError: true);
                    }
                  },
            child: Text(
              state.loadingMore
                  ? 'Memuat komentar...'
                  : 'Muat komentar lainnya',
            ),
          ),
      ],
    );
  }
}

class _PostCaption extends StatelessWidget {
  const _PostCaption({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final author = post.author;
    final name = author.name.trim().isNotEmpty ? author.name : 'Pengguna';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F4))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(imageUrl: author.avatarUrl, name: name, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      post.timestampLabel,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AppColors.mutedLight,
                      ),
                    ),
                  ],
                ),
                if (post.body.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    post.body,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.6,
                      color: Color(0xFF5A6072),
                    ),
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

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment});

  final PostComment comment;

  @override
  Widget build(BuildContext context) {
    final name = comment.name.trim().isEmpty ? 'Pengguna' : comment.name;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F4))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(imageUrl: comment.avatarUrl, name: name, size: 34),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (comment.label.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.blueSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          comment.label,
                          style: const TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            color: AppColors.blue,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 7),
                    Text(
                      comment.timestampLabel,
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.mutedLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comment.text,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: Color(0xFF5A6072),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _CommentControl(
                      icon: Icons.favorite_border_rounded,
                      label: 'Suka',
                      onTap: () => showComingSoon(context, 'Suka komentar'),
                    ),
                    const SizedBox(width: 14),
                    _CommentControl(
                      icon: Icons.reply_rounded,
                      label: 'Balas',
                      onTap: () => showComingSoon(context, 'Balas komentar'),
                    ),
                    const Spacer(),
                    if (comment.likes > 0)
                      Text(
                        Formatters.compactNumber(comment.likes),
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.mutedLight,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentControl extends StatelessWidget {
  const _CommentControl({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        child: Row(
          children: [
            Icon(icon, size: 13, color: const Color(0xFF8C91A0)),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                color: Color(0xFF8C91A0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentForm extends ConsumerWidget {
  const _CommentForm({
    required this.controller,
    required this.focusNode,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.name.trim().isNotEmpty == true ? user!.name : 'Pengguna';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            UserAvatar(imageUrl: user?.avatarUrl, name: name, size: 32),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: const TextStyle(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: 'Tulis komentar...',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 11,
                  ),
                  fillColor: const Color(0xFFF9F9FB),
                  hintStyle: const TextStyle(
                    fontSize: 12,
                    color: AppColors.mutedLight,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(color: AppColors.blue),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 36,
              height: 36,
              child: FilledButton(
                onPressed: sending ? null : onSend,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(36, 36),
                  shape: const CircleBorder(),
                ),
                child: sending
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 17),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
