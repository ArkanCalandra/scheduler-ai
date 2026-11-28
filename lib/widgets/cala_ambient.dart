import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Tekstur grain + partikel ambient: kaya tanpa ramai.
class CalaAmbient extends StatefulWidget {
  const CalaAmbient({super.key, this.grain = true, this.particles = true});

  final bool grain;
  final bool particles;

  @override
  State<CalaAmbient> createState() => _CalaAmbientState();
}

class _CalaAmbientState extends State<CalaAmbient> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 28),
  );

  @override
  void initState() {
    super.initState();
    if (widget.particles) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final showParticles = widget.particles && !reduceMotion;

    return IgnorePointer(
      child: Stack(
        children: [
          if (widget.grain)
            Positioned.fill(
              child: CustomPaint(painter: _GrainPainter()),
            ),
          if (widget.particles)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (_, __) => CustomPaint(
                  painter: _ParticlePainter(
                    phase: showParticles ? _controller.value : 0,
                    animate: showParticles,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  static final List<Offset> _specks = _buildSpecks();

  static List<Offset> _buildSpecks() {
    final rnd = math.Random(20240616);
    return List.generate(2600, (_) {
      return Offset(rnd.nextDouble(), rnd.nextDouble());
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.035);
    for (final p in _specks) {
      canvas.drawCircle(Offset(p.dx * size.width, p.dy * size.height), 0.5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GrainPainter oldDelegate) => false;
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({required this.phase, required this.animate});

  final double phase;
  final bool animate;

  static final List<_Particle> _particles = _buildParticles();

  static List<_Particle> _buildParticles() {
    final rnd = math.Random(8811);
    return List.generate(26, (i) {
      return _Particle(
        x: rnd.nextDouble(),
        radius: 0.6 + rnd.nextDouble() * 1.5,
        speed: 0.25 + rnd.nextDouble() * 0.75,
        drift: (rnd.nextDouble() - 0.5) * 0.12,
        alpha: 0.05 + rnd.nextDouble() * 0.09,
        offset: rnd.nextDouble(),
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _particles) {
      final t = animate ? (phase * p.speed + p.offset) % 1.0 : p.offset;
      final y = (1.05 - t * 1.1) * size.height;
      final x = (p.x + math.sin(t * math.pi * 2 + p.offset * 6.28) * p.drift) * size.width;
      final paint = Paint()..color = Colors.white.withValues(alpha: p.alpha);
      canvas.drawCircle(Offset(x, y), p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) {
    return oldDelegate.phase != phase || oldDelegate.animate != animate;
  }
}

class _Particle {
  _Particle({
    required this.x,
    required this.radius,
    required this.speed,
    required this.drift,
    required this.alpha,
    required this.offset,
  });

  final double x;
  final double radius;
  final double speed;
  final double drift;
  final double alpha;
  final double offset;
}
