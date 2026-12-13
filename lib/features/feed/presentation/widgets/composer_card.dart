import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_snack.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/application/auth_controller.dart';
import '../../application/feed_controller.dart';
import 'post_composer_sheet.dart';

/// Opens the composer and prepends the created post to the home feed.
Future<void> openFeedComposer(
  BuildContext context,
  WidgetRef ref, {
  String category = 'Umum',
  bool photo = false,
}) async {
  final post = await showPostComposer(
    context,
    initialCategory: category,
    startWithPhoto: photo,
  );

  if (post == null) return;

  ref.read(feedControllerProvider.notifier).prependPost(post);
  if (context.mounted) {
    showAppSnack(context, 'Postingan dipublikasikan');
  }
}

class ComposerCard extends ConsumerWidget {
  const ComposerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.name.trim().isNotEmpty == true ? user!.name : 'Pengguna';

    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UserAvatar(imageUrl: user?.avatarUrl, name: name, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Material(
                  color: const Color(0xFFF9F9FB),
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => openFeedComposer(context, ref),
                    child: Container(
                      height: 42,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFEBECF1)),
                      ),
                      child: const Text(
                        'Bagikan sesuatu dengan komunitas...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF888D9D),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF0F0F4)),
          SizedBox(
            height: 46,
            child: Row(
              children: [
                _ComposerTool(
                  icon: Icons.image_outlined,
                  label: 'Foto/Video',
                  iconBackground: const Color(0xFFEAF5ED),
                  iconColor: const Color(0xFF518660),
                  onTap: () => openFeedComposer(context, ref, photo: true),
                ),
                _ComposerTool(
                  icon: Icons.description_outlined,
                  label: 'Dokumen',
                  iconBackground: const Color(0xFFFFF2E8),
                  iconColor: const Color(0xFFBD7954),
                  onTap: () => openFeedComposer(context, ref),
                ),
                _ComposerTool(
                  icon: Icons.bar_chart_rounded,
                  label: 'Polling',
                  iconBackground: const Color(0xFFEDF0FF),
                  iconColor: AppColors.blue,
                  onTap: () => openFeedComposer(context, ref),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => openFeedComposer(context, ref),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.blue,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 38),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Buat postingan'),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, size: 15),
                    ],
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

class _ComposerTool extends StatelessWidget {
  const _ComposerTool({
    required this.icon,
    required this.label,
    required this.iconBackground,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color iconBackground;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 21,
              height: 21,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icon, size: 13, color: iconColor),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF747A8D),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
