import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/brain_state.dart';
import '../models/daily_stats.dart';
import '../services/auth_service.dart';
import '../services/reel_detector_service.dart';
import '../services/stats_service.dart';
import '../services/supabase_service.dart';

/// Central app state — drives the entire UI via Provider.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  late final SharedPreferences _prefs;
  late final AuthService _authService;
  late final StatsService _statsService;
  Timer? _timer;
  bool _refreshing = false;

  // ─── State ─────────────────────────────────────────────────────────
  DailyStats _todayStats = DailyStats.empty();
  List<Map<String, dynamic>> _weeklyStats = [];
  BrainState _brainState = BrainState.healthy;
  bool _isAccessibilityEnabled = false;
  bool _isInitialized = false;
  List<String> _friendCodes = [];

  // ─── Getters ───────────────────────────────────────────────────────
  DailyStats get todayStats => _todayStats;
  List<Map<String, dynamic>> get weeklyStats => _weeklyStats;
  BrainState get brainState => _brainState;
  bool get isAccessibilityEnabled => _isAccessibilityEnabled;
  bool get isInitialized => _isInitialized;
  AuthService get authService => _authService;
  StatsService get statsService => _statsService;

  int get dailyLimit => _statsService.dailyLimit;
  bool get trackYouTube => _statsService.trackYouTube;
  bool get trackInstagram => _statsService.trackInstagram;
  double get limitProgress =>
      dailyLimit > 0 ? (_todayStats.total / dailyLimit).clamp(0.0, 1.0) : 0.0;
  bool get isLimitReached => dailyLimit > 0 && _todayStats.total >= dailyLimit;

  String? get uid => _authService.uid;
  String? get email => _authService.email;
  String get username => _authService.username;
  String? get friendCode => _authService.friendCode;
  bool get isSignedIn =>
      _authService.isSignedIn || _prefs.getBool('local_mode') == true;
  bool get isDetecting =>
      isAccessibilityEnabled && isSignedIn && (trackInstagram || trackYouTube);
  bool get blockAtLimit => _prefs.getBool('block_at_limit') ?? true;
  Future<void> setBlocking(bool value) async {
    await _prefs.setBool('block_at_limit', value);
    notifyListeners();
  }

  Future<void> useOffline() async {
    await _prefs.setBool('local_mode', true);
    notifyListeners();
  }

  List<String> get friendCodes => _friendCodes;

  // ─── Initialization ────────────────────────────────────────────────

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _authService = AuthService(_prefs);
    _statsService = StatsService(_prefs);

    // Load local data
    _todayStats = _statsService.getTodayStats();
    _weeklyStats = _statsService.getWeeklyStats();
    _brainState = BrainState.fromCount(_todayStats.total);

    // Load friend codes
    _loadFriendCodes();

    // Check accessibility permission
    _isAccessibilityEnabled = await ReelDetectorService.isPermissionEnabled();

    _isInitialized = true;
    notifyListeners();

    WidgetsBinding.instance.addObserver(this);
    didChangeAppLifecycleState(AppLifecycleState.resumed);
    // Cleanup old data
    await _statsService.cleanupOldData();
  }

  // ─── Auth ──────────────────────────────────────────────────────────

  Future<bool> signInWithGoogle() async {
    final uid = await _authService.signInWithGoogle();
    if (uid != null) {
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> signInAnonymously() async {
    final account = await _authService.signInAnonymously();
    notifyListeners();
    return account != null;
  }

  Future<void> signOut() async {
    await _prefs.setBool('local_mode', false);
    await _authService.signOut();
    notifyListeners();
  }

  Future<void> updateUsername(String name) async {
    await _authService.updateUsername(name);
    notifyListeners();
  }

  // ─── Reel Detection ────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    if (state == AppLifecycleState.resumed) {
      _reload();
      _timer = Timer.periodic(const Duration(seconds: 3), (_) => _reload());
    }
  }

  Future<void> _reload() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final enabled = await ReelDetectorService.isPermissionEnabled();
      final today = _statsService.todayKey();
      await _prefs.reload();
      if (!_isInitialized) return;
      if (enabled != _isAccessibilityEnabled ||
          _todayStats.encode() != _statsService.getTodayStats().encode() ||
          _weeklyStats.last['date'] != today.substring(6)) {
        _isAccessibilityEnabled = enabled;
        refreshStats();
      }
      final account = uid;
      if (account != null) {
        final key = 'pending_${today.substring(6)}_$account';
        final pending = _prefs.getInt(key) ?? 0;
        if (pending > 0) {
          await _prefs.remove(key);
          unawaited(_sync(account, pending));
        }
      }
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _sync(String account, int count) async {
    for (var i = 0; i < count && uid == account; i++) {
      if (await SupabaseService.incrementReelCount(account) == 0) break;
    }
  }

  Future<void> requestAccessibilityPermission() =>
      ReelDetectorService.requestPermission();

  // ─── Manual Count (fallback) ───────────────────────────────────────

  Future<void> manualCount(String platform) async {
    _todayStats = await _statsService.incrementCount(platform, uid: uid);
    _brainState = BrainState.fromCount(_todayStats.total);
    _weeklyStats = _statsService.getWeeklyStats();
    notifyListeners();
  }

  // ─── Settings ──────────────────────────────────────────────────────

  Future<void> setDailyLimit(int limit) async {
    await _statsService.setDailyLimit(limit);
    notifyListeners();
  }

  Future<void> setTrackYouTube(bool value) async {
    await _statsService.setTrackYouTube(value);
    notifyListeners();
  }

  Future<void> setTrackInstagram(bool value) async {
    await _statsService.setTrackInstagram(value);
    notifyListeners();
  }

  Future<void> resetToday() async {
    await _statsService.resetToday();
    _todayStats = DailyStats.empty();
    _brainState = BrainState.healthy;
    _weeklyStats = _statsService.getWeeklyStats();
    notifyListeners();
  }

  // ─── Friends ───────────────────────────────────────────────────────

  void _loadFriendCodes() {
    final raw = _prefs.getStringList('friend_codes');
    _friendCodes = raw ?? [];
  }

  Future<bool> addFriend(String code) async {
    final cleaned = code.trim().toUpperCase();
    if (_friendCodes.contains(cleaned)) return false;
    if (cleaned == friendCode) return false; // Can't add yourself

    // Verify the code exists in Supabase
    final profile = await SupabaseService.lookupByFriendCode(cleaned);
    if (profile == null) return false;

    _friendCodes.add(cleaned);
    await _prefs.setStringList('friend_codes', _friendCodes);
    notifyListeners();
    return true;
  }

  Future<void> removeFriend(String code) async {
    _friendCodes.remove(code);
    await _prefs.setStringList('friend_codes', _friendCodes);
    notifyListeners();
  }

  // ─── Refresh ───────────────────────────────────────────────────────

  void refreshStats() {
    _todayStats = _statsService.getTodayStats();
    _weeklyStats = _statsService.getWeeklyStats();
    _brainState = BrainState.fromCount(_todayStats.total);
    notifyListeners();
  }

  @override
  void dispose() {
    _isInitialized = false;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }
}
