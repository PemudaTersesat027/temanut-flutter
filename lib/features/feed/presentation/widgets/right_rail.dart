import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_snack.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../application/rail_controller.dart';
import '../../domain/group_summary.dart';
import '../../domain/suggested_account.dart';

class RightRail extends ConsumerWidget {
  const RightRail({super.key, this.grid = false});

  /// When [grid] is true the rail renders below the feed as two columns, which
  /// mirrors the CSS layout for viewports up to 950px. The community card and
  /// footer note are hidden in that mode, exactly like the web build.
  final bool grid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rail = ref.watch(railControllerProvider);

    if (grid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(child: _TrendingWidget()),
              const SizedBox(width: 9),
              Expanded(child: _SuggestedAccountsWidget(rail: rail)),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _GroupsWidget(rail: rail)),
              const SizedBox(width: 9),
              const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TrendingWidget(),
        const SizedBox(height: 12),
        _SuggestedAccountsWidget(rail: rail),
        const SizedBox(height: 12),
        _GroupsWidget(rail: rail),
        const SizedBox(height: 12),
        const _CommunityCard(),
        const SizedBox(height: 10),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'TemanUT adalah platform komunitas independen mahasiswa dan bukan '
            'produk resmi Universitas Terbuka.',
            style: TextStyle(
              fontSize: 9,
              height: 1.7,
              color: Color(0xFF9A9EAB),
            ),
          ),
        ),
      ],
    );
  }
}

class _TrendingWidget extends StatelessWidget {
  const _TrendingWidget();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Topik populer',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => showComingSoon(context, 'Diskusi'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 26),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Lihat diskusi'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFD),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.line),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.local_fire_department_outlined,
                  size: 22,
                  color: AppColors.yellowInk,
                ),
                SizedBox(height: 6),
                Text(
                  'Topik populer akan ditampilkan ketika tersedia dari server.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.55,
                    color: AppColors.muted,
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

class _SuggestedAccountsWidget extends ConsumerWidget {
  const _SuggestedAccountsWidget({required this.rail});

  final RailState rail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Disarankan untuk Diikuti',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => showComingSoon(context, 'Temukan pengguna'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 26),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          if (rail.loadingSuggestions)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (rail.suggestionsError != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                rail.suggestionsError!,
                style: const TextStyle(
                  fontSize: 10,
                  height: 1.5,
                  color: AppColors.danger,
                ),
              ),
            )
          else if (rail.suggestions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Belum ada rekomendasi akun.',
                style: TextStyle(fontSize: 10, color: AppColors.mutedLight),
              ),
            )
          else
            for (final account in rail.suggestions)
              _SuggestedAccountRow(account: account, rail: rail),
        ],
      ),
    );
  }
}

class _SuggestedAccountRow extends ConsumerWidget {
  const _SuggestedAccountRow({required this.account, required this.rail});

  final SuggestedAccount account;
  final RailState rail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = account.user;
    final name = user.name.trim().isEmpty ? 'Pengguna' : user.name;
    final following = rail.isFollowing(account);
    final pending = rail.pendingFollow.contains(user.id);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F4))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(imageUrl: user.avatarUrl, name: name, size: 32),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF343A50),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.username.isNotEmpty && user.program.isNotEmpty
                      ? '${user.username} · ${user.program}'
                      : (user.username.isNotEmpty ? user.username : user.program),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: Color(0xFF858B9A),
                  ),
                ),
                if (account.reason.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    account.reason,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9,
                      color: Color(0xFF777FA7),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          _RoundAction(
            following: following,
            pending: pending,
            tooltip: following
                ? 'Berhenti mengikuti $name'
                : 'Ikuti $name',
            onTap: () async {
              final message = await ref
                  .read(railControllerProvider.notifier)
                  .toggleFollow(account);
              if (!context.mounted) return;
              if (message != null) {
                showAppSnack(context, message, isError: true);
              } else {
                showAppSnack(
                  context,
                  following ? 'Berhenti mengikuti $name' : 'Mengikuti $name',
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class _GroupsWidget extends ConsumerWidget {
  const _GroupsWidget({required this.rail});

  final RailState rail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Grup untukmu',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/groups'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 26),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          if (rail.loadingGroups)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (rail.groupsError != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                rail.groupsError!,
                style: const TextStyle(
                  fontSize: 10,
                  height: 1.5,
                  color: AppColors.danger,
                ),
              ),
            )
          else if (rail.groups.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Belum ada rekomendasi grup.',
                style: TextStyle(fontSize: 10, color: AppColors.mutedLight),
              ),
            )
          else
            for (final group in rail.groups)
              _SuggestedGroupRow(group: group, rail: rail),
        ],
      ),
    );
  }
}

class _SuggestedGroupRow extends ConsumerWidget {
  const _SuggestedGroupRow({required this.group, required this.rail});

  final GroupSummary group;
  final RailState rail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final joined = rail.isJoined(group);
    final pending = rail.pendingJoin.contains(group.id);
    final name = group.name.trim().isEmpty ? 'Grup' : group.name;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F4))),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFE7EBFF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              group.initial,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF344DB0),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${group.membersLabel} anggota',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: Color(0xFF9297A5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _RoundAction(
            following: joined,
            pending: pending,
            tooltip: joined ? 'Sudah bergabung' : 'Gabung $name',
            onTap: () async {
              final message = await ref
                  .read(railControllerProvider.notifier)
                  .toggleJoin(group);
              if (!context.mounted) return;
              if (message != null) {
                showAppSnack(context, message, isError: true);
              } else {
                showAppSnack(
                  context,
                  joined ? 'Kamu keluar dari grup' : 'Berhasil bergabung dengan grup',
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.following,
    required this.pending,
    required this.tooltip,
    required this.onTap,
  });

  final bool following;
  final bool pending;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: following ? const Color(0xFFEDF0FF) : Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: pending ? null : onTap,
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: following
                    ? const Color(0xFFD5DAF3)
                    : const Color(0xFFE5E7EF),
              ),
            ),
            child: pending
                ? const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 1.8),
                  )
                : Icon(
                    following ? Icons.check_rounded : Icons.add_rounded,
                    size: 15,
                    color: AppColors.blue,
                  ),
          ),
        ),
      ),
    );
  }
}

class _CommunityCard extends StatelessWidget {
  const _CommunityCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 16, 15, 16),
      decoration: BoxDecoration(
        color: AppColors.blue,
        borderRadius: BorderRadius.circular(13),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '✳',
            style: TextStyle(
              fontSize: 18,
              height: 1,
              color: AppColors.yellow,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Belajar lebih seru saat bareng.',
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Temukan teman seperjalanan, berbagi pengalaman, dan tumbuh '
            'bersama.',
            style: TextStyle(
              fontSize: 10,
              height: 1.6,
              color: Color(0xFFD7DBF0),
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => context.go('/groups'),
            borderRadius: BorderRadius.circular(6),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Jelajahi komunitas',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFFF0A8),
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: Color(0xFFFFF0A8),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
