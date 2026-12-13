import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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

class ConnectionsScreen extends ConsumerStatefulWidget {
  const ConnectionsScreen({
    super.key,
    required this.username,
    required this.followers,
  });

  final String username;
  final bool followers;

  @override
  ConsumerState<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends ConsumerState<ConnectionsScreen> {
  List<AppUser> _users = const [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String? _nextCursor;
  bool _hasMore = false;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _load(reset: true));
  }

  Future<void> _load({required bool reset}) async {
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });

    try {
      final result = await ref.read(profileRepositoryProvider).getConnections(
            widget.username,
            followers: widget.followers,
            cursor: reset ? null : _nextCursor,
          );
      if (!mounted) return;
      setState(() {
        _users = reset ? result.items : [..._users, ...result.items];
        _nextCursor = result.nextCursor;
        _hasMore = result.hasMore;
        _loading = false;
        _loadingMore = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = 'Gagal memuat daftar pengguna.';
      });
    }
  }

  Future<void> _toggleFollow(AppUser user) async {
    if (_busy.contains(user.id)) return;
    setState(() => _busy.add(user.id));
    try {
      await ref.read(feedRepositoryProvider).toggleFollow(
            userId: user.id,
            following: !user.isFollowing,
          );
      await _load(reset: true);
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
      if (mounted) setState(() => _busy.remove(user.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width > 950 ? 36.0 : (width <= 700 ? 14.0 : 25.0);
    final current = ref.watch(authControllerProvider).user;
    final title = widget.followers ? 'Pengikut' : 'Mengikuti';

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(horizontal, 18, horizontal, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Kembali',
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loading)
                const StatusCard(message: 'Memuat pengguna...', showSpinner: true)
              else if (_error != null)
                StatusCard(
                  variant: StatusCardVariant.error,
                  message: _error!,
                  actionLabel: 'Coba lagi',
                  onAction: () => _load(reset: true),
                )
              else if (_users.isEmpty)
                EmptyState(
                  icon: Icons.people_outline_rounded,
                  title: 'Belum ada $title',
                  message: widget.followers
                      ? 'Pengikut akan muncul di sini.'
                      : 'Akun yang diikuti akan muncul di sini.',
                )
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      for (final user in _users) ...[
                        _ConnectionTile(
                          user: user,
                          busy: _busy.contains(user.id),
                          isSelf: current?.id == user.id,
                          onTap: user.handleWithoutAt.isEmpty
                              ? null
                              : () => context.push(
                                    '/profil/${user.handleWithoutAt}',
                                  ),
                          onFollow: () => _toggleFollow(user),
                        ),
                        if (user != _users.last)
                          const Divider(height: 1, indent: 64),
                      ],
                      if (_hasMore)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                          child: OutlinedButton(
                            onPressed: _loadingMore
                                ? null
                                : () => _load(reset: false),
                            child: _loadingMore
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Muat lainnya'),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionTile extends StatelessWidget {
  const _ConnectionTile({
    required this.user,
    required this.busy,
    required this.isSelf,
    required this.onTap,
    required this.onFollow,
  });

  final AppUser user;
  final bool busy;
  final bool isSelf;
  final VoidCallback? onTap;
  final VoidCallback onFollow;

  @override
  Widget build(BuildContext context) {
    final name = user.name.trim().isNotEmpty ? user.name : 'Pengguna';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            UserAvatar(
              imageUrl: user.avatarUrl,
              name: name,
              size: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (user.username.isNotEmpty) user.username,
                      if (user.program.isNotEmpty) user.program,
                    ].join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.mutedLight,
                    ),
                  ),
                ],
              ),
            ),
            if (!isSelf) ...[
              const SizedBox(width: 8),
              user.isFollowing
                  ? OutlinedButton(
                      onPressed: busy ? null : onFollow,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      child: const Text('Mengikuti'),
                    )
                  : FilledButton(
                      onPressed: busy ? null : onFollow,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Ikuti'),
                    ),
            ],
            if (isSelf)
              Text(
                Formatters.compactNumber(user.followersCount),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.mutedLight,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
