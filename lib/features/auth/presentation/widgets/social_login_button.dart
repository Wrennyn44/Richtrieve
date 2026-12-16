import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/buttons/press_scale.dart';

class SocialLoginButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Widget? iconWidget;
  final VoidCallback? onPressed;

  const SocialLoginButton({
    super.key,
    required this.text,
    this.icon,
    this.iconWidget,
    required this.onPressed,
  }) : assert(
         icon != null || iconWidget != null,
         'Either icon or iconWidget must be provided',
       );

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.buttonRadius),
          ),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget ?? Icon(icon, color: AppColors.textPrimary, size: 20),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Official 4-color Google "G" vector logo.
class GoogleLogo extends StatelessWidget {
  final double size;

  const GoogleLogo({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final strokeWidth = size.width * 0.21;
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    const deg = math.pi / 180;

    // Red top arc (-142 deg to -35 deg)
    canvas.drawArc(
      rect,
      -142 * deg,
      107 * deg,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );

    // Yellow left-bottom arc (-215 deg to -142 deg)
    canvas.drawArc(
      rect,
      -215 * deg,
      73 * deg,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );

    // Green bottom arc (52 deg to 145 deg)
    canvas.drawArc(
      rect,
      52 * deg,
      93 * deg,
      false,
      arcPaint(const Color(0xFF34A853)),
    );

    // Blue right-bottom arc (-5 deg to 52 deg)
    canvas.drawArc(
      rect,
      -5 * deg,
      57 * deg,
      false,
      arcPaint(const Color(0xFF4285F4)),
    );

    // Blue horizontal crossbar of the "G"
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final barHeight = strokeWidth * 0.92;
    final barTop = center.dy - barHeight / 2;
    canvas.drawRect(
      Rect.fromLTRB(
        center.dx,
        barTop,
        size.width - strokeWidth * 0.08,
        barTop + barHeight,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
