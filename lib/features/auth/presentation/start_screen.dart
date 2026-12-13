import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand_logo.dart';
import '../application/auth_controller.dart';

enum _StartStatus { checking, online, offline }

class StartScreen extends ConsumerStatefulWidget {
  const StartScreen({super.key});

  @override
  ConsumerState<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends ConsumerState<StartScreen> {
  _StartStatus _status = _StartStatus.checking;
  Timer? _redirectTimer;
  int _attempt = 0;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkServer());
  }

  @override
  void dispose() {
    _redirectTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkServer() async {
    final attempt = ++_attempt;
    _navigated = false;
    _redirectTimer?.cancel();

    if (mounted) {
      setState(() => _status = _StartStatus.checking);
    }

    final startedAt = DateTime.now();

    try {
      await ref.read(authRepositoryProvider).health();
    } catch (_) {
      await _waitMinimum(startedAt);
      if (!mounted || attempt != _attempt) return;
      setState(() => _status = _StartStatus.offline);
      return;
    }

    await _waitMinimum(startedAt);
    if (!mounted || attempt != _attempt) return;

    setState(() => _status = _StartStatus.online);
    _scheduleRedirect();
  }

  /// Waits until the stored session has been restored, then routes onward.
  void _scheduleRedirect() {
    if (!mounted || _navigated) return;
    if (_status != _StartStatus.online) return;

    final auth = ref.read(authControllerProvider);
    if (auth.isRestoring) return;

    _navigated = true;
    _redirectTimer?.cancel();
    _redirectTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      context.go(auth.isAuthenticated ? '/beranda' : '/login');
    });
  }

  Future<void> _waitMinimum(DateTime startedAt) async {
    const minimum = Duration(milliseconds: 900);
    final elapsed = DateTime.now().difference(startedAt);
    if (elapsed < minimum) {
      await Future<void>.delayed(minimum - elapsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final signedIn = auth.isAuthenticated;

    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next.isRestoring) return;
      _scheduleRedirect();
    });

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF0F3FF),
              Colors.white,
              Color(0xFFFFFAE9),
            ],
          ),
        ),
        child: ClipRect(
          child: Stack(
            children: [
              Positioned(
                right: -110,
                top: -120,
                child: _Glow(size: 340, color: AppColors.blueSoft),
              ),
              Positioned(
                left: -110,
                bottom: -110,
                child: _Glow(size: 320, color: AppColors.yellowSoft),
              ),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: 40,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const BrandMark(size: 102, radius: 30),
                          const SizedBox(height: 22),
                          const BrandWordmark(fontSize: 35),
                          const SizedBox(height: 6),
                          const Text(
                            'Teman Dalam Segala Tugas',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.2,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 46),
                          _StatusPanel(
                            status: auth.isRestoring
                                ? _StartStatus.checking
                                : signedIn
                                    ? _StartStatus.online
                                    : _status,
                            restoring: auth.isRestoring,
                            signedIn: signedIn,
                            onRetry: _checkServer,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 18,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'TEMANUT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3.2,
                          color: Color(0x99172A88),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Your academic companion',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.mutedLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({
    required this.status,
    required this.restoring,
    required this.signedIn,
    required this.onRetry,
  });

  final _StartStatus status;
  final bool restoring;
  final bool signedIn;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (status == _StartStatus.offline) {
      return Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              size: 25,
              color: AppColors.danger,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Server Tidak Terhubung',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Tidak dapat menghubungi server TemanUT. Periksa koneksi '
            'internet kamu dan coba lagi.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.65,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba Lagi'),
            ),
          ),
        ],
      );
    }

    final message = restoring
        ? 'Memeriksa sesi akun...'
        : signedIn
            ? 'Menyiapkan beranda...'
            : status == _StartStatus.online
                ? 'Server terhubung'
                : 'Memeriksa koneksi server...';

    return Column(
      children: [
        const SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (status == _StartStatus.online && !restoring) ...[
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF2E9A6A),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
            ],
            Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: status == _StartStatus.online && !restoring
                    ? const Color(0xFF237750)
                    : AppColors.muted,
              ),
            ),
          ],
        ),
        if (status == _StartStatus.online && !restoring && !signedIn) ...[
          const SizedBox(height: 7),
          const Text(
            'Mengalihkan ke halaman login...',
            style: TextStyle(fontSize: 11, color: AppColors.mutedLight),
          ),
        ],
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.9), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
