import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// The TemanUT logo, cropped to its artwork.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40, this.radius = 12});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(radius),
          topRight: Radius.circular(radius),
          bottomRight: Radius.circular(radius),
          bottomLeft: Radius.circular(radius * 0.34),
        ),
        border: Border.all(color: AppColors.line),
        boxShadow: AppColors.softShadow,
      ),
      child: Image.asset('assets/logo.png', fit: BoxFit.contain),
    );
  }
}

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.fontSize = 20});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Teman'),
          TextSpan(
            text: 'UT',
            style: TextStyle(
              color: AppColors.yellowInk,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
      style: TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: AppColors.blue,
      ),
    );
  }
}

class BrandRow extends StatelessWidget {
  const BrandRow({super.key, this.markSize = 38, this.fontSize = 20});

  final double markSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: markSize, radius: markSize * 0.32),
        const SizedBox(width: 10),
        BrandWordmark(fontSize: fontSize),
      ],
    );
  }
}
