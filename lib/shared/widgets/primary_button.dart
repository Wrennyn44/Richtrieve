import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_text_styles.dart';
import 'buttons/press_scale.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isSuccess = false,
    this.successText,
    this.height = AppDimensions.buttonHeight,
  });

  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool isSuccess;
  final String? successText;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null && !isLoading && !isSuccess;
    return SizedBox(
      height: height,
      child: PressScale(
        enabled: isEnabled,
        child: SizedBox.expand(
          child: ElevatedButton(
            onPressed: isEnabled ? onPressed : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: isSuccess ? AppColors.found : AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: isSuccess
                  ? AppColors.found
                  : AppColors.primary,
              disabledForegroundColor: Colors.white,
              elevation: 0,
            ),
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isSuccess)
                        const Icon(Icons.check_circle_rounded, size: 20)
                      else if (icon != null) ...[
                        Icon(icon, size: 20),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          isSuccess ? (successText ?? text) : text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.button,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
