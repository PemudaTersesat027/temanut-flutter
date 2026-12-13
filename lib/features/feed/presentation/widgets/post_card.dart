import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_snack.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/application/auth_controller.dart';
import '../../application/feed_controller.dart';
import '../../domain/post.dart';
import 'post_composer_sheet.dart';

class PostCard extends ConsumerWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.onComment,
    this.onDeleted,
    this.onUpdated,
  });

  final Post post;
  final VoidCallback onComment;

  /// When provided (for example on a group page) the caller removes the post
  /// from its own list. Otherwise the shared feed list is updated.
  final void Function(String postId)? onDeleted;

  /// Called when the post is edited or its poll changes.
  final void Function(Post post)? onUpdated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(feedControllerProvider);
    final token = ref.watch(sessionStorageProvider).token;
    final currentUser = ref.watch(authControllerProvider).user;
    final liked = feed.isLiked(post);
    final saved = feed.isSaved(post);
    final counts = feed.countsFor(post);
    final canManage = currentUser != null &&
        post.author.id.isNotEmpty &&
        currentUser.id == post.author.id;

    final decorated = feed.posts.where((item) => item.id == post.id);
    final current = decorated.isEmpty ? post : decorated.first;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final contentIndent = compact ? 0.0 : 50.0;

        return AppCard(
          padding: EdgeInsets.fromLTRB(
            compact ? 12 : 16,
            compact ? 13 : 16,
            compact ? 12 : 16,
            4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PostHead(
                post: current,
                compact: compact,
                saved: saved,
                canManage: canManage,
                onSave: () => _toggleSave(context, ref),
                onEdit: () => _edit(context, ref),
                onDelete: () => _delete(context, ref),
              ),
              if (current.title.isNotEmpty || current.body.isNotEmpty) ...[
                const SizedBox(height: 11),
                Padding(
                  padding: EdgeInsets.only(left: contentIndent),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (current.title.isNotEmpty) ...[
                        Text(
                          current.title,
                          style: TextStyle(
                            fontSize: compact ? 14 : 15.5,
                            height: 1.4,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        if (current.body.isNotEmpty) const SizedBox(height: 6),
                      ],
                      if (current.body.isNotEmpty)
                        Text(
                          current.body,
                          style: TextStyle(
                            fontSize: compact ? 13 : 14,
                            height: compact ? 1.65 : 1.74,
                            color: const Color(0xFF51576B),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (current.imageAttachments.isNotEmpty) ...[
                const SizedBox(height: 11),
                Padding(
                  padding: EdgeInsets.only(left: contentIndent),
                  child: _PostImages(
                    attachments: current.imageAttachments,
                    token: token,
                  ),
                ),
              ],
              if (current.poll != null) ...[
                const SizedBox(height: 11),
                Padding(
                  padding: EdgeInsets.only(left: contentIndent),
                  child: _PollBlock(
                    poll: current.poll!,
                    onVote: (option) => _vote(context, ref, option),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Padding(
                padding: EdgeInsets.only(left: contentIndent),
                child: _PostStats(
                  likes: counts.likes,
                  comments: counts.comments,
                  shares: counts.shares,
                  onComment: onComment,
                ),
              ),
              _PostActions(
                liked: liked,
                saved: saved,
                compact: compact,
                onLike: () => _toggleLike(context, ref),
                onComment: onComment,
                onShare: () => _share(context, ref),
                onSave: () => _toggleSave(context, ref),
              ),
            ],
          ),
        );
      },
    );
  }

  void _applyUpdated(WidgetRef ref, Post updated) {
    if (onUpdated != null) {
      onUpdated!(updated);
    } else {
      ref.read(feedControllerProvider.notifier).replacePost(updated);
    }
  }

  Future<void> _vote(
    BuildContext context,
    WidgetRef ref,
    PollOption option,
  ) async {
    if (option.id.isEmpty) return;
    try {
      final poll = await ref.read(feedRepositoryProvider).votePoll(
            postId: post.id,
            optionId: option.id,
          );
      _applyUpdated(ref, post.withPoll(poll));
    } on ApiException catch (error) {
      if (context.mounted) showAppSnack(context, error.message, isError: true);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(context, 'Gagal mengirim suara.', isError: true);
      }
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final updated = await showPostEditSheet(context, post);
    if (updated == null || !context.mounted) return;
    _applyUpdated(ref, updated);
    showAppSnack(context, 'Postingan diperbarui');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.line),
        ),
        title: const Text(
          'Hapus postingan?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: const Text(
          'Postingan ini akan dihapus permanen dari komunitas.',
          style: TextStyle(fontSize: 13, height: 1.6, color: AppColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(feedRepositoryProvider).deletePost(post.id);
      if (onDeleted != null) {
        onDeleted!(post.id);
      } else {
        ref.read(feedControllerProvider.notifier).removePost(post.id);
      }
      if (context.mounted) showAppSnack(context, 'Postingan dihapus');
    } on ApiException catch (error) {
      if (context.mounted) showAppSnack(context, error.message, isError: true);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(context, 'Gagal menghapus postingan.', isError: true);
      }
    }
  }

  Future<void> _toggleLike(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(feedControllerProvider.notifier).toggleLike(post);
    } on ApiException catch (error) {
      if (context.mounted) showAppSnack(context, error.message, isError: true);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(context, 'Gagal memperbarui suka.', isError: true);
      }
    }
  }

  Future<void> _toggleSave(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(feedControllerProvider.notifier).toggleSave(post);
    } on ApiException catch (error) {
      if (context.mounted) showAppSnack(context, error.message, isError: true);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(context, 'Gagal menyimpan postingan.', isError: true);
      }
    }
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    try {
      final url = await ref.read(feedControllerProvider.notifier).share(post);
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) {
        showAppSnack(context, 'Tautan postingan disalin');
      }
    } catch (error) {
      if (!context.mounted) return;
      final message = error is ApiException
          ? error.message
          : 'Gagal menyalin tautan postingan.';
      showAppSnack(context, message, isError: true);
    }
  }
}

