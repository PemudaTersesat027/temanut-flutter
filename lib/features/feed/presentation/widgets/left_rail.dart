import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_snack.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../auth/domain/app_user.dart';

class LeftRail extends ConsumerWidget {
  const LeftRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileWidget(user: user),
        const SizedBox(height: 14),
        _ShortcutWidget(username: user?.handleWithoutAt ?? ''),
        const SizedBox(height: 14),
        const _IndependentNote(),
      ],
    );
  }
}

class _ProfileWidget extends StatelessWidget {
  const _ProfileWidget({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final name = user?.name.trim().isNotEmpty == true ? user!.name : 'Pengguna';
    final avatarUrl = user?.avatarUrl;
    final coverUrl = user?.coverUrl;
    final program =
        user?.program.trim().isNotEmpty == true ? user!.program : 'Mahasiswa UT';
    final cohort = user?.cohort.trim() ?? '';
    final bio = user?.bio.trim() ?? '';
    final followers = user?.followersCount ?? 0;
    final following = user?.followingCount ?? 0;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 66,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.blue, AppColors.blueDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  image: coverUrl != null && coverUrl.trim().isNotEmpty
                      ? DecorationImage(
                          image: CachedNetworkImageProvider(coverUrl.trim()),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
              ),
              Positioned(
                left: 15,
                bottom: -23,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x22111122),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: UserAvatar(
                    imageUrl: avatarUrl,
                    name: name,
                    size: 52,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 30, 15, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  cohort.isNotEmpty ? '$program · Angkatan $cohort' : program,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.45,
                    color: Color(0xFF858A9A),
                  ),
                ),
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Text(
                    bio,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.6,
                      color: Color(0xFF6F7587),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _MiniStat(
                      value: Formatters.compactNumber(followers),
                      label: 'pengikut',
                    ),
                    const SizedBox(width: 17),
                    _MiniStat(
                      value: Formatters.compactNumber(following),
                      label: 'mengikuti',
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

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.blue,
            ),
          ),
          TextSpan(text: ' $label'),
        ],
      ),
      style: const TextStyle(fontSize: 10, color: Color(0xFF878C9C)),
    );
  }
}

class _ShortcutWidget extends StatelessWidget {
  const _ShortcutWidget({required this.username});

  final String username;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 2, bottom: 8),
            child: Text(
              'Pintasan',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          _Shortcut(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Diskusi terbaru',
            onTap: () => showComingSoon(context, 'Diskusi terbaru'),
          ),
          _Shortcut(
            icon: Icons.people_outline_rounded,
            label: 'Temukan pengguna',
            onTap: () => showComingSoon(context, 'Temukan pengguna'),
          ),
          _Shortcut(
            icon: Icons.group_outlined,
            label: 'Pengikutmu',
            onTap: () => context.go(
              username.isEmpty ? '/profil' : '/profil/$username/followers',
            ),
          ),
          _Shortcut(
            icon: Icons.menu_book_outlined,
            label: 'Mata kuliah saya',
            onTap: () => context.go('/belajar'),
          ),
          _Shortcut(
            icon: Icons.calendar_today_outlined,
            label: 'Agenda minggu ini',
            onTap: () => context.go('/agenda'),
          ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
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
      borderRadius: BorderRadius.circular(7),
      child: SizedBox(
        height: 36,
        child: Row(
          children: [
            Icon(icon, size: 16, color: const Color(0xFF858BA0)),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF73798C),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IndependentNote extends StatelessWidget {
  const _IndependentNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.shield_outlined,
            size: 15,
            color: Color(0xFF9AA0B0),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Komunitas independen mahasiswa. ',
                  style: TextStyle(
                    fontSize: 9.5,
                    height: 1.6,
                    color: Color(0xFF8D92A0),
                  ),
                ),
                InkWell(
                  onTap: () => showComingSoon(context, 'Tentang TemanUT'),
                  child: const Text(
                    'Tentang TemanUT',
                    style: TextStyle(
                      fontSize: 9.5,
                      height: 1.6,
                      fontWeight: FontWeight.w700,
                      color: AppColors.blue,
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
