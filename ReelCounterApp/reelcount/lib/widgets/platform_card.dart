import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Compact card showing platform icon, count, and name.
class PlatformCard extends StatelessWidget {
  final String icon;
  final int count;
  final String name;
  final Color accentColor;

  const PlatformCard({
    super.key,
    required this.icon,
    required this.count,
    required this.name,
    required this.accentColor,
  });

  /// YouTube Shorts card
  factory PlatformCard.youtube({Key? key, required int count}) => PlatformCard(
        key: key,
        icon: '▶️',
        count: count,
        name: 'YT Shorts',
        accentColor: const Color(0xFFFF0000),
      );

  /// Instagram Reels card
  factory PlatformCard.instagram({Key? key, required int count}) =>
      PlatformCard(
        key: key,
        icon: '📸',
        count: count,
        name: 'IG Reels',
        accentColor: const Color(0xFFE1306C),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(icon, style: const TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(height: 10),
          // Count
          Text(
            '$count',
            style: GoogleFonts.inter(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          // Name
          Text(
            name,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