class _PostHead extends ConsumerWidget {
  const _PostHead({
    required this.post,
    required this.compact,
    required this.saved,
    required this.canManage,
    required this.onSave,
    required this.onEdit,
    required this.onDelete,
  });

  final Post post;
  final bool compact;
  final bool saved;
  final bool canManage;
  final VoidCallback onSave;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final author = post.author;
    final name = author.name.trim().isNotEmpty ? author.name : 'Pengguna';
    final handle = author.username;
    final program = author.program;
    final category = post.categoryLabel;
    final accountLabel = author.accountTypeLabel;
    final hasProfile = handle.isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: hasProfile
              ? () => context.push(
                    '/profil/${author.handleWithoutAt}',
                  )
              : null,
          child: UserAvatar(
            imageUrl: author.avatarUrl,
            name: name,
            size: compact ? 38 : 40,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 12.5 : 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 3),
              Text.rich(
                TextSpan(
                  children: [
                    if (handle.isNotEmpty) TextSpan(text: handle),
                    if (handle.isNotEmpty && program.isNotEmpty)
                      const TextSpan(text: '  ·  '),
                    if (program.isNotEmpty) TextSpan(text: program),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 9.5 : 11,
                  color: const Color(0xFF858A9A),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      post.timestampLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 9 : 10,
                        color: const Color(0xFF9A9EAC),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(
                    post.visibility == 'public' || post.visibility.isEmpty
                        ? Icons.public_rounded
                        : Icons.group_outlined,
                    size: 11,
                    color: const Color(0xFF9A9EAC),
                  ),
                  if (accountLabel.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: _AccountTypeLabel(
                        label: accountLabel,
                        type: author.accountType,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (category.isNotEmpty) ...[
          const SizedBox(width: 8),
          _CategoryChip(label: category, code: post.categoryCode),
        ],
        PopupMenuButton<String>(
          tooltip: 'Opsi postingan',
          padding: EdgeInsets.zero,
          icon: Icon(
            Icons.more_horiz_rounded,
            size: 20,
            color: AppColors.mutedLight,
          ),
          onSelected: (value) {
            switch (value) {
              case 'save':
                onSave();
              case 'edit':
                onEdit();
              case 'delete':
                onDelete();
              case 'report':
                showAppSnack(context, 'Terima kasih atas masukannya');
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'save',
              child: Row(
                children: [
                  Icon(
                    saved
                        ? Icons.bookmark_remove_outlined
                        : Icons.bookmark_border_rounded,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    saved ? 'Hapus dari tersimpan' : 'Simpan postingan',
                  ),
                ],
              ),
            ),
            if (canManage)
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Edit postingan'),
                  ],
                ),
              ),
            if (canManage)
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.danger,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Hapus postingan',
                      style: TextStyle(color: AppColors.danger),
                    ),
                  ],
                ),
              ),
            const PopupMenuItem(
              value: 'report',
              child: Row(
                children: [
                  Icon(Icons.flag_outlined, size: 18),
                  SizedBox(width: 10),
                  Text('Laporkan postingan'),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AccountTypeLabel extends StatelessWidget {
  const _AccountTypeLabel({required this.label, required this.type});

  final String label;
  final String type;

  @override
  Widget build(BuildContext context) {
    final isDeveloper = type == 'developer';
    final background =
        isDeveloper ? const Color(0xFFEAF0FF) : const Color(0xFFFFF5D4);
    final foreground =
        isDeveloper ? const Color(0xFF263C9C) : const Color(0xFF826500);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.code});

  final String label;
  final String code;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (code) {
      'question' => (const Color(0xFFEDF0FF), AppColors.blue),
      'achievement' => (const Color(0xFFFFF6D9), const Color(0xFF92700A)),
      'resource' || 'material' => (
          const Color(0xFFEFF7F1),
          const Color(0xFF41805A),
        ),
      'poll' => (const Color(0xFFFFF1E8), const Color(0xFFA5623E)),
      _ => (const Color(0xFFF4F5F8), const Color(0xFF777C8E)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

class _PostImages extends StatelessWidget {
  const _PostImages({required this.attachments, required this.token});

  final List<PostAttachment> attachments;
  final String? token;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();

    if (attachments.length == 1) {
      return _AttachmentImage(attachment: attachments.first, token: token);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = 6.0;
        final width = (constraints.maxWidth - spacing) / 2;
        final visible = attachments.take(4).toList();

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final attachment in visible)
              SizedBox(
                width: width,
                height: width * 0.72,
                child: _AttachmentImage(
                  attachment: attachment,
                  token: token,
                  height: width * 0.72,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AttachmentImage extends StatelessWidget {
  const _AttachmentImage({
    required this.attachment,
    required this.token,
    this.height = 250,
  });

  final PostAttachment attachment;
  final String? token;
  final double height;

  @override
  Widget build(BuildContext context) {
    final url = _resolveUrl(attachment);
    final placeholder = Container(
      height: height,
      color: const Color(0xFFF0F1F5),
      alignment: Alignment.center,
      child: const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
    final fallback = Container(
      height: height,
      color: const Color(0xFFF0F1F5),
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.image_not_supported_outlined,
            size: 22,
            color: AppColors.mutedLight,
          ),
          SizedBox(height: 6),
          Text(
            'Gagal memuat gambar',
            style: TextStyle(fontSize: 10, color: AppColors.mutedLight),
          ),
        ],
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: url.isEmpty
          ? fallback
          : CachedNetworkImage(
              imageUrl: url,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              fadeInDuration: const Duration(milliseconds: 180),
              httpHeaders: {
                if (token != null && token!.isNotEmpty)
                  'Authorization': 'Bearer $token',
              },
              placeholder: (_, _) => placeholder,
              errorWidget: (_, _, _) => fallback,
            ),
    );
  }

  String _resolveUrl(PostAttachment attachment) {
    final raw = attachment.thumbnailUrl.isNotEmpty
        ? attachment.thumbnailUrl
        : attachment.url;
    final base = AppConfig.resolvedApiBaseUrl;

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    if (raw.startsWith('/')) return '$base$raw';
    if (attachment.id.isNotEmpty) {
      return '$base/api/v1/uploads/${attachment.id}/file';
    }
    return '';
  }
}

class _PollBlock extends StatelessWidget {
  const _PollBlock({required this.poll, required this.onVote});

  final PostPoll poll;
  final ValueChanged<PollOption> onVote;

  @override
  Widget build(BuildContext context) {
    final total = poll.totalVotes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (poll.question.isNotEmpty) ...[
          Text(
            poll.question,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
        ],
        for (final option in poll.options) ...[
          _PollOptionRow(
            option: option,
            total: total,
            selected: option.id == poll.viewerVoteId,
            onTap: () => onVote(option),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          '$total suara · Pilih satu jawaban',
          style: const TextStyle(fontSize: 9.5, color: AppColors.mutedLight),
        ),
      ],
    );
  }
}

class _PollOptionRow extends StatelessWidget {
  const _PollOptionRow({
    required this.option,
    required this.total,
    required this.selected,
    required this.onTap,
  });

  final PollOption option;
  final int total;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = total <= 0 ? 0.0 : option.votesCount / total;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.blue : AppColors.line,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: ratio.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9EDFF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    option.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                      color: AppColors.text,
                    ),
                  ),
                ),
                Text(
                  '${option.votesCount}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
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

class _PostStats extends StatelessWidget {
  const _PostStats({
    required this.likes,
    required this.comments,
    required this.shares,
    required this.onComment,
  });

  final int likes;
  final int comments;
  final int shares;
  final VoidCallback onComment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F4))),
      ),
      child: Row(
        children: [
          Text(
            '${Formatters.compactNumber(likes)} suka',
            style: const TextStyle(fontSize: 10, color: Color(0xFF8E93A1)),
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: onComment,
            child: Text(
              '${Formatters.compactNumber(comments)} komentar',
              style: const TextStyle(fontSize: 10, color: Color(0xFF8E93A1)),
            ),
          ),
          const Spacer(),
          Text(
            '${Formatters.compactNumber(shares)} dibagikan',
            style: const TextStyle(fontSize: 10, color: Color(0xFF8E93A1)),
          ),
        ],
      ),
    );
  }
}

class _PostActions extends StatelessWidget {
  const _PostActions({
    required this.liked,
    required this.saved,
    required this.compact,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onSave,
  });

