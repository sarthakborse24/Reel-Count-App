import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Floating counter overlay that appears on top of Instagram/YouTube
/// when the user is watching reels/shorts.
///
/// This widget runs in the accessibility overlay process and polls
/// SharedPreferences for the latest count.
class FloatingCounterOverlay extends StatefulWidget {
  const FloatingCounterOverlay({super.key});

  @override
  State<FloatingCounterOverlay> createState() => _FloatingCounterOverlayState();
}

class _FloatingCounterOverlayState extends State<FloatingCounterOverlay>
    with SingleTickerProviderStateMixin {
  int _count = 0;
  String _platform = '';
  String _emoji = '🧠';
  Color _stateColor = const Color(0xFF10B981);
  Timer? _pollTimer;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // For pop animation on count change
  int _lastCount = -1;
  bool _showPop = false;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _loadCount();
    // Poll SharedPreferences every 500ms for updated count
    _pollTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _loadCount();
    });
  }

  Future<void> _loadCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload(); // Force re-read from disk
      final count = prefs.getInt('overlay_reel_count') ?? 0;
      final platform = prefs.getString('overlay_platform') ?? '';
      final emoji = prefs.getString('overlay_brain_emoji') ?? '🧠';
      final colorVal = prefs.getInt('overlay_brain_color') ?? 0xFF10B981;

      if (mounted) {
        setState(() {
          _count = count;
          _platform = platform;
          _emoji = emoji;
          _stateColor = Color(colorVal);

          // Trigger pop animation when count changes
          if (_lastCount >= 0 && count != _lastCount) {
            _showPop = true;
            Future.delayed(const Duration(milliseconds: 400), () {
              if (mounted) setState(() => _showPop = false);
            });
          }
          _lastCount = count;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platformIcon = _platform == 'youtube' ? '▶️' : '📸';

    return Material(
      color: Colors.transparent,
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.only(top: 48, right: 12),
          child: AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _showPop ? 1.2 : _pulseAnimation.value,
                child: child,
              );
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xE60A0A1A), // ~90% opacity dark bg
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _stateColor.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _stateColor.withValues(alpha: 0.3),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                  const BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Brain emoji
                  Text(_emoji, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  // Counter
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) {
                      return ScaleTransition(scale: anim, child: child);
                    },
                    child: Text(
                      '$_count',
                      key: ValueKey<int>(_count),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _stateColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Platform indicator
                  Text(
                    platformIcon,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Simple AnimatedBuilder that works with any Listenable.
class AnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext, Widget?) builder;
  final Widget? child;

  const AnimatedBuilder({
    super.key,
    required Animation<double> animation,
    required this.builder,
    this.child,
  }) : super(listenable: animation);

  @override
  Widget build(BuildContext context) => builder(context, child);
}
