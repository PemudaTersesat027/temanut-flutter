import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_colors.dart';
import 'core/widgets/brand_logo.dart';
import 'features/agenda/presentation/agenda_screen.dart';
import 'features/auth/application/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/register_screen.dart';
import 'features/auth/presentation/start_screen.dart';
import 'features/feed/presentation/beranda_screen.dart';
import 'features/groups/presentation/group_detail_screen.dart';
import 'features/groups/presentation/groups_screen.dart';
import 'features/learning/presentation/course_detail_screen.dart';
import 'features/learning/presentation/learning_screen.dart';
import 'features/profile/presentation/connections_screen.dart';
import 'features/profile/presentation/edit_profile_screen.dart';
import 'features/profile/presentation/profile_screen.dart';
import 'shared/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();

  ref.listen<AuthState>(authControllerProvider, (_, _) {
    refresh.notify();
  });
  ref.onDispose(refresh.dispose);

  Widget shell(Widget child) => AppShell(child: child);

  return GoRouter(
    initialLocation: '/start',
    refreshListenable: refresh,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      final isStart = location == '/start';
      final isAuthRoute = location == '/login' || location == '/register';
      final isPublicRoute = isStart || isAuthRoute;

      if (auth.status == AuthStatus.restoring) {
        return isStart ? null : '/start';
      }

      if (auth.isAuthenticated) {
        if (isPublicRoute) return '/beranda';
        return null;
      }

      if (!isPublicRoute) return '/login';
      return null;
    },
    routes: [
      GoRoute(
        path: '/start',
        name: 'start',
        builder: (context, state) => const StartScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/beranda',
        name: 'beranda',
        builder: (context, state) => shell(const BerandaScreen()),
      ),
      GoRoute(
        path: '/groups',
        name: 'groups',
        builder: (context, state) => shell(
          GroupsScreen(
            initialScope:
                state.uri.queryParameters['scope'] == 'joined'
                    ? 'joined'
                    : 'discover',
          ),
        ),
      ),
      GoRoute(
        path: '/groups/:id',
        name: 'group-detail',
        builder: (context, state) => shell(
          GroupDetailScreen(groupId: state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/belajar',
        name: 'learning',
        builder: (context, state) => shell(const LearningScreen()),
      ),
      GoRoute(
        path: '/belajar/:id',
        name: 'course-detail',
        builder: (context, state) => shell(
          CourseDetailScreen(courseId: state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/agenda',
        name: 'agenda',
        builder: (context, state) => shell(const AgendaScreen()),
      ),
      GoRoute(
        path: '/profil',
        name: 'profile',
        builder: (context, state) => shell(const ProfileScreen()),
      ),
      GoRoute(
        path: '/profil/edit',
        name: 'profile-edit',
        builder: (context, state) => shell(const EditProfileScreen()),
      ),
      GoRoute(
        path: '/profil/:username',
        name: 'profile-user',
        builder: (context, state) => shell(
          ProfileScreen(username: state.pathParameters['username']),
        ),
      ),
      GoRoute(
        path: '/profil/:username/followers',
        name: 'profile-followers',
        builder: (context, state) => shell(
          ConnectionsScreen(
            username: state.pathParameters['username'] ?? '',
            followers: true,
          ),
        ),
      ),
      GoRoute(
        path: '/profil/:username/following',
        name: 'profile-following',
        builder: (context, state) => shell(
          ConnectionsScreen(
            username: state.pathParameters['username'] ?? '',
            followers: false,
          ),
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.canvas,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(size: 64),
              const SizedBox(height: 20),
              const Text(
                'Halaman tidak ditemukan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tautan yang kamu buka tidak tersedia di versi ini.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go('/beranda'),
                child: const Text('Kembali ke Beranda'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
});

class _RouterRefresh extends ChangeNotifier {
  void notify() => notifyListeners();
}
