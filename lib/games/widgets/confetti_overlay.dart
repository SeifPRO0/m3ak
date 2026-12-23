import 'dart:math';
import 'package:flutter/material.dart';
import '../maak_games_theme.dart';

/// Calm, zero-dependency confetti overlay for celebrating correct answers.
class ConfettiOverlay extends StatefulWidget {
  final bool trigger;
  final Duration duration;

  const ConfettiOverlay({
    super.key,
    required this.trigger,
    this.duration = const Duration(milliseconds: 1400),
  });

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final rng = Random(42);
    const palette = [
      MaakGamesTheme.primary,
      MaakGamesTheme.starGold,
      MaakGamesTheme.success,
      Color(0xFF4CA6A8),
      Color(0xFFE09F5A),
    ];
    _particles = List.generate(36, (i) {
      return _Particle(
        x: rng.nextDouble(),
        speed: 0.5 + rng.nextDouble() * 0.7,
        size: 6 + rng.nextDouble() * 7,
        drift: (rng.nextDouble() - 0.5) * 0.25,
        rotation: rng.nextDouble() * pi * 2,
        color: palette[i % palette.length],
        isCircle: i.isEven,
      );
    });
  }

  @override
  void didUpdateWidget(covariant ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !oldWidget.trigger) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (!_controller.isAnimating && _controller.value == 0) {
            return const SizedBox.shrink();
          }
          if (_controller.value >= 1.0) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(
              progress: _controller.value,
              particles: _particles,
            ),
          );
        },
      ),
    );
  }
}

class _Particle {
  final double x;
  final double speed;
  final double size;
  final double drift;
  final double rotation;
  final Color color;
  final bool isCircle;

  _Particle({
    required this.x,
    required this.speed,
    required this.size,
    required this.drift,
    required this.rotation,
    required this.color,
    required this.isCircle,
  });
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_Particle> particles;

  _ConfettiPainter({required this.progress, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1.0 - (progress - 0.65).clamp(0.0, 0.35) / 0.35);
    for (final p in particles) {
      final paint = Paint()
        ..color = p.color.withAlpha((fade * 220).round())
        ..style = PaintingStyle.fill;
      final cx = (p.x + p.drift * progress) * size.width;
      final cy = (progress * p.speed * 1.15 - 0.08) * size.height;
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(p.rotation + progress * 4);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
