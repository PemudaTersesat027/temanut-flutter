import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

void showAppSnack(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
              size: 18,
              color: isError ? const Color(0xFFFFB4B4) : AppColors.yellow,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        duration: Duration(seconds: isError ? 4 : 3),
      ),
    );
}

void showComingSoon(BuildContext context, String feature) {
  showAppSnack(context, '$feature segera hadir di fase berikutnya.');
}
