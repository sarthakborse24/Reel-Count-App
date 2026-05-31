import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/daily_stats.dart';
import 'supabase_service.dart';

/// Local stats storage + cloud sync.
/// Uses the same date-key format as the extension: stats_YYYY-MM-DD
class StatsService {
  static const _statsPrefix = 'stats_';
  static final _dateFormat = DateFormat('yyyy-MM-dd');

  final SharedPreferences _prefs;

  StatsService(this._prefs);

  // ─── Date Keys (same format as extension) ───────────────────────────

  String _todayKey() => '$_statsPrefix${_dateFormat.format(DateTime.now())}';

  String _dateKey(int daysAgo) {
    final date = DateTime.now().subtract(Duration(days: daysAgo));
    return '$_statsPrefix${_dateFormat.format(date)}';
  }

  // ─── Daily Stats ────────────────────────────────────────────────────

  DailyStats getTodayStats() {
    final raw = _prefs.getString(_todayKey());
    if (raw == null) return DailyStats.empty();
    return DailyStats.decode(raw);
  }

  /// Increment count for a platform and optionally sync to cloud.
  Future<DailyStats> incrementCount(String platform, {String? uid}) async {
    final stats = getTodayStats();
    stats.increment(platform);
    await _prefs.setString(_todayKey(), stats.encode());

    // Cloud sync
    if (uid != null && uid.isNotEmpty) {
      try {
        final serverCount = await SupabaseService.incrementReelCount(uid);
        // If server returns a different count, use the higher one
        // (the server count includes reels from the extension too)
        if (serverCount > 0 && serverCount != stats.total) {
          stats.total = serverCount;
          await _prefs.setString(_todayKey(), stats.encode());
        }
      } catch (_) {
        // Cloud sync failure is non-critical
      }
    }

    return stats;
  }

  // ─── Weekly Stats ───────────────────────────────────────────────────

  List<Map<String, dynamic>> getWeeklyStats({int days = 7}) {
    final stats = <Map<String, dynamic>>[];

    for (int i = days - 1; i >= 0; i--) {
      final key = _dateKey(i);
      final dateStr = key.replaceFirst(_statsPrefix, '');
      final raw = _prefs.getString(key);
      final dayStats = raw != null ? DailyStats.decode(raw) : DailyStats.empty();

      stats.add({
        'date': dateStr,
        'dayLabel': _getDayLabel(i),
        'total': dayStats.total,
        'youtube': dayStats.youtube,
        'instagram': dayStats.instagram,
      });
    }

    return stats;
  }

  int getWeeklyTotal({int days = 7}) {
    int total = 0;
    for (int i = 0; i < days; i++) {
      final raw = _prefs.getString(_dateKey(i));
      if (raw != null) {
        total += DailyStats.decode(raw).total;
      }
    }
    return total;
  }

  String _getDayLabel(int daysAgo) {
    if (daysAgo == 0) return 'Today';
    if (daysAgo == 1) return 'Yesterday';
    final date = DateTime.now().subtract(Duration(days: daysAgo));
    return DateFormat('EEE').format(date);
  }

  // ─── Reset ──────────────────────────────────────────────────────────

  Future<void> resetToday() async {
    await _prefs.setString(_todayKey(), DailyStats.empty().encode());
  }

  // ─── Settings ───────────────────────────────────────────────────────

  int get dailyLimit => _prefs.getInt('daily_limit') ?? 50;
  bool get trackYouTube => _prefs.getBool('track_youtube') ?? true;
  bool get trackInstagram => _prefs.getBool('track_instagram') ?? true;
  int get notifyAtPercent => _prefs.getInt('notify_at_percent') ?? 80;

  Future<void> setDailyLimit(int limit) async =>
      await _prefs.setInt('daily_limit', limit);

  Future<void> setTrackYouTube(bool value) async =>
      await _prefs.setBool('track_youtube', value);

  Future<void> setTrackInstagram(bool value) async =>
      await _prefs.setBool('track_instagram', value);

  // ─── Cleanup ────────────────────────────────────────────────────────

  /// Remove stats older than 90 days (same as extension's cleanup alarm).
  Future<void> cleanupOldData() async {
    final cutoff = DateTime.now().subtract(const Duration(days: 90));
    final keys = _prefs.getKeys().where((k) => k.startsWith(_statsPrefix));

    for (final key in keys) {
      final dateStr = key.replaceFirst(_statsPrefix, '');
      try {
        final date = DateTime.parse(dateStr);
        if (date.isBefore(cutoff)) {
          await _prefs.remove(key);
        }
      } catch (_) {}
    }
  }
}
