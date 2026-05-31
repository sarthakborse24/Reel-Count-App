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
class AppState extends ChangeNotifier {
  late final SharedPreferences _prefs;
  late final AuthService _authService;
  late final StatsService _statsService;
  late final ReelDetectorService _reelDetector;

  // ─── State ─────────────────────────────────────────────────────────
  DailyStats _todayStats = DailyStats.empty();
  List<Map<String, dynamic>> _weeklyStats = [];
  BrainState _brainState = BrainState.healthy;
  bool _isAccessibilityEnabled = false;
  bool _isDetecting = false;
  bool _isInitialized = false;
  List<String> _friendCodes = [];

  StreamSubscription<String>? _reelSubscription;

  // ─── Getters ───────────────────────────────────────────────────────
  DailyStats get todayStats => _todayStats;
  List<Map<String, dynamic>> get weeklyStats => _weeklyStats;
  BrainState get brainState => _brainState;
  bool get isAccessibilityEnabled => _isAccessibilityEnabled;
  bool get isDetecting => _isDetecting;
  bool get isInitialized => _isInitialized;
  AuthService get authService => _authService;
  StatsService get statsService => _statsService;
  ReelDetectorService get reelDetector => _reelDetector;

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
  bool get isSignedIn => _authService.isSignedIn;

  List<String> get friendCodes => _friendCodes;

  // ─── Initialization ────────────────────────────────────────────────

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _authService = AuthService(_prefs);
    _statsService = StatsService(_prefs);
    _reelDetector = ReelDetectorService();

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

    // Auto-start detection if permission is enabled
    if (_isAccessibilityEnabled && isSignedIn) {
      await startDetection();
    }

    // Cleanup old data
    await _statsService.cleanupOldData();
  }

  // ─── Auth ──────────────────────────────────────────────────────────

  Future<bool> signInWithGoogle() async {
    final uid = await _authService.signInWithGoogle();
    if (uid != null) {
      notifyListeners();
      // Start detection after sign-in
      if (_isAccessibilityEnabled) {
        await startDetection();
      }
      return true;
    }
    return false;
  }

  Future<bool> signInAnonymously() async {
    final uid = await _authService.signInAnonymously();
    if (uid != null) {
      notifyListeners();
      if (_isAccessibilityEnabled) {
        await startDetection();
      }
      return true;
    }
    return false;
  }

  Future<void> signOut() async {
    stopDetection();
    await _authService.signOut();
    notifyListeners();
  }

  Future<void> updateUsername(String name) async {
    await _authService.updateUsername(name);
    notifyListeners();
  }

  // ─── Reel Detection ────────────────────────────────────────────────

  Future<void> startDetection() async {
    if (_isDetecting) return;

    await _reelDetector.startDetection(
      trackInstagram: _statsService.trackInstagram,
      trackYouTube: _statsService.trackYouTube,
    );

    _reelSubscription = _reelDetector.reelDetected.listen((platform) {
      _onReelDetected(platform);
    });

    _isDetecting = _reelDetector.isRunning;
    notifyListeners();
  }

  void stopDetection() {
    _reelSubscription?.cancel();
    _reelSubscription = null;
    _reelDetector.stopDetection();
    _isDetecting = false;
    notifyListeners();
  }

  Future<void> checkAccessibilityPermission() async {
    _isAccessibilityEnabled = await ReelDetectorService.isPermissionEnabled();
    notifyListeners();
  }

  Future<void> requestAccessibilityPermission() async {
    await ReelDetectorService.requestPermission();
    _isAccessibilityEnabled = await ReelDetectorService.isPermissionEnabled();
    notifyListeners();
  }

  void _onReelDetected(String platform) async {
    _todayStats = await _statsService.incrementCount(platform, uid: uid);
    _brainState = BrainState.fromCount(_todayStats.total);
    _weeklyStats = _statsService.getWeeklyStats();
    notifyListeners();
  }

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
    // Restart detection with new settings
    if (_isDetecting) {
      stopDetection();
      await startDetection();
    }
    notifyListeners();
  }

  Future<void> setTrackInstagram(bool value) async {
    await _statsService.setTrackInstagram(value);
    if (_isDetecting) {
      stopDetection();
      await startDetection();
    }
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
    _reelSubscription?.cancel();
    _reelDetector.dispose();
    super.dispose();
  }
}
