import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_theme.dart';

enum AppButtonVariant { primary, secondary, outline, danger, ghost }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool fullWidth;
  final Widget? icon;
  final double height;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = true,
    this.icon,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onPressed != null && !isLoading;

    Color fgColor;
    switch (variant) {
      case AppButtonVariant.primary:
      case AppButtonVariant.danger:
        fgColor = isEnabled ? Colors.white : Colors.white54;
        break;
      case AppButtonVariant.secondary:
      case AppButtonVariant.ghost:
        fgColor = isEnabled ? AppColors.textPrimary : AppColors.textMuted;
        break;
      case AppButtonVariant.outline:
        fgColor = isEnabled ? AppColors.primary : AppColors.primary.withValues(alpha: 0.4);
        break;
    }

    final child = isLoading
        ? SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: fgColor,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[icon!, const SizedBox(width: 8)],
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: fgColor,
                ),
              ),
            ],
          );

    final VoidCallback? handleTap = isEnabled
        ? () {
            HapticFeedback.lightImpact();
            onPressed!();
          }
        : null;

    final buttonStyle = switch (variant) {
      AppButtonVariant.primary => ElevatedButton.styleFrom(
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.35),
          disabledForegroundColor: Colors.white70,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: Size(fullWidth ? double.infinity : 0, height),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 0,
        ),
      AppButtonVariant.danger => ElevatedButton.styleFrom(
          disabledBackgroundColor: AppColors.error.withValues(alpha: 0.35),
          disabledForegroundColor: Colors.white70,
          backgroundColor: AppColors.error,
          foregroundColor: Colors.white,
          minimumSize: Size(fullWidth ? double.infinity : 0, height),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 0,
        ),
      AppButtonVariant.secondary => ElevatedButton.styleFrom(
          disabledBackgroundColor: AppColors.surfaceElevated,
          disabledForegroundColor: AppColors.textMuted,
          backgroundColor: AppColors.border,
          foregroundColor: AppColors.textPrimary,
          minimumSize: Size(fullWidth ? double.infinity : 0, height),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 0,
        ),
      AppButtonVariant.outline => OutlinedButton.styleFrom(
          disabledForegroundColor: AppColors.primary.withValues(alpha: 0.4),
          foregroundColor: AppColors.primary,
          minimumSize: Size(fullWidth ? double.infinity : 0, height),
          side: BorderSide(
              color: isEnabled ? AppColors.border : AppColors.border.withValues(alpha: 0.5),
              width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
      AppButtonVariant.ghost => TextButton.styleFrom(
          disabledForegroundColor: AppColors.textMuted,
          foregroundColor: AppColors.textPrimary,
          minimumSize: Size(fullWidth ? double.infinity : 0, height),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          backgroundColor: Colors.transparent,
        ),
    };

    if (variant == AppButtonVariant.outline) {
      return OutlinedButton(
        style: buttonStyle,
        onPressed: handleTap,
        child: child,
      );
    } else if (variant == AppButtonVariant.ghost) {
      return TextButton(
        style: buttonStyle,
        onPressed: handleTap,
        child: child,
      );
    } else {
      return ElevatedButton(
        style: buttonStyle,
        onPressed: handleTap,
        child: child,
      );
    }
  }
}
