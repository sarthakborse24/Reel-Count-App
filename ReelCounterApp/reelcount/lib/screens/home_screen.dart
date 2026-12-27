import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/weekly_chart.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onManual;
  const HomeScreen({super.key, required this.onManual});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final stats = state.todayStats;
    final left = state.dailyLimit - stats.total;
    final color =
        left <= 0
            ? const Color(0xffff9186)
            : state.limitProgress >= .8
            ? const Color(0xffffcc76)
            : AppTheme.accentCyan;
    const heading = TextStyle(fontSize: 18, fontWeight: FontWeight.w700);
    const subtle = TextStyle(color: AppTheme.textSecondary, fontSize: 13);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 84),
        children: [
          Text(
            DateFormat('EEEE, MMMM d').format(DateTime.now()),
            style: subtle,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Today',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: "Add manually",
                onPressed: onManual,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (!state.isDetecting) ...[
            Container(
              decoration: AppTheme.accentBorderCard(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tracking is off', style: heading),
                  const SizedBox(height: 6),
                  if (!state.isAccessibilityEnabled) ...[
                    const Text(
                      'Enable Reel Counter in Accessibility. It reads screen controls and scrolls in Instagram and YouTube to show your count and block feeds at your limit. Screen content stays on your phone.',
                      style: subtle,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: state.requestAccessibilityPermission,
                      icon: const Icon(Icons.accessibility_new),
                      label: const Text('Open Accessibility'),
                    ),
                  ] else
                    const Text(
                      'Turn on a platform in Settings to start counting.',
                      style: subtle,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          Container(
            decoration: AppTheme.glassCard,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 9,
                      color:
                          state.isDetecting
                              ? AppTheme.accentCyan
                              : AppTheme.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.isDetecting ? 'Live counter' : 'Manual count',
                        style: subtle,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _limit(context, state),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: Text('Limit  ${state.dailyLimit}'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox.square(
                  dimension: 202,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CircularProgressIndicator(
                          value: state.limitProgress,
                          strokeCap: StrokeCap.round,
                          strokeWidth: 11,
                          backgroundColor: AppTheme.border,
                          color: color,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${stats.total}',
                              style: const TextStyle(
                                fontSize: 62,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -2,
                              ),
                            ),
                            const Text('videos watched', style: subtle),
                            const SizedBox(height: 10),
                            Text(
                              left > 0
                                  ? '$left left'
                                  : state.blockAtLimit && state.isDetecting
                                  ? 'Feeds paused'
                                  : 'Limit reached',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(color: AppTheme.border),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _platform(
                      Icons.camera_alt_outlined,
                      const Color(0xffff91bb),
                      'Reels',
                      stats.instagram,
                      state.trackInstagram,
                    ),
                    _platform(
                      Icons.smart_display_rounded,
                      const Color(0xffff807a),
                      'Shorts',
                      stats.youtube,
                      state.trackYouTube,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Material(
            color: AppTheme.bgCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppTheme.border),
            ),
            child: SwitchListTile(
              activeThumbColor: AppTheme.accentCyan,
              title: const Text(
                'Block at the limit',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                state.blockAtLimit
                    ? 'Pause tracked feeds until midnight.'
                    : 'Keep counting past your limit.',
                style: subtle,
              ),
              value: state.blockAtLimit,
              onChanged: state.setBlocking,
            ),
          ),
          const SizedBox(height: 24),
          const Text('Last 7 days', style: heading),
          const SizedBox(height: 18),
          WeeklyChart(stats: state.weeklyStats),
        ],
      ),
    );
  }

  Widget _platform(
    IconData icon,
    Color color,
    String name,
    int count,
    bool enabled,
  ) => Expanded(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            enabled ? name : '$name off',
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          '$count',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ],
    ),
  );

  Future<void> _limit(BuildContext context, AppState state) async {
    int value = state.dailyLimit;
    final result = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, update) => SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Daily limit',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('$value videos across both feeds'),
                        Slider(
                          min: 5,
                          max: 200,
                          divisions: 39,
                          value: value.toDouble(),
                          onChanged: (n) => update(() => value = n.round()),
                        ),
                        Wrap(
                          spacing: 8,
                          children:
                              [5, 10, 20, 50]
                                  .map(
                                    (n) => ChoiceChip(
                                      label: Text('$n'),
                                      selectedColor: AppTheme.accentCyan,
                                      checkmarkColor: AppTheme.bgPrimary,
                                      labelStyle: TextStyle(
                                        color:
                                            value == n
                                                ? AppTheme.bgPrimary
                                                : AppTheme.textPrimary,
                                      ),
                                      selected: value == n,
                                      onSelected:
                                          (_) => update(() => value = n),
                                    ),
                                  )
                                  .toList(),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, value),
                          child: const Text('Save limit'),
                        ),
                      ],
                    ),
                  ),
                ),
          ),
    );
    if (result != null) await state.setDailyLimit(result);
  }
}
