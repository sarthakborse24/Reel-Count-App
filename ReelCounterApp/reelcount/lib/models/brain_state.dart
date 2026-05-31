import 'package:flutter/material.dart';

/// Brain health tiers — thresholds match the Chrome extension.
enum BrainStateType { healthy, tired, fried }

class BrainState {
  final BrainStateType type;
  final String label;
  final String emoji;
  final int minCount;
  final int maxCount;
  final Color color;
  final Color glowColor;
  final String description;

  const BrainState._({
    required this.type,
    required this.label,
    required this.emoji,
    required this.minCount,
    required this.maxCount,
    required this.color,
    required this.glowColor,
    required this.description,
  });

  // ─── Tier Definitions ───────────────────────────────────────────────

  static const healthy = BrainState._(
    type: BrainStateType.healthy,
    label: 'Healthy',
    emoji: '🧠',
    minCount: 0,
    maxCount: 15,
    color: Color(0xFF10B981),
    glowColor: Color(0xFF34D399),
    description: 'Your brain is thriving! Keep it up.',
  );

  static const tired = BrainState._(
    type: BrainStateType.tired,
    label: 'Tired',
    emoji: '😴',
    minCount: 16,
    maxCount: 35,
    color: Color(0xFFF59E0B),
    glowColor: Color(0xFFFBBF24),
    description: 'Your brain is getting tired. Maybe take a break?',
  );

  static const fried = BrainState._(
    type: BrainStateType.fried,
    label: 'Fried',
    emoji: '🔥',
    minCount: 36,
    maxCount: 999999,
    color: Color(0xFFEF4444),
    glowColor: Color(0xFFF87171),
    description: 'Your brain is fried! Time to stop scrolling.',
  );

  // ─── Lookup ─────────────────────────────────────────────────────────

  static BrainState fromCount(int count) {
    if (count <= healthy.maxCount) return healthy;
    if (count <= tired.maxCount) return tired;
    return fried;
  }

  static List<BrainState> get all => [healthy, tired, fried];
}
