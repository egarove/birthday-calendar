import 'package:flutter/material.dart';
import 'package:birthday_calendar/theme/app_theme.dart';

class CelebrationButton extends StatelessWidget {
  const CelebrationButton({
    required this.onPressed,
    required this.child,
    this.height = 58,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bottomColor = onPressed == null
        ? AppTheme.borderColor
        : AppTheme.buttonShadowColor;

    return SizedBox(
      width: double.infinity,
      height: height,
      child: Stack(
        children: [
          // La capa inferior forma el borde elevado que aparece bajo el botón.
          Positioned.fill(
            top: 4,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: bottomColor,
                shape: const StadiumBorder(),
              ),
            ),
          ),
          Positioned.fill(
            bottom: 4,
            child: ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                disabledBackgroundColor: AppTheme.mutedButtonColor,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                shape: const StadiumBorder(),
              ),
              child: child,
            ),
          ),
          if (onPressed != null) ...[
            Positioned(
              left: 27,
              top: 11,
              child: _dot(AppTheme.accentYellowColor, 9),
            ),
            Positioned(
              left: 51,
              bottom: 14,
              child: _dot(AppTheme.softMintColor, 6),
            ),
            Positioned(
              right: 28,
              top: 10,
              child: _dot(AppTheme.softPurpleColor, 8),
            ),
            Positioned(
              right: 52,
              bottom: 13,
              child: _dot(AppTheme.accentYellowColor, 6),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dot(Color color, double size) {
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
