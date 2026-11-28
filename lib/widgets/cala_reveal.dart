import 'package:flutter/material.dart';
import '../theme/cala_tokens.dart';

/// Reveal-on-scroll: geser 20px, 0.6s, slow-in fast-out, tanpa bounce.
/// Elemen yang belum terlihat tetap opacity 0 (animation-fill-mode: both).
class CalaReveal extends StatefulWidget {
  const CalaReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = CalaTokens.revealOffset,
  });

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<CalaReveal> createState() => _CalaRevealState();
}

class _CalaRevealState extends State<CalaReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: CalaTokens.duration,
  );

  ScrollPosition? _position;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryReveal());
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() => _tryReveal();

  void _tryReveal() {
    if (_started || !mounted) return;

    final box = context.findRenderObject() as RenderBox?;
    final media = MediaQuery.maybeOf(context);
    if (box == null || !box.hasSize || media == null) return;

    final top = box.localToGlobal(Offset.zero).dy;
    final isVisible = top < media.size.height * 0.92 && top + box.size.height > 0;

    if (!isVisible) {
      _attachScrollListener();
      return;
    }

    _started = true;
    _position?.removeListener(_onScroll);
    _position = null;

    if (media.disableAnimations) {
      _controller.value = 1;
      return;
    }

    if (widget.delay > Duration.zero) {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    } else {
      _controller.forward();
    }
  }

  void _attachScrollListener() {
    if (_position != null) return;
    final position = Scrollable.maybeOf(context)?.position;
    if (position == null) return;
    _position = position;
    position.addListener(_onScroll);
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _controller, curve: CalaTokens.curve);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        final t = curved.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.offset * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
