import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Vector brand mark matching the SANAD (سند) caring heart + wheelchair emblem.
class SanadLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool showTagline;
  final Color textColor;

  const SanadLogo({
    super.key,
    this.size = 96,
    this.showText = true,
    this.showTagline = false,
    this.textColor = AppColors.primaryDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _SanadEmblemPainter(),
          ),
        ),
        if (showText) ...[
          SizedBox(height: size * 0.08),
          Text(
            'سند',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: (size * 0.36).clamp(20, 44),
              fontWeight: FontWeight.w900,
              color: textColor,
              height: 1.05,
            ),
          ),
          Text(
            'SANAD',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: (size * 0.14).clamp(10, 18),
              fontWeight: FontWeight.w700,
              letterSpacing: 2.2,
              color: textColor.withAlpha(205),
              height: 1.1,
            ),
          ),
        ],
        if (showTagline) ...[
          SizedBox(height: size * 0.14),
          Text(
            'معاً لحياة أسهل\nوأكثر استقلالية',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: (size * 0.16).clamp(13, 18),
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

class _SanadEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft outer heart glow
    final glowPaint = Paint()
      ..color = AppColors.purpleSoft.withAlpha(180)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.5, h * 0.48), w * 0.44, glowPaint);

    // Left caring navy arc (heart left curve)
    final navyPaint = Paint()
      ..color = AppColors.primaryDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.115
      ..strokeCap = StrokeCap.round;

    final leftArc = Path()
      ..moveTo(w * 0.48, h * 0.84)
      ..cubicTo(
        w * 0.10, h * 0.64,
        w * 0.08, h * 0.22,
        w * 0.36, h * 0.24,
      );
    canvas.drawPath(leftArc, navyPaint);

    // Right caring purple arc (heart right curve)
    final purplePaint = Paint()
      ..color = const Color(0xFF7B61C9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.105
      ..strokeCap = StrokeCap.round;

    final rightArc = Path()
      ..moveTo(w * 0.52, h * 0.84)
      ..cubicTo(
        w * 0.86, h * 0.66,
        w * 0.88, h * 0.25,
        w * 0.63, h * 0.26,
      );
    canvas.drawPath(rightArc, purplePaint);

    // Head on top left (navy)
    canvas.drawCircle(
      Offset(w * 0.42, h * 0.19),
      w * 0.085,
      Paint()..color = AppColors.primaryDark,
    );

    // Head on top right (purple)
    canvas.drawCircle(
      Offset(w * 0.62, h * 0.29),
      w * 0.068,
      Paint()..color = const Color(0xFF7B61C9),
    );

    // Small inner wheelchair icon (stylized white-backed badge)
    final wheelCenter = Offset(w * 0.52, h * 0.58);
    final innerCirclePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(wheelCenter, w * 0.175, innerCirclePaint);

    final wheelPaint = Paint()
      ..color = AppColors.primaryDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.036
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(
      Offset(w * 0.49, h * 0.61),
      w * 0.09,
      wheelPaint,
    );
    final chairPath = Path()
      ..moveTo(w * 0.51, h * 0.46)
      ..lineTo(w * 0.51, h * 0.57)
      ..lineTo(w * 0.61, h * 0.57)
      ..lineTo(w * 0.64, h * 0.67);
    canvas.drawPath(chairPath, wheelPaint);
    canvas.drawCircle(
      Offset(w * 0.52, h * 0.42),
      w * 0.038,
      Paint()..color = AppColors.primaryDark,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
