import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_snack.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_card.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../feed/domain/group_member.dart';
import '../../feed/domain/group_summary.dart';
import '../../feed/presentation/widgets/comments_sheet.dart';
import '../../feed/presentation/widgets/post_card.dart';
import '../../feed/presentation/widgets/post_composer_sheet.dart';
import '../application/groups_controller.dart';

class GroupDetailScreen extends ConsumerStatefulWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen> {
  String _tab = 'Postingan';
  bool _joining = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/groups');
    }
  }

  Future<void> _toggleMembership(GroupSummary group) async {
    if (_joining) return;
    setState(() => _joining = true);
    try {
      await ref
          .read(groupDetailControllerProvider(widget.groupId).notifier)
          .toggleMembership();
      if (mounted) {
        showAppSnack(
          context,
          group.isMember ? 'Kamu keluar dari grup' : 'Berhasil bergabung dengan grup',
        );
      }
    } on ApiException catch (error) {
      if (mounted) showAppSnack(context, error.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Gagal memperbarui keanggotaan grup.',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  Future<void> _compose(GroupSummary group) async {
    final created = await showPostComposer(
      context,
      groupId: group.id,
      groupName: group.name,
    );
    if (created == null || !mounted) return;
    ref
        .read(groupDetailControllerProvider(widget.groupId).notifier)
        .addPost(created);
    showAppSnack(context, 'Postingan dibagikan ke grup');
  }

  Future<void> _share(GroupSummary group) async {
    await Clipboard.setData(
      ClipboardData(text: 'https://temanut.app/groups/${group.id}'),
    );
    if (mounted) showAppSnack(context, 'Tautan grup disalin');
  }

  @override
  Widget build(BuildContext context) {
    final provider = groupDetailControllerProvider(widget.groupId);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final viewport = MediaQuery.sizeOf(context).width;
    final horizontal = viewport > 950 ? 36.0 : (viewport <= 700 ? 14.0 : 25.0);

    return RefreshIndicator(
      color: AppColors.blue,
      backgroundColor: AppColors.surface,
      onRefresh: notifier.refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 44),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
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
                      'Kembali ke grup',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (state.status == GroupDetailStatus.loading)
                  const StatusCard(
                    message: 'Memuat grup...',
                    showSpinner: true,
                  )
                else if (state.status == GroupDetailStatus.error)
                  StatusCard(
                    variant: StatusCardVariant.error,
                    message: state.error ?? 'Gagal memuat grup.',
                    actionLabel: 'Coba lagi',
                    onAction: notifier.retry,
                  )
                else if (state.group != null) ...[
                  _GroupHero(
                    group: state.group!,
                    busy: _joining,
                    onJoin: () => _toggleMembership(state.group!),
                    onShare: () => _share(state.group!),
                  ),
                  const SizedBox(height: 14),
                  _GroupTabs(
                    active: _tab,
                    onSelected: (value) => setState(() => _tab = value),
                  ),
                  const SizedBox(height: 14),
                  _buildBody(state, notifier),
                  if (state.error != null) ...[
                    const SizedBox(height: 12),
                    StatusCard(
                      variant: StatusCardVariant.error,
                      message: state.error!,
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

  Widget _buildBody(GroupDetailState state, GroupDetailController notifier) {
    final group = state.group!;

    switch (_tab) {
      case 'Diskusi':
        return const EmptyState(
          icon: Icons.forum_outlined,
          title: 'Diskusi grup belum tersedia',
          message: 'Server belum menyediakan daftar diskusi per grup. '
              'Gunakan tab Postingan untuk berbagi bersama anggota.',
        );

      case 'Anggota':
        if (state.members.isEmpty) {
          return const EmptyState(
            icon: Icons.people_outline_rounded,
            title: 'Belum ada anggota',
            message: 'Anggota yang bergabung akan muncul di sini.',
          );
        }
        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final member in state.members)
                _MemberRow(member: member),
            ],
          ),
        );

      case 'Tentang':
        return _GroupAbout(group: group);

      default:
        if (!state.isMember) {
          return EmptyState(
            icon: Icons.lock_outline_rounded,
            title: 'Bergabung untuk ikut berbagi',
            message: 'Jadi anggota grup untuk melihat dan membuat postingan.',
            actionLabel: 'Bergabung dengan grup',
            onAction: () => _toggleMembership(group),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ComposeMini(
              group: group,
              onTap: () => _compose(group),
            ),
            const SizedBox(height: 14),
            if (state.posts.isEmpty)
              const EmptyState(
                icon: Icons.article_outlined,
                title: 'Belum ada postingan',
                message: 'Jadilah yang pertama berbagi di grup ini.',
              )
            else
              for (final post in state.posts) ...[
                PostCard(
                  key: ValueKey('group-post-${post.id}'),
                  post: post,
                  onComment: () => showCommentsSheet(context, post),
                  onDeleted: notifier.removePost,
                  onUpdated: notifier.replacePost,
                ),
                const SizedBox(height: 13),
              ],
            if (state.hasMore)
              Center(
                child: OutlinedButton(
                  onPressed: state.loadingMore
                      ? null
                      : () async {
                          final message = await notifier.loadMorePosts();
                          if (message != null && mounted) {
                            showAppSnack(context, message, isError: true);
                          }
                        },
                  child: state.loadingMore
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
  }
}

class _GroupHero extends StatelessWidget {
  const _GroupHero({
    required this.group,
    required this.busy,
    required this.onJoin,
    required this.onShare,
  });

  final GroupSummary group;
  final bool busy;
  final VoidCallback onJoin;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final isPrivate = group.privacy.toLowerCase() == 'private' ||
        group.privacy.toLowerCase() == 'privat';
    final compact = MediaQuery.sizeOf(context).width <= 700;

    return AppCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.blue, AppColors.blueDeep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: EdgeInsets.all(compact ? 18 : 24),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -40,
              child: Container(
                width: 170,
                height: 170,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Text(
                        group.initial,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppColors.blueDeep,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${group.categoryLabel} · ${isPrivate ? 'Privat' : 'Publik'}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            group.name,
                            style: TextStyle(
                              fontSize: compact ? 20 : 24,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (group.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    group.description,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.65,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 15,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${group.membersLabel} anggota',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                    if (group.role.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          group.role,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (group.isMember)
                      OutlinedButton.icon(
                        onPressed: busy ? null : onJoin,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('Keluar dari grup'),
                      )
                    else
                      FilledButton(
                        onPressed: busy ? null : onJoin,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          backgroundColor: AppColors.yellow,
                          foregroundColor: AppColors.blueDeep,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: busy
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.blueDeep,
                                ),
                              )
                            : const Text('Bergabung'),
                      ),
                    OutlinedButton.icon(
                      onPressed: onShare,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.32),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      icon: const Icon(Icons.share_outlined, size: 15),
                      label: const Text('Bagikan'),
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

class _GroupTabs extends StatelessWidget {
  const _GroupTabs({required this.active, required this.onSelected});

  static const _tabs = ['Postingan', 'Diskusi', 'Anggota', 'Tentang'];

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

class _ComposeMini extends StatelessWidget {
  const _ComposeMini({required this.group, required this.onTap});

  final GroupSummary group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          const Icon(
            Icons.edit_note_rounded,
            size: 22,
            color: AppColors.blue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 38,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  color: AppColors.searchFill,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.line),
                ),
                child: const Text(
                  'Bagikan sesuatu di grup...',
                  style: TextStyle(fontSize: 12, color: AppColors.mutedLight),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Tambah foto',
            onPressed: onTap,
            icon: const Icon(Icons.image_outlined, size: 20),
            color: AppColors.muted,
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});

  final GroupMember member;

  @override
  Widget build(BuildContext context) {
    final user = member.user;
    final name = user.name.trim().isNotEmpty ? user.name : 'Pengguna';
    final admin = member.role == 'owner' ||
        member.role == 'admin' ||
        member.role == 'Admin';
    final subtitle =
        user.program.isNotEmpty ? user.program : 'Mahasiswa TemanUT';

    return InkWell(
      onTap: user.handleWithoutAt.isEmpty
          ? null
          : () => context.push('/profil/${user.handleWithoutAt}'),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
        child: Row(
          children: [
            UserAvatar(imageUrl: user.avatarUrl, name: name, size: 38),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (member.role.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: admin ? AppColors.chipYellow : AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  member.role,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: admin ? const Color(0xFF826500) : AppColors.blue,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GroupAbout extends StatelessWidget {
  const _GroupAbout({required this.group});

  final GroupSummary group;

  @override
  Widget build(BuildContext context) {
    final isPrivate = group.privacy.toLowerCase() == 'private' ||
        group.privacy.toLowerCase() == 'privat';
    final rows = <(String, String)>[
      ('Kategori', group.categoryLabel),
      ('Privasi', isPrivate ? 'Privat' : 'Publik'),
      ('Anggota', '${Formatters.compactNumber(group.memberCount)} anggota'),
      ('Peranmu', group.isMember ? (group.role.isEmpty ? 'Anggota' : group.role) : 'Belum bergabung'),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tentang grup',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            group.description.isEmpty
                ? 'Belum ada deskripsi untuk grup ini.'
                : group.description,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.65,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 16),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      row.$1,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.$2,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
