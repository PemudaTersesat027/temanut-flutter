import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Web-parity greeting block above the composer.
class WelcomeLine extends StatelessWidget {
  const WelcomeLine({super.key, required this.name, this.compact = false});

  final String name;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final displayName = name.trim().isEmpty ? 'Pengguna' : name.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'BERANDA TEMANUT',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: AppColors.mutedLight,
                  ),
                ),
                const SizedBox(height: 5),
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Ruangmu, '),
                      TextSpan(
                        text: '$displayName.',
                        style: const TextStyle(color: AppColors.blue),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 25 : 29,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Apa yang ingin kamu bagikan hari ini?',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            '✳',
            style: TextStyle(
              fontSize: 27,
              height: 1,
              color: AppColors.yellowInk,
            ),
          ),
        ],
      ),
    );
  }
}
