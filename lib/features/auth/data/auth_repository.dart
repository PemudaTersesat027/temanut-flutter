import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/app_user.dart';
import '../domain/auth_session.dart';

class AuthRepository {
  const AuthRepository(this._api);

  final ApiClient _api;

  Future<AuthSession> login({
    required String login,
    required String password,
  }) async {
    final envelope = await _api.post(
      '/api/v1/auth/login',
      body: {
        'login': login.trim(),
        'password': password,
        'device_name': AppConfig.deviceName,
      },
    );

    final data = envelope.dataMap;
    final token = data['token'];
    final user = data['user'];

    if (token is! String || token.isEmpty || user is! Map) {
      throw const ApiException('Respons login server tidak valid.');
    }

    return AuthSession(
      token: token,
      user: AppUser.fromJson(Map<String, dynamic>.from(user)),
    );
  }

  Future<AppUser?> register({
    required String fullName,
    required String username,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final envelope = await _api.post(
      '/api/v1/auth/register',
      body: {
        'full_name': fullName.trim(),
        'username': username.trim().replaceFirst(RegExp(r'^@+'), ''),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    final user = envelope.dataMap['user'];
    if (user is Map) {
      return AppUser.fromJson(Map<String, dynamic>.from(user));
    }

    return null;
  }

  Future<void> health() async {
    final envelope = await _api.get('/api/v1/health');
    final status = envelope.dataMap['status'];

    if (status != 'ok') {
      throw const ApiException('Server belum siap.');
    }
  }
}
