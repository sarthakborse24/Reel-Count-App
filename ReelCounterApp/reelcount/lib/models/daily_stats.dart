import 'dart:convert';

/// Daily reel-watching statistics.
/// Matches the Chrome extension's stats object shape so data is interchangeable.
class DailyStats {
  int total;
  int youtube;
  int instagram;
  int sessions;
  DateTime? firstSeen;
  DateTime? lastSeen;

  DailyStats({
    this.total = 0,
    this.youtube = 0,
    this.instagram = 0,
    this.sessions = 0,
    this.firstSeen,
    this.lastSeen,
  });

  factory DailyStats.empty() => DailyStats();

  /// Increment count for a given platform.
  void increment(String platform) {
    total += 1;
    if (platform == 'youtube') {
      youtube += 1;
    } else if (platform == 'instagram') {
      instagram += 1;
    }
    lastSeen = DateTime.now();
    firstSeen ??= DateTime.now();
  }

  // ─── Serialization ──────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'total': total,
        'youtube': youtube,
        'instagram': instagram,
        'sessions': sessions,
        'firstSeen': firstSeen?.millisecondsSinceEpoch,
        'lastSeen': lastSeen?.millisecondsSinceEpoch,
      };

  factory DailyStats.fromJson(Map<String, dynamic> json) => DailyStats(
        total: json['total'] as int? ?? 0,
        youtube: json['youtube'] as int? ?? 0,
        instagram: json['instagram'] as int? ?? 0,
        sessions: json['sessions'] as int? ?? 0,
        firstSeen: json['firstSeen'] != null
            ? DateTime.fromMillisecondsSinceEpoch(json['firstSeen'] as int)
            : null,
        lastSeen: json['lastSeen'] != null
            ? DateTime.fromMillisecondsSinceEpoch(json['lastSeen'] as int)
            : null,
      );

  String encode() => jsonEncode(toJson());

  factory DailyStats.decode(String source) =>
      DailyStats.fromJson(jsonDecode(source) as Map<String, dynamic>);
}
