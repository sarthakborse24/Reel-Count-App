/// User profile stored in Supabase `users` table.
/// Shared between extension and mobile app.
class UserProfile {
  final String firebaseUid;
  final String friendCode;
  final String username;
  final String avatar;
  final int dailyCount;
  final int weeklyCount;

  const UserProfile({
    required this.firebaseUid,
    required this.friendCode,
    required this.username,
    this.avatar = '🧠',
    this.dailyCount = 0,
    this.weeklyCount = 0,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        firebaseUid: json['firebase_uid'] as String? ?? '',
        friendCode: json['friend_code'] as String? ?? '',
        username: json['username'] as String? ?? 'Unknown',
        avatar: json['avatar'] as String? ?? '🧠',
        dailyCount: json['daily_count'] as int? ?? 0,
        weeklyCount: json['weekly_count'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'firebase_uid': firebaseUid,
        'friend_code': friendCode,
        'username': username,
        'avatar': avatar,
        'daily_count': dailyCount,
        'weekly_count': weeklyCount,
      };

  UserProfile copyWith({
    String? firebaseUid,
    String? friendCode,
    String? username,
    String? avatar,
    int? dailyCount,
    int? weeklyCount,
  }) =>
      UserProfile(
        firebaseUid: firebaseUid ?? this.firebaseUid,
        friendCode: friendCode ?? this.friendCode,
        username: username ?? this.username,
        avatar: avatar ?? this.avatar,
        dailyCount: dailyCount ?? this.dailyCount,
        weeklyCount: weeklyCount ?? this.weeklyCount,
      );
}
