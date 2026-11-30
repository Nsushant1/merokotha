import 'package:flutter/material.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';

/// Floating circular/rounded button used on map overlays.
/// 44px target with ripple, keyboard focus and screen-reader label.
class MkMapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;
  final double size;
  final String? tooltip;

  const MkMapButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.iconColor,
    this.size = 44,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: AppColors.border, width: 1),
            boxShadow: AppSizes.shadowCard,
          ),
          child: Icon(icon, size: 20, color: iconColor ?? AppColors.grey900),
        ),
      ),
    );
    return Semantics(
      button: true,
      label: tooltip,
      child: tooltip == null
          ? button
          : Tooltip(message: tooltip!, child: button),
    );
  }
}
