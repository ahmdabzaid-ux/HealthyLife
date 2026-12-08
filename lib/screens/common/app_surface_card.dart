import 'package:flutter/material.dart';

import '../../app/app_palette.dart';

/// The card shell shared by the nutrition, water and sleep screens: the same
/// rounded surface with a hairline border and a soft shadow. Each domain keeps
/// its own thin wrapper ([NutritionCard], [WaterCard], [SleepCard]) because the
/// border colour belongs to the domain palette.
class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    required this.borderColor,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: borderColor),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: appPalette.shadow,
          blurRadius: 18,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}
