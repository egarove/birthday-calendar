import 'package:flutter/material.dart';
import 'package:birthday_calendar/theme/app_theme.dart';

class CelebrationBunting extends StatelessWidget {
  const CelebrationBunting({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      height: 52,
      child: CustomPaint(painter: _BuntingPainter()),
    );
  }
}

class CircularBackButton extends StatelessWidget {
  const CircularBackButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: IconButton(
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        padding: EdgeInsets.zero,
        tooltip: 'Volver',
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_back_ios_new, size: 15),
      ),
    );
  }
}

class _BuntingPainter extends CustomPainter {
  static const _colors = [
    AppTheme.softRedColor,
    AppTheme.softMintColor,
    AppTheme.softPurpleColor,
    Color(0xFFFFE6A6),
    AppTheme.softBlueColor,
    AppTheme.softPeachColor,
  ];

  const _BuntingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0) return;

    // Dibuja los banderines sobre una cuerda curva en la parte superior.
    final rope = Paint()
      ..color = AppTheme.borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final ropePath = Path()
      ..moveTo(0, 5)
      ..quadraticBezierTo(size.width / 2, 22, size.width, 5);
    canvas.drawPath(ropePath, rope);

    final flagWidth = size.width / 8;
    final spacing = (size.width - flagWidth) / (_colors.length - 1);
    for (var index = 0; index < _colors.length; index++) {
      final left = spacing * index;
      final progress = (left + flagWidth / 2) / size.width;
      final top = 5 + 17 * 2 * progress * (1 - progress);
      final flag = Path()
        ..moveTo(left, top)
        ..lineTo(left + flagWidth, top + 2)
        ..lineTo(left + flagWidth / 2, top + 31)
        ..close();
      canvas.drawPath(
        flag,
        Paint()
          ..color = _colors[index]
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(ropePath, rope);
  }

  @override
  bool shouldRepaint(covariant _BuntingPainter oldDelegate) => false;
}
