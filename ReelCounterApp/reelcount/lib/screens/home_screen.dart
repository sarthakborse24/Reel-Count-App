import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/accessibility_status_card.dart';
import '../widgets/brain_visualizer.dart';
import '../widgets/limit_progress_bar.dart';
import '../widgets/platform_card.dart';
import '../widgets/weekly_chart.dart';

/// Main dashboard — "Stats" tab matching the extension popup.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // App bar
            SliverAppBar(
              floating: true,
              pinned: false,
              backgroundColor: AppTheme.bgPrimary,
              title: Row(
                children: [
                  const Text('🧠 ', style: TextStyle(fontSize: 22)),
                  ShaderMask(
                    shaderCallback: (bounds) =>
                        AppTheme.accentGradient.createShader(bounds),
                    child: Text(
                      'Reel Counter',
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                // Brain state badge
                Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: state.brainState.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: state.brainState.color.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.brainState.emoji,
                          style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 4),
                      Text(
                        state.brainState.label,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: state.brainState.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Content
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Accessibility status
                  AccessibilityStatusCard(
                    isEnabled: state.isAccessibilityEnabled,
                    isDetecting: state.isDetecting,
                    onRequestPermission: () {
                      state.requestAccessibilityPermission();
                    },
                  ),
                  const SizedBox(height: 20),

                  // Main stats card
                  _buildMainStatsCard(context, state),
                  const SizedBox(height: 20),

                  // Weekly chart
                  _buildWeeklySection(state),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMainStatsCard(BuildContext context, AppState state) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.gradientCard,
      child: Column(
        children: [
          // Brain visualizer + count
          Row(
            children: [
              // Count info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${state.todayStats.total}',
                      style: GoogleFonts.inter(
                        fontSize: 64,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.textPrimary,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'reels today',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Brain state description
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: state.brainState.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        state.brainState.description,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: state.brainState.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Brain visualizer
              BrainVisualizer(
                brainState: state.brainState,
                count: state.todayStats.total,
                size: 90,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Limit progress bar
          LimitProgressBar(
            current: state.todayStats.total,
            limit: state.dailyLimit,
            brainState: state.brainState,
          ),
          const SizedBox(height: 20),

          // Platform breakdown
          Row(
            children: [
              Expanded(
                child: PlatformCard.youtube(
                    count: state.todayStats.youtube),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PlatformCard.instagram(
                    count: state.todayStats.instagram),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklySection(AppState state) {
    final weeklyTotal = state.weeklyStats.fold<int>(
        0, (sum, s) => sum + ((s['total'] as int?) ?? 0));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.glassCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'This Week',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                '$weeklyTotal total',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          WeeklyChart(stats: state.weeklyStats),
        ],
      ),
    );
  }
}
