import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/app_state.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/friend_tile.dart';

/// Friends tab — profile card, add friend, leaderboard.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _friendCodeController = TextEditingController();
  List<UserProfile> _friendProfiles = [];
  bool _isLoading = false;
  bool _isAdding = false;

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  @override
  void dispose() {
    _friendCodeController.dispose();
    super.dispose();
  }

  Future<void> _loadFriends() async {
    final appState = context.read<AppState>();
    if (appState.uid == null || appState.friendCodes.isEmpty) return;

    setState(() => _isLoading = true);
    _friendProfiles = await SupabaseService.getFriendProfiles(
      appState.friendCodes,
    );
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _addFriend() async {
    final code = _friendCodeController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    setState(() => _isAdding = true);
    final appState = context.read<AppState>();
    final success = await appState.addFriend(code);

    if (mounted) {
      setState(() => _isAdding = false);
      if (success) {
        _friendCodeController.clear();
        _loadFriends();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Friend added! 🎉')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Friend code not found or already added'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (context.watch<AppState>().uid == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'You’re using Reel Counter offline. Sign out in Settings and use an account to connect with friends.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return Consumer<AppState>(
      builder: (context, state, _) {
        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              floating: true,
              backgroundColor: AppTheme.bgPrimary,
              title: Text(
                '👥 Friends',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Your profile card
                  _buildProfileCard(state),
                  const SizedBox(height: 16),

                  // Add friend
                  _buildAddFriendSection(),
                  const SizedBox(height: 24),

                  // Leaderboard
                  _buildLeaderboard(state),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileCard(AppState state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.accentBorderCard(),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: AppTheme.accentGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text('🧠', style: TextStyle(fontSize: 28)),
                ),
              ),
              const SizedBox(width: 14),
              // Name & rank
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.username,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${state.brainState.emoji} ${state.brainState.label}',
                      style: TextStyle(
                        fontSize: 13,
                        color: state.brainState.color,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Today's count
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${state.todayStats.total}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    'today',
                    style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Friend code
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                Text(
                  'Your Code',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textMuted,
                  ),
                ),
                const Spacer(),
                Text(
                  state.friendCode ?? 'REEL-XXXX-XXXX',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accentCyan,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    if (state.friendCode != null) {
                      Clipboard.setData(ClipboardData(text: state.friendCode!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Friend code copied! 📋')),
                      );
                    }
                  },
                  child: const Icon(
                    Icons.copy_rounded,
                    size: 18,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddFriendSection() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _friendCodeController,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'Enter friend code...'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.textPrimary,
            ),
            onSubmitted: (_) => _addFriend(),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isAdding ? null : _addFriend,
            child:
                _isAdding
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                    : Text(
                      'Add 👋',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
          ),
        ),
      ],
    );
  }

  Widget _buildLeaderboard(AppState state) {
    // Build combined list (self + friends), sorted ascending (fewer = better)
    final allProfiles = <UserProfile>[
      UserProfile(
        firebaseUid: state.uid ?? '',
        friendCode: state.friendCode ?? '',
        username: state.username,
        dailyCount: state.todayStats.total,
      ),
      ..._friendProfiles,
    ];

    // Sort ascending — leaderboard rewards fewer reels (healthier)
    allProfiles.sort((a, b) => a.dailyCount.compareTo(b.dailyCount));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "🏆 Today's Leaderboard",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              '${_friendProfiles.length} friends',
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(color: AppTheme.accentPurple),
            ),
          )
        else if (allProfiles.length <= 1)
          Container(
            padding: const EdgeInsets.all(32),
            decoration: AppTheme.glassCard,
            child: Column(
              children: [
                const Text('👻', style: TextStyle(fontSize: 40)),
                const SizedBox(height: 12),
                Text(
                  'No friends yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Share your code and add friends!',
                  style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
              ],
            ),
          )
        else
          ...allProfiles.asMap().entries.map((entry) {
            final idx = entry.key;
            final profile = entry.value;
            final isMe = profile.firebaseUid == state.uid;

            return FriendTile(
              rank: idx + 1,
              profile: profile,
              isCurrentUser: isMe,
              onRemove:
                  isMe
                      ? null
                      : () {
                        state.removeFriend(profile.friendCode);
                        _loadFriends();
                      },
            );
          }),
      ],
    );
  }
}
