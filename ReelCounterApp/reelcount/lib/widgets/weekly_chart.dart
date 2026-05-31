import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Weekly bar chart showing last 7 days of reel counts.
class WeeklyChart extends StatelessWidget {
  final List<Map<String, dynamic>> stats;

  const WeeklyChart({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    if (stats.isEmpty) {
      return const SizedBox(
        height: 160,
        child: Center(
          child: Text(
            'No data yet',
            style: TextStyle(color: AppTheme.textMuted),
          ),
        ),
      );
    }

    final maxVal = stats
        .map((s) => (s['total'] as int?) ?? 0)
        .fold<int>(0, (a, b) => max(a, b));
    final maxY = max(maxVal + 5, 10).toDouble();

    return SizedBox(
      height: 160,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (value) => FlLine(
              color: AppTheme.border,
              strokeWidth: 0.5,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            show: true,
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= stats.length) {
                    return const SizedBox.shrink();
                  }
                  final label = stats[idx]['dayLabel'] as String? ?? '';
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: idx == stats.length - 1
                            ? AppTheme.accentPurple
                            : AppTheme.textMuted,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: stats.asMap().entries.map((entry) {
            final idx = entry.key;
            final data = entry.value;
            final total = (data['total'] as int?) ?? 0;
            final isToday = idx == stats.length - 1;

            return BarChartGroupData(
              x: idx,
              barRods: [
                BarChartRodData(
                  toY: total.toDouble(),
                  width: 20,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  gradient: isToday
                      ? AppTheme.accentGradient
                      : LinearGradient(
                          colors: [
                            AppTheme.accentPurple.withValues(alpha: 0.4),
                            AppTheme.accentCyan.withValues(alpha: 0.4),
                          ],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY,
                    color: AppTheme.bgCard,
                  ),
                ),
              ],
            );
          }).toList(),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppTheme.bgSecondary,
              tooltipRoundedRadius: 8,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final data = stats[group.x.toInt()];
                return BarTooltipItem(
                  '${data['total']} reels',
                  GoogleFonts.inter(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ),
        ),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      ),
    );
  }
}
