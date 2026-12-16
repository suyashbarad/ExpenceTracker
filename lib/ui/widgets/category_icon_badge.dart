import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

class CategoryIconBadge extends StatelessWidget {
  final int iconCode;
  final int colorValue;
  final double size;

  const CategoryIconBadge({
    super.key,
    required this.iconCode,
    required this.colorValue,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(colorValue);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        AppIcons.fromCode(iconCode),
        color: color,
        size: size * 0.52,
      ),
    );
  }
}
