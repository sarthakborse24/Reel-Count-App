import 'package:flutter/material.dart';
import '../models/brain_state.dart';

/// Animated brain emoji with glowing aura that changes based on brain state.
class BrainVisualizer extends StatefulWidget {
  final BrainState brainState;
  final int count;
  final double size;

  const BrainVisualizer({
    super.key,
    required this.brainState,
    required this.count,
    this.size = 120,
  });

  @override
  State<BrainVisualizer> createState() => _BrainVisualizerState();
}

class _BrainVisualizerState extends State<BrainVisualizer>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _glowController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 0.4, end: 0.8).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseAnimation, _glowAnimation]),
      builder: (context, child) {
        return SizedBox(
          width: widget.size * 1.5,
          height: widget.size * 1.5,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer glow ring
              Container(
                width: widget.size * 1.3,
                height: widget.size * 1.3,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: widget.brainState.glowColor
                          .withValues(alpha: _glowAnimation.value * 0.3),
                      blurRadius: 40,
                      spreadRadius: 10,
                    ),
                    BoxShadow(
                      color: widget.brainState.color
                          .withValues(alpha: _glowAnimation.value * 0.15),
                      blurRadius: 80,
                      spreadRadius: 20,
                    ),
                  ],
                ),
              ),
              // Inner glow circle
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      widget.brainState.color.withValues(alpha: 0.15),
                      widget.brainState.color.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
              // Brain emoji
              Transform.scale(
                scale: _pulseAnimation.value,
                child: Text(
                  widget.brainState.emoji,
                  style: TextStyle(
                    fontSize: widget.size * 0.55,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}


