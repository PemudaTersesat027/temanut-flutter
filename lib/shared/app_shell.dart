import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/app_snack.dart';
import '../core/widgets/brand_logo.dart';
import '../core/widgets/user_avatar.dart';
import '../features/agenda/application/agenda_controller.dart';
import '../features/agenda/presentation/widgets/agenda_editor_sheet.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/auth/domain/app_user.dart';
import '../features/feed/presentation/widgets/composer_card.dart';
import '../features/learning/presentation/widgets/course_editor_sheet.dart';

/// Frame shared by the authenticated screens.
///
/// Wide screens get the web-style top bar and left navigation rail. Phones
/// switch to a compact top bar with a bottom navigation bar and one floating
/// action.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Mirrors `.workspace` / `.sidebar` in App.css: the navigation rail is
        // visible above 950px (205px wide there, 250px above), and phones
        // switch to the bottom bar below 700px.
        final showRail = width > 700;
        final isPhone = width <= 700;
        final railWidth = width > 950 ? 244.0 : 205.0;
        final location = GoRouterState.of(context).matchedLocation;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const _TopBar(),
                Expanded(
                  child: showRail
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Sidebar(width: railWidth, location: location),
                            Expanded(child: child),
                          ],
                        )
                      : child,
                ),
              ],
            ),
          ),
          bottomNavigationBar:
              isPhone ? _BottomNav(location: location) : null,
          floatingActionButton: isPhone ? _ShellFab(location: location) : null,
        );
      },
    );
  }
}

