import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

/// Rounded surface card hosting ListTile-based rows. Built on [Material] so
/// tile ink splashes and selection states stay visible — a colored
/// Container/DecoratedBox between a ListTile and its Material ancestor hides
/// those effects (and trips a framework assertion in debug builds/tests).
class TileCard extends StatelessWidget {
  const TileCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
