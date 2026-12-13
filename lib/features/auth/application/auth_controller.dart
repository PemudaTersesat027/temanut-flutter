import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/network/api_exception.dart';
import '../domain/app_user.dart';

enum AuthStatus { restoring, unauthenticated, authenticated }

class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.isSubmitting = false,
  });

  const AuthState.restoring()
      : status = AuthStatus.restoring,
        user = null,
        isSubmitting = false;

  const AuthState.unauthenticated()
      : status = AuthStatus.unauthenticated,
        user = null,
        isSubmitting = false;

  final AuthStatus status;
  final AppUser? user;
  final bool isSubmitting;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;
  bool get isRestoring => status == AuthStatus.restoring;

  AuthState copyWith({bool? isSubmitting, AppUser? user}) {
    return AuthState(
      status: status,
      user: user ?? this.user,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends Notifier<AuthState> {
  bool _handlingUnauthorized = false;

  @override
  AuthState build() {
    ref.watch(apiClientProvider).onUnauthorized = _handleUnauthorized;
    Future.microtask(_restoreSession);
    return const AuthState.restoring();
  }

  Future<void> _restoreSession() async {
    try {
      final stored = await ref.read(sessionStorageProvider).restore();
      if (!ref.mounted) return;

      if (stored == null) {
        state = const AuthState.unauthenticated();
        return;
      }

      state = AuthState(
        status: AuthStatus.authenticated,
        user: AppUser.fromJson(stored.user),
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = const AuthState.unauthenticated();
    }
  }

  /// Returns `null` on success, or a user-facing error message.
  Future<String?> login({
    required String login,
    required String password,
  }) async {
    if (state.isSubmitting) return null;

    state = state.copyWith(isSubmitting: true);

    try {
      final session = await ref.read(authRepositoryProvider).login(
            login: login,
            password: password,
          );

      await ref.read(sessionStorageProvider).save(
            token: session.token,
            user: session.user.raw,
          );

      if (!ref.mounted) return null;

      state = AuthState(
        status: AuthStatus.authenticated,
        user: session.user,
      );

      return null;
    } on ApiException catch (error) {
      if (ref.mounted) {
        state = state.copyWith(isSubmitting: false);
      }
      return error.message;
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(isSubmitting: false);
      }
      return 'Login gagal. Periksa koneksi dan coba lagi.';
    }
  }

  /// Returns `null` on success, or a user-facing error message.
  Future<String?> register({
    required String fullName,
    required String username,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      await ref.read(authRepositoryProvider).register(
            fullName: fullName,
            username: username,
            email: email,
            password: password,
            passwordConfirmation: passwordConfirmation,
          );
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Pendaftaran gagal. Periksa koneksi dan coba lagi.';
    }
  }

  /// Stores a fresh user payload returned by the profile endpoints.
  Future<void> updateUser(AppUser user) async {
    await ref.read(sessionStorageProvider).saveUser(user.raw);
    if (!ref.mounted) return;
    state = state.copyWith(user: user);
  }

  Future<void> logout() async {
    try {
      await ref.read(sessionStorageProvider).clear();
    } finally {
      if (ref.mounted) {
        state = const AuthState.unauthenticated();
      }
    }
  }

  void _handleUnauthorized() {
    if (_handlingUnauthorized) return;
    if (!state.isAuthenticated) return;

    _handlingUnauthorized = true;
    Future.microtask(() async {
      await logout();
      _handlingUnauthorized = false;
    });
  }
}
