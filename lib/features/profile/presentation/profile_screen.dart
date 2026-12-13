import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_snack.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_card.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../feed/domain/post.dart';
import '../../feed/presentation/widgets/comments_sheet.dart';
import '../../feed/presentation/widgets/post_card.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.username});

  final String? username;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  AppUser? _user;
  List<Post> _posts = const [];
  bool _loading = true;
  String? _error;
  String _tab = 'Postingan';
  bool _actionBusy = false;

  String get _routeHandle => Formatters.withoutAt(widget.username);

  bool get _isOwn {
    if (_routeHandle.isEmpty) return true;
    final current = ref.read(authControllerProvider).user;
    return current != null && current.handleWithoutAt == _routeHandle;
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.username != widget.username) {
      Future.microtask(_load);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repository = ref.read(profileRepositoryProvider);
      final own = _isOwn;
      final user = own
          ? await repository.getMe()
          : await repository.getProfile(_routeHandle);

      var posts = const <Post>[];
      if (own) {
        final result = await repository.getMyPosts();
        posts = result.items;
      }

      if (!mounted) return;
      if (own) {
        await ref.read(authControllerProvider.notifier).updateUser(user);
      }
      if (!mounted) return;
      setState(() {
        _user = user;
        _posts = posts;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat profil. Periksa koneksi dan coba lagi.';
      });
    }
  }

  Future<void> _toggleFollow() async {
    final user = _user;
    if (user == null || user.id.isEmpty || _actionBusy) return;

    setState(() => _actionBusy = true);
    try {
      await ref.read(feedRepositoryProvider).toggleFollow(
            userId: user.id,
            following: !user.isFollowing,
          );
      await _load();
      if (mounted) {
        showAppSnack(
          context,
          user.isFollowing ? 'Berhenti mengikuti' : 'Mulai mengikuti',
        );
      }
    } on ApiException catch (error) {
      if (mounted) showAppSnack(context, error.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Gagal memperbarui status mengikuti.',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _changeCover() async {
    if (_actionBusy) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (picked == null) return;

      setState(() => _actionBusy = true);
      final updated = await ref.read(profileRepositoryProvider).uploadCover(
            filePath: picked.path,
            fileName: picked.name,
          );
      await ref.read(authControllerProvider.notifier).updateUser(updated);
      if (!mounted) return;
      setState(() => _user = updated);
      showAppSnack(context, 'Foto cover berhasil diperbarui');
    } on ApiException catch (error) {
      if (mounted) showAppSnack(context, error.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Gagal memperbarui cover.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _openEdit() async {
    final updated = await context.push<AppUser>('/profil/edit');
    if (updated != null && mounted) {
      setState(() => _user = updated);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context).width;
    final horizontal = viewport > 950 ? 36.0 : (viewport <= 700 ? 14.0 : 25.0);

    return RefreshIndicator(
      color: AppColors.blue,
      backgroundColor: AppColors.surface,
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(horizontal, 18, horizontal, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_loading)
                  const StatusCard(
                    message: 'Memuat profil...',
                    showSpinner: true,
                  )
                else if (_error != null)
                  StatusCard(
                    variant: StatusCardVariant.error,
                    message: _error!,
                    actionLabel: 'Coba lagi',
                    onAction: _load,
                  )
                else if (_user != null) ...[
                  _ProfileHeader(
                    user: _user!,
                    isOwn: _isOwn,
                    busy: _actionBusy,
                    onEdit: _openEdit,
                    onCover: _changeCover,
                    onFollow: _toggleFollow,
                    onFollowers: () => context.push(
                      '/profil/${_user!.handleWithoutAt}/followers',
                    ),
                    onFollowing: () => context.push(
                      '/profil/${_user!.handleWithoutAt}/following',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ProfileTabs(
                    active: _tab,
                    onSelected: (value) => setState(() => _tab = value),
                  ),
                  const SizedBox(height: 14),
                  _buildTab(_user!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(AppUser user) {
    switch (_tab) {
      case 'Diskusi':
        return const EmptyState(
          icon: Icons.forum_outlined,
          title: 'Belum ada diskusi',
          message: 'Daftar diskusi per profil belum tersedia dari server.',
        );
      case 'Grup':
        return EmptyState(
          icon: Icons.people_outline_rounded,
          title: 'Daftar grup belum tersedia',
          message: 'Server belum menyediakan daftar grup per anggota. '
              'Kamu tetap bisa melihat grupmu lewat halaman Grup.',
          actionLabel: 'Ke halaman Grup',
          onAction: () => context.go('/groups'),
        );
      case 'Tentang':
        return _AboutCard(user: user);
      default:
        if (!_isOwn) {
          return const EmptyState(
            icon: Icons.article_outlined,
            title: 'Postingan belum tersedia',
            message: 'Server belum menyediakan daftar postingan pengguna lain.',
          );
        }
        if (_posts.isEmpty) {
          return const EmptyState(
            icon: Icons.article_outlined,
            title: 'Belum ada postingan',
            message: 'Postingan yang kamu buat akan muncul di sini.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final post in _posts) ...[
              PostCard(
                key: ValueKey('profile-post-${post.id}'),
                post: post,
                onComment: () => showCommentsSheet(context, post),
                onDeleted: (postId) {
                  setState(() {
                    _posts =
                        _posts.where((item) => item.id != postId).toList();
                  });
                },
                onUpdated: (updated) {
                  setState(() {
                    _posts = [
                      for (final item in _posts)
                        item.id == updated.id ? updated : item,
                    ];
                  });
                },
              ),
              const SizedBox(height: 13),
            ],
          ],
        );
    }
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.user,
    required this.isOwn,
    required this.busy,
    required this.onEdit,
    required this.onCover,
    required this.onFollow,
    required this.onFollowers,
    required this.onFollowing,
  });

  final AppUser user;
  final bool isOwn;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onCover;
  final VoidCallback onFollow;
  final VoidCallback onFollowers;
  final VoidCallback onFollowing;

  @override
  Widget build(BuildContext context) {
    final name = user.name.trim().isNotEmpty ? user.name : 'Pengguna';
    final cover = user.coverUrl;

    return AppCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 148,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (cover.isEmpty)
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.blue, AppColors.blueDeep],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  )
                else
                  CachedNetworkImage(
                    imageUrl: cover,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.blue, AppColors.blueDeep],
                        ),
                      ),
                    ),
                  ),
                if (isOwn)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: TextButton.icon(
                      onPressed: busy ? null : onCover,
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.45),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 34),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      icon: busy
                          ? const SizedBox(
                              width: 13,
                              height: 13,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.photo_camera_outlined, size: 15),
                      label: const Text('Ubah cover'),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(0, -34),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 3),
                    ),
                    child: UserAvatar(
                      imageUrl: user.avatarUrl,
                      name: name,
                      size: 78,
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -22),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            if (user.username.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                user.username,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                            if (user.accountTypeLabel.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.chipYellow,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  user.accountTypeLabel,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF826500),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (isOwn)
                        FilledButton.icon(
                          onPressed: onEdit,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          label: const Text('Edit profil'),
                        )
                      else
                        user.isFollowing
                            ? OutlinedButton(
                                onPressed: busy ? null : onFollow,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                child: const Text('Mengikuti'),
                              )
                            : FilledButton(
                                onPressed: busy ? null : onFollow,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                child: const Text('Ikuti'),
                              ),
                    ],
                  ),
                ),
                if (user.program.isNotEmpty ||
                    user.cohort.isNotEmpty ||
                    user.location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      if (user.program.isNotEmpty)
                        _InfoChip(
                          icon: Icons.school_outlined,
                          label: user.program,
                        ),
                      if (user.cohort.isNotEmpty)
                        _InfoChip(
                          icon: Icons.groups_2_outlined,
                          label: user.cohort,
                        ),
                      if (user.location.isNotEmpty)
                        _InfoChip(
                          icon: Icons.place_outlined,
                          label: user.location,
                        ),
                    ],
                  ),
                ],
                if (user.bio.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    user.bio,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: AppColors.text,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    _StatItem(
                      value: user.postsCount,
                      label: 'Postingan',
                      onTap: null,
                    ),
                    _StatItem(
                      value: user.followersCount,
                      label: 'Pengikut',
                      onTap: onFollowers,
                    ),
                    _StatItem(
                      value: user.followingCount,
                      label: 'Mengikuti',
                      onTap: onFollowing,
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

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.mutedLight),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.value,
    required this.label,
    required this.onTap,
  });

  final int value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.only(right: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            Formatters.compactNumber(value),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: content,
    );
  }
}

class _ProfileTabs extends StatelessWidget {
  const _ProfileTabs({required this.active, required this.onSelected});

  static const _tabs = ['Postingan', 'Diskusi', 'Grup', 'Tentang'];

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
                    color: active == tab
                        ? AppColors.blueSoft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tab,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: active == tab
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color:
                          active == tab ? AppColors.blue : AppColors.muted,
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

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final rows = <(IconData, String, String)>[
      (Icons.badge_outlined, 'Nama lengkap', user.name),
      (Icons.alternate_email_rounded, 'Username', user.username),
      (Icons.school_outlined, 'Program studi', user.program),
      (Icons.groups_2_outlined, 'Angkatan', user.cohort),
      (Icons.place_outlined, 'Lokasi', user.location),
      (Icons.info_outline_rounded, 'Bio', user.bio),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tentang',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(row.$1, size: 16, color: AppColors.mutedLight),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: Text(
                      row.$2,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.$3.isEmpty ? '—' : row.$3,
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
    );
  }
}
