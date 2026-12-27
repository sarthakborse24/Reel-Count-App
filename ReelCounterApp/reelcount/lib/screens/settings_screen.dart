import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme/app_theme.dart';

/// Settings tab — daily limit, tracking toggles, accessibility, reset, sign-out.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              floating: true,
              backgroundColor: AppTheme.bgPrimary,
              title: Text(
                'Settings',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Accessibility Service
                  _buildSection('Reel Tracking', [
                    _buildAccessibilityTile(context, state),
                  ]),
                  const SizedBox(height: 16),

                  // Limits
                  _buildSection('Limits', [
                    _buildDailyLimitTile(context, state),
                    SwitchListTile(
                      title: const Text('Block at the limit'),
                      subtitle: const Text('Pause both feeds until midnight.'),
                      value: state.blockAtLimit,
                      onChanged: state.setBlocking,
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // Platforms
                  _buildSection('Platforms', [
                    _buildToggleTile(
                      icon: '▶️',
                      title: 'Track YouTube',
                      subtitle: 'Count YouTube Shorts',
                      value: state.trackYouTube,
                      onChanged: (v) => state.setTrackYouTube(v),
                    ),
                    _buildToggleTile(
                      icon: '📸',
                      title: 'Track Instagram',
                      subtitle: 'Count Instagram Reels',
                      value: state.trackInstagram,
                      onChanged: (v) => state.setTrackInstagram(v),
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // Account
                  _buildSection('Account', [
                    _buildInfoTile(
                      icon: '👤',
                      title: state.uid == null ? 'This phone' : state.username,
                      subtitle:
                          state.uid == null
                              ? 'Offline'
                              : state.email ?? 'Anonymous',
                    ),
                    if (state.uid != null)
                      _buildInfoTile(
                        icon: '🔑',
                        title: 'Friend Code',
                        subtitle: state.friendCode ?? 'Not set',
                      ),
                  ]),
                  const SizedBox(height: 24),

                  // Actions
                  _buildResetButton(context, state),
                  const SizedBox(height: 12),
                  _buildSignOutButton(context, state),
                  const SizedBox(height: 24),

                  // Footer
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'Reel Counter v1.0',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Stay mindful 🌱',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Material(
          color: AppTheme.bgCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppTheme.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children:
                children.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final child = entry.value;
                  return Column(
                    children: [
                      child,
                      if (idx < children.length - 1)
                        const Divider(
                          height: 1,
                          color: AppTheme.border,
                          indent: 16,
                          endIndent: 16,
                        ),
                    ],
                  );
                }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildAccessibilityTile(BuildContext context, AppState state) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color:
              state.isAccessibilityEnabled
                  ? AppTheme.success.withValues(alpha: 0.15)
                  : AppTheme.danger.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            state.isAccessibilityEnabled ? '🛡️' : '🔒',
            style: const TextStyle(fontSize: 20),
          ),
        ),
      ),
      title: Text(
        'Accessibility Service',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        state.isAccessibilityEnabled
            ? state.isDetecting
                ? 'Active — counting reels'
                : 'Choose a platform below'
            : 'Tap to enable auto-tracking',
        style: TextStyle(
          fontSize: 12,
          color:
              state.isAccessibilityEnabled
                  ? AppTheme.success
                  : AppTheme.textMuted,
        ),
      ),
      trailing:
          state.isAccessibilityEnabled
              ? Icon(
                Icons.check_circle_rounded,
                color: AppTheme.success,
                size: 24,
              )
              : const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppTheme.textMuted,
                size: 16,
              ),
      onTap:
          state.isAccessibilityEnabled
              ? null
              : () => state.requestAccessibilityPermission(),
    );
  }

  Widget _buildDailyLimitTile(BuildContext context, AppState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.accentPurple.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text('🎯', style: TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Limit',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  'Reels + Shorts per day',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          // Stepper
          Container(
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StepperButton(
                  icon: Icons.remove_rounded,
                  onPressed:
                      state.dailyLimit > 5
                          ? () => state.setDailyLimit(state.dailyLimit - 5)
                          : null,
                ),
                Container(
                  width: 44,
                  alignment: Alignment.center,
                  child: Text(
                    '${state.dailyLimit}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                _StepperButton(
                  icon: Icons.add_rounded,
                  onPressed:
                      state.dailyLimit < 200
                          ? () => state.setDailyLimit(state.dailyLimit + 5)
                          : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleTile({
    required String icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 20))),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
      ),
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }

  Widget _buildInfoTile({
    required String icon,
    required String title,
    required String subtitle,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 20))),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
      ),
    );
  }

  Widget _buildResetButton(BuildContext context, AppState state) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: () {
          showDialog(
            context: context,
            builder:
                (ctx) => AlertDialog(
                  title: const Text('Reset Today\'s Count?'),
                  content: const Text(
                    'This will reset your count to 0 for today.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        state.resetToday();
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Count reset! 🔄')),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.danger,
                      ),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
          );
        },
        icon: const Text('🔄', style: TextStyle(fontSize: 18)),
        label: Text(
          "Reset Today's Count",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildSignOutButton(BuildContext context, AppState state) {
    if (!state.isSignedIn) return const SizedBox.shrink();

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: () {
          showDialog(
            context: context,
            builder:
                (ctx) => AlertDialog(
                  title: const Text('Sign Out?'),
                  content: const Text(
                    'Your local data will be preserved but cloud sync will stop.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        state.signOut();
                        Navigator.pop(ctx);
                      },
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
          );
        },
        icon: const Icon(Icons.logout_rounded, size: 20),
        label: Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: AppTheme.danger.withValues(alpha: 0.5)),
          foregroundColor: AppTheme.danger,
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _StepperButton({required this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 20,
          color: onPressed != null ? AppTheme.textPrimary : AppTheme.textMuted,
        ),
      ),
    );
  }
}
