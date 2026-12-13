import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/feed_repository.dart';

class FeedTabs extends StatelessWidget {
  const FeedTabs({
    super.key,
    required this.active,
    required this.onSelected,
    this.showOfficialNote = true,
  });

  final FeedFilter active;
  final ValueChanged<FeedFilter> onSelected;
  final bool showOfficialNote;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 2),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final filter in FeedFilter.values)
                    _Tab(
                      label: filter.label,
                      active: filter == active,
                      onTap: () => onSelected(filter),
                    ),
                ],
              ),
            ),
          ),
          if (showOfficialNote)
            const Padding(
              padding: EdgeInsets.only(left: 10, bottom: 2),
              child: Text(
                'Developer & Official selalu tampil',
                style: TextStyle(
                  fontSize: 8.5,
                  color: AppColors.mutedLight,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 58),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? AppColors.blue : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        alignment: Alignment.center,
        child: Padding(
          padding: const EdgeInsets.only(top: 13, bottom: 11),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? AppColors.blue : const Color(0xFF858A9B),
            ),
          ),
        ),
      ),
    );
  }
}