bool _isActiveRoute(String location, String path) {
  if (path == '/beranda') return location == '/beranda';
  return location == path || location.startsWith('$path/');
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 700;
    final user = ref.watch(authControllerProvider).user;

    return Container(
      height: 64,
      decoration: const BoxDecoration(
        color: Color(0xFAFFFFFF),
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1600),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 30),
            child: Row(
              children: [
                InkWell(
                  onTap: () => context.go('/beranda'),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: BrandRow(
                      markSize: compact ? 32 : 36,
                      fontSize: compact ? 19 : 21,
                    ),
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(width: 34),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: _SearchButton(),
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
                if (!compact) const SizedBox(width: 16),
                _TopIconButton(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'Pesan',
                  onTap: () => showComingSoon(context, 'Pesan'),
                ),
                _TopIconButton(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifikasi',
                  onTap: () => showComingSoon(context, 'Notifikasi'),
                ),
                const SizedBox(width: 4),
                _ProfileMenu(user: user),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => showComingSoon(context, 'Pencarian'),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.searchFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: const Row(
          children: [
            Icon(Icons.search_rounded, size: 17, color: AppColors.mutedLight),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Cari teman, grup, atau topik...',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: AppColors.mutedLight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      color: AppColors.muted,
      splashRadius: 22,
    );
  }
}

class _ProfileMenu extends ConsumerWidget {
  const _ProfileMenu({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = user?.name.trim().isNotEmpty == true ? user!.name : 'Pengguna';
    final avatar = user?.avatarUrl;

    return PopupMenuButton<String>(
      tooltip: 'Menu akun',
      offset: const Offset(0, 46),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      onSelected: (value) {
        if (value == 'logout') {
          _confirmLogout(context, ref);
        } else if (value == 'profile') {
          context.go('/profil');
        } else {
          showComingSoon(context, 'Pengaturan');
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: 'profile',
          child: Row(
            children: [
              Icon(Icons.person_outline_rounded, size: 18),
              SizedBox(width: 10),
              Text('Profil saya'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'settings',
          child: Row(
            children: [
              Icon(Icons.settings_outlined, size: 18),
              SizedBox(width: 10),
              Text('Pengaturan'),
            ],
          ),
        ),
        PopupMenuDivider(),
        PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 18, color: AppColors.danger),
              SizedBox(width: 10),
              Text('Keluar', style: TextStyle(color: AppColors.danger)),
            ],
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: UserAvatar(imageUrl: avatar, name: name, size: 34),
      ),
    );
  }
}

Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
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
        'Keluar dari TemanUT?',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      content: const Text(
        'Kamu perlu masuk kembali untuk melihat beranda dan berinteraksi '
        'dengan komunitas.',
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
          child: const Text('Keluar'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    await ref.read(authControllerProvider.notifier).logout();
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({required this.width, required this.location});

  final double width;
  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.name.trim().isNotEmpty == true ? user!.name : 'Pengguna';
    final subtitle = user?.program.isNotEmpty == true
        ? user!.program
        : 'Mahasiswa UT';

    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 26, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 10, bottom: 10),
                    child: _Eyebrow('MENU UTAMA'),
                  ),
                  _SideNavItem(
                    icon: Icons.home_outlined,
                    label: 'Beranda',
                    active: _isActiveRoute(location, '/beranda'),
                    onTap: () => context.go('/beranda'),
                  ),
                  _SideNavItem(
                    icon: Icons.people_outline_rounded,
                    label: 'Grup',
                    active: _isActiveRoute(location, '/groups'),
                    onTap: () => context.go('/groups'),
                  ),
                  _SideNavItem(
                    icon: Icons.menu_book_outlined,
                    label: 'Belajar',
                    active: _isActiveRoute(location, '/belajar'),
                    onTap: () => context.go('/belajar'),
                  ),
                  _SideNavItem(
                    icon: Icons.calendar_today_outlined,
                    label: 'Agenda',
                    active: _isActiveRoute(location, '/agenda'),
                    onTap: () => context.go('/agenda'),
                  ),
                  _SideNavItem(
                    icon: Icons.person_outline_rounded,
                    label: 'Profil',
                    active: _isActiveRoute(location, '/profil'),
                    onTap: () => context.go('/profil'),
                  ),
                  const _SidebarRule(),
                  const Padding(
                    padding: EdgeInsets.only(left: 10, bottom: 10),
                    child: _Eyebrow('KOMUNITAS'),
                  ),
                  _SideNavItem(
                    icon: Icons.forum_outlined,
                    label: 'Diskusi',
                    onTap: () => showComingSoon(context, 'Diskusi'),
                  ),
                  _SideNavItem(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Pesan',
                    onTap: () => showComingSoon(context, 'Pesan'),
                  ),
                  _SideNavItem(
                    icon: Icons.notifications_none_rounded,
                    label: 'Notifikasi',
                    onTap: () => showComingSoon(context, 'Notifikasi'),
                  ),
                  const _SidebarRule(),
                  Row(
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 10),
                        child: _Eyebrow('GRUP SAYA'),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Lihat semua grup',
                        onPressed: () => context.go('/groups'),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        color: AppColors.mutedLight,
                        constraints: const BoxConstraints(
                          minWidth: 30,
                          minHeight: 30,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => context.go('/groups?scope=joined'),
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: const Size(0, 36),
                      foregroundColor: AppColors.muted,
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Row(
                      children: [
                        Text('Lihat grup saya'),
                        Spacer(),
                        Icon(Icons.arrow_forward_rounded, size: 15),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              children: [
                _SideNavItem(
                  icon: Icons.settings_outlined,
                  label: 'Pengaturan',
                  compact: true,
                  onTap: () => showComingSoon(context, 'Pengaturan'),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () => _confirmLogout(context, ref),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        UserAvatar(
                          imageUrl: user?.avatarUrl,
                          name: name,
                          size: 32,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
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
                                  fontSize: 10,
                                  color: AppColors.mutedLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.logout_rounded,
                          size: 16,
                          color: AppColors.mutedLight,
                        ),
                      ],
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

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: AppColors.mutedLight,
      ),
    );
  }
}

class _SidebarRule extends StatelessWidget {
  const _SidebarRule();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 18),
      child: Divider(height: 1),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: active ? AppColors.blueSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: SizedBox(
            height: compact ? 38 : 42,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 19,
                    color: active ? AppColors.blue : AppColors.muted,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? AppColors.blue : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _BottomNavItem(
                icon: Icons.home_rounded,
                label: 'Beranda',
                active: _isActiveRoute(location, '/beranda'),
                onTap: () => context.go('/beranda'),
              ),
              _BottomNavItem(
                icon: Icons.people_outline_rounded,
                label: 'Grup',
                active: _isActiveRoute(location, '/groups'),
                onTap: () => context.go('/groups'),
              ),
              _BottomNavItem(
                icon: Icons.menu_book_outlined,
                label: 'Belajar',
                active: _isActiveRoute(location, '/belajar'),
                onTap: () => context.go('/belajar'),
              ),
              _BottomNavItem(
                icon: Icons.calendar_today_outlined,
                label: 'Agenda',
                active: _isActiveRoute(location, '/agenda'),
                onTap: () => context.go('/agenda'),
              ),
              _BottomNavItem(
                icon: Icons.person_outline_rounded,
                label: 'Profil',
                active: _isActiveRoute(location, '/profil'),
                onTap: () => context.go('/profil'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: active ? AppColors.blue : AppColors.mutedLight,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.blue : AppColors.mutedLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShellFab extends ConsumerWidget {
  const _ShellFab({required this.location});

  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (location == '/belajar') {
      return _fab(
        heroTag: 'course-fab',
        tooltip: 'Tambah mata kuliah',
        onPressed: () => _addCourse(context),
      );
    }
    if (location == '/agenda') {
      return _fab(
        heroTag: 'agenda-fab',
        tooltip: 'Tambah agenda',
        onPressed: () => _addAgenda(context, ref),
      );
    }
    return const _ComposeFab();
  }

  Widget _fab({
    required String heroTag,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return FloatingActionButton(
      heroTag: heroTag,
      tooltip: tooltip,
      onPressed: onPressed,
      backgroundColor: AppColors.blue,
      foregroundColor: Colors.white,
      shape: const CircleBorder(),
      child: const Icon(Icons.add_rounded, size: 26),
    );
  }
}

Future<void> _addCourse(BuildContext context) async {
  final saved = await showCourseEditorSheet(context);
  if (saved && context.mounted) {
    showAppSnack(context, 'Mata kuliah berhasil ditambahkan');
  }
}

Future<void> _addAgenda(BuildContext context, WidgetRef ref) async {
  final target = ref.read(agendaComposerTargetProvider);
  final saved = await showAgendaEditorSheet(
    context,
    monthKey: target.monthKey,
    initialDate: target.date,
  );
  if (saved && context.mounted) {
    showAppSnack(context, 'Agenda berhasil disimpan');
  }
}

class _ComposeFab extends ConsumerWidget {
  const _ComposeFab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FloatingActionButton(
      heroTag: 'compose-fab',
      onPressed: () => _showQuickActions(context, ref),
      backgroundColor: AppColors.blue,
      foregroundColor: Colors.white,
      shape: const CircleBorder(),
      child: const Icon(Icons.add_rounded, size: 26),
    );
  }
}

Future<void> _showQuickActions(BuildContext context, WidgetRef ref) async {
  final action = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Text(
                'Aksi cepat',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            ListTile(
              leading: const _QuickIcon(Icons.edit_note_rounded),
              title: const Text('Buat postingan'),
              subtitle: const Text('Bagikan cerita dengan komunitas'),
              onTap: () => Navigator.of(sheetContext).pop('post'),
            ),
            ListTile(
              leading: const _QuickIcon(Icons.photo_library_outlined),
              title: const Text('Bagikan foto'),
              subtitle: const Text('Unggah momen belajarmu'),
              onTap: () => Navigator.of(sheetContext).pop('photo'),
            ),
            ListTile(
              leading: const _QuickIcon(Icons.forum_outlined),
              title: const Text('Mulai diskusi'),
              subtitle: const Text('Tanyakan sesuatu ke komunitas'),
              onTap: () => Navigator.of(sheetContext).pop('discussion'),
            ),
          ],
        ),
      ),
    ),
  );

  if (!context.mounted || action == null) return;

  final category = switch (action) {
    'discussion' => 'Diskusi',
    _ => 'Umum',
  };

  await openFeedComposer(
    context,
    ref,
    category: category,
    photo: action == 'photo',
  );
}

class _QuickIcon extends StatelessWidget {
  const _QuickIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 20, color: AppColors.blue),
    );
  }
}
