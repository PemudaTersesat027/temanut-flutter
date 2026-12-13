import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/brand_logo.dart';

/// Responsive two-panel layout shared by the login and register screens.
///
/// Wide screens show the blue brand panel on the right, mirroring the web
/// authentication page. Phones get a single, scrollable card.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.child,
    this.backLocation = '/start',
    this.backLabel = 'Kembali',
  });

  final Widget child;
  final String backLocation;
  final String backLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 960;

        if (wide) {
          return Scaffold(
            backgroundColor: Colors.white,
            body: Row(
              children: [
                Expanded(
                  flex: 54,
                  child: _FormSide(
                    backLocation: backLocation,
                    backLabel: backLabel,
                    horizontalPadding: 48,
                    child: child,
                  ),
                ),
                const Expanded(flex: 46, child: _BrandPanel()),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF1F3FF),
                  AppColors.canvas,
                  Color(0xFFFFFAE9),
                ],
              ),
            ),
            child: SafeArea(
              child: _FormSide(
                backLocation: backLocation,
                backLabel: backLabel,
                horizontalPadding: 20,
                compact: true,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FormSide extends StatelessWidget {
  const _FormSide({
    required this.child,
    required this.backLocation,
    required this.backLabel,
    required this.horizontalPadding,
    this.compact = false,
  });

  final Widget child;
  final String backLocation;
  final String backLabel;
  final double horizontalPadding;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 22, horizontalPadding, 8),
          child: Row(
            children: [
              BrandRow(markSize: compact ? 34 : 38, fontSize: compact ? 19 : 20),
              const Spacer(),
              TextButton.icon(
                onPressed: () => context.go(backLocation),
                icon: const Icon(Icons.arrow_back_rounded, size: 15),
                label: Text(backLabel),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.muted,
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(horizontalPadding, 18, horizontalPadding, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: AppCard(
                  padding: EdgeInsets.all(compact ? 22 : 28),
                  radius: 20,
                  child: child,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 4, horizontalPadding, 16),
          child: const Text(
            'TEMANUT · YOUR ACADEMIC COMPANION',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: AppColors.mutedLight,
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.blue,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              right: -140,
              top: -120,
              child: _Orbit(size: 430, borderAlpha: 0.1),
            ),
            Positioned(
              right: -40,
              top: -30,
              child: _Orbit(size: 280, borderAlpha: 0.16),
            ),
            Positioned(
              left: -260,
              bottom: -280,
              child: _Orbit(size: 520, borderAlpha: 0.09),
            ),
            Positioned(
              left: -180,
              bottom: -200,
              child: _Orbit(size: 350, borderAlpha: 0.12),
            ),
            Padding(
              padding: const EdgeInsets.all(56),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'KOMUNITAS MAHASISWA UT',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.4,
                      color: Color(0xFFD4D9F3),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Belajar lebih ringan,\nbareng '),
                        TextSpan(
                          text: 'teman seperjalanan.',
                          style: const TextStyle(color: AppColors.yellow),
                        ),
                      ],
                    ),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 42,
                      height: 1.1,
                      letterSpacing: -1.7,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SizedBox(
                    width: 340,
                    child: Text(
                      'Temukan teman belajar, berbagi catatan, dan tumbuh bersama '
                      'komunitas mahasiswa Universitas Terbuka.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.8,
                        color: Color(0xFFD4DAF0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Container(
                    padding: const EdgeInsets.only(top: 20),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Color(0x3DFFFFFF)),
                      ),
                    ),
                    child: Row(
                      children: [
                        const _AvatarStack(),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Ruang aman untuk bertanya',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Diskusi, materi, dan agenda dalam satu tempat.',
                              style: TextStyle(
                                fontSize: 10,
                                color: Color(0xFFC4CBEA),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(
              left: 56,
              right: 56,
              bottom: 28,
              child: Text(
                'TEMANUT · SEJAK 2024',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                  color: Color(0xFFC4CBEA),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Orbit extends StatelessWidget {
  const _Orbit({required this.size, required this.borderAlpha});

  final double size;
  final double borderAlpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.03),
        border: Border.all(
          color: Colors.white.withValues(alpha: borderAlpha),
        ),
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack();

  static const _colors = [
    Color(0xFF8FA0F2),
    Color(0xFFFFD228),
    Color(0xFF7FC7A2),
  ];
  static const _initials = ['RA', 'NF', 'DP'];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      height: 32,
      child: Stack(
        children: [
          for (var index = 0; index < 3; index++)
            Positioned(
              left: index * 20,
              top: 0,
              child: Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: index == 1 ? AppColors.yellow : _colors[index],
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.blue, width: 2),
                ),
                child: Text(
                  _initials[index],
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: index == 1 ? AppColors.blueDeep : Colors.white,
                  ),
                ),
              ),
            ),
          Positioned(
            left: 60,
            top: 0,
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.blue, width: 2),
              ),
              child: const Text(
                '+',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.blue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Inline error banner used by the auth forms.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        border: Border.all(color: const Color(0xFFF1C8C8)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              size: 17,
              color: AppColors.danger,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Color(0xFF9B3434),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