  final bool liked;
  final bool saved;
  final bool compact;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final fontSize = compact ? 10.5 : 12.0;

    return Padding(
      padding: EdgeInsets.only(left: compact ? 0 : 44),
      child: Row(
        children: [
          _PostAction(
            icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            label: 'Suka',
            color: liked ? const Color(0xFFBF4A5F) : const Color(0xFF7F8494),
            fontSize: fontSize,
            onTap: onLike,
          ),
          _PostAction(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Komentar',
            fontSize: fontSize,
            onTap: onComment,
          ),
          _PostAction(
            icon: Icons.share_outlined,
            label: 'Bagikan',
            fontSize: fontSize,
            onTap: onShare,
          ),
          _PostAction(
            icon: saved
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            label: '',
            color: saved ? AppColors.blue : const Color(0xFF7F8494),
            fontSize: fontSize,
            flex: 0,
            width: 38,
            onTap: onSave,
            semanticsLabel:
                saved ? 'Hapus simpanan' : 'Simpan postingan',
          ),
        ],
      ),
    );
  }
}

class _PostAction extends StatelessWidget {
  const _PostAction({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.fontSize,
    this.color,
    this.flex = 1,
    this.width,
    this.semanticsLabel,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double fontSize;
  final Color? color;
  final int flex;
  final double? width;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? const Color(0xFF7F8494);

    Widget button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: SizedBox(
        height: 40,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: compactIcon, color: resolvedColor),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: resolvedColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (semanticsLabel != null) {
      button = Semantics(
        label: semanticsLabel,
        button: true,
        child: button,
      );
    }

    if (width != null) {
      return SizedBox(width: width, child: button);
    }

    return Expanded(flex: flex, child: button);
  }

  double get compactIcon => fontSize >= 12 ? 17 : 16;
}
