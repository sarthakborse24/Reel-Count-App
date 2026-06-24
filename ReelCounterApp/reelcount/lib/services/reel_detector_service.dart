import 'dart:async';
import 'dart:convert';
import 'package:flutter_accessibility_service/accessibility_event.dart';
import 'package:flutter_accessibility_service/constants.dart';
import 'package:flutter_accessibility_service/flutter_accessibility_service.dart';
import 'package:flutter_accessibility_service/config/overlay_config.dart';
import 'package:flutter_accessibility_service/config/overlay_gravity.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/brain_state.dart';

/// BrainPal-style reel detection via Android Accessibility Service.
///
/// Monitors accessibility events from Instagram and YouTube, detecting when
/// the user scrolls to a new reel/short. Shows a floating counter overlay
/// on screen while the user is in a reels/shorts section.
class ReelDetectorService {
  // ─── Supported App Packages ────────────────────────────────────────
  static const _instagramPackage = 'com.instagram.android';
  static const _youtubePackage = 'com.google.android.youtube';

  /// Stream controller for reel detection events.
  /// Emits the platform name ('instagram' or 'youtube') each time a new reel is detected.
  final _reelController = StreamController<String>.broadcast();
  Stream<String> get reelDetected => _reelController.stream;

  StreamSubscription<AccessibilityEvent>? _subscription;
  bool _isRunning = false;

  // ─── Debounce state ─────────────────────────────────────────────────
  DateTime? _lastCountTime;
  static const _debounceDuration = Duration(milliseconds: 1200);

  // Track YouTube/Instagram state
  bool _isInReelsSection = false;
  int _scrollEventCount = 0;

  // ─── Overlay state ──────────────────────────────────────────────────
  bool _isOverlayVisible = false;
  int _sessionCount = 0;
  String _currentPlatform = '';

  // Track which app was last in foreground to detect leaving reels
  String? _lastForegroundPackage;

  // ─── Service Control ───────────────────────────────────────────────

  bool get isRunning => _isRunning;
  bool get isOverlayVisible => _isOverlayVisible;
  int get sessionCount => _sessionCount;

  /// Check if the accessibility service permission is granted.
  static Future<bool> isPermissionEnabled() async {
    try {
      return await FlutterAccessibilityService
          .isAccessibilityPermissionEnabled();
    } catch (e) {
      print('[ReelDetector] Permission check failed: $e');
      return false;
    }
  }

  /// Open the accessibility settings page for the user to enable the service.
  static Future<bool> requestPermission() async {
    try {
      return await FlutterAccessibilityService
          .requestAccessibilityPermission();
    } catch (e) {
      print('[ReelDetector] Permission request failed: $e');
      return false;
    }
  }

  /// Start listening for accessibility events.
  Future<void> startDetection({
    bool trackInstagram = true,
    bool trackYouTube = true,
  }) async {
    if (_isRunning) return;

    final hasPermission = await isPermissionEnabled();
    if (!hasPermission) {
      print('[ReelDetector] Accessibility permission not granted');
      return;
    }

    _isRunning = true;
    _subscription = FlutterAccessibilityService.accessStream.listen(
      (event) =>
          _handleEvent(event, trackInstagram: trackInstagram, trackYouTube: trackYouTube),
      onError: (e) {
        print('[ReelDetector] Stream error: $e');
      },
    );

    print('[ReelDetector] Detection started');
  }

  /// Stop listening.
  void stopDetection() {
    _subscription?.cancel();
    _subscription = null;
    _isRunning = false;
    _isInReelsSection = false;
    _scrollEventCount = 0;
    _hideOverlay();
    print('[ReelDetector] Detection stopped');
  }

  void dispose() {
    stopDetection();
    _reelController.close();
  }

  // ─── Overlay Management ────────────────────────────────────────────

  /// Show the floating counter overlay on top of other apps.
  Future<void> _showOverlay(String platform) async {
    if (_isOverlayVisible) return;
    try {
      _currentPlatform = platform;
      await _updateOverlayData();
      await FlutterAccessibilityService.showOverlayWindow(
        const OverlayConfig(
          clickableThrough: true,
          width: 200,
          height: 80,
          gravity: OverlayGravity.topRight,
        ),
      );
      _isOverlayVisible = true;
      print('[ReelDetector] 🟢 Overlay shown for $platform');
    } catch (e) {
      print('[ReelDetector] Failed to show overlay: $e');
    }
  }

  /// Hide the floating counter overlay.
  Future<void> _hideOverlay() async {
    if (!_isOverlayVisible) return;
    try {
      await FlutterAccessibilityService.hideOverlayWindow();
      _isOverlayVisible = false;
      _sessionCount = 0;
      print('[ReelDetector] 🔴 Overlay hidden');
    } catch (e) {
      print('[ReelDetector] Failed to hide overlay: $e');
    }
  }

  /// Write current count data to SharedPreferences so the overlay can read it.
  Future<void> _updateOverlayData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final totalCount = (prefs.getInt('overlay_reel_count') ?? 0);
      final brainState = BrainState.fromCount(totalCount);

      await prefs.setInt('overlay_reel_count', totalCount);
      await prefs.setString('overlay_platform', _currentPlatform);
      await prefs.setString('overlay_brain_emoji', brainState.emoji);
      await prefs.setInt('overlay_brain_color', brainState.color.toARGB32());
    } catch (e) {
      print('[ReelDetector] Failed to update overlay data: $e');
    }
  }

  /// Increment the overlay count in SharedPreferences and refresh overlay.
  Future<void> _incrementOverlayCount(String platform) async {
    _sessionCount++;
    _currentPlatform = platform;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      // Read the total count from today's stats (written by StatsService)
      final todayKey = 'stats_${DateTime.now().toIso8601String().substring(0, 10)}';
      final raw = prefs.getString(todayKey);
      int totalCount = 0;
      if (raw != null) {
        // DailyStats is stored as JSON: {"total":5,"youtube":2,"instagram":3,...}
        try {
          final decoded = Map<String, dynamic>.from(
            const JsonDecoder().convert(raw) as Map,
          );
          totalCount = (decoded['total'] as int?) ?? 0;
        } catch (_) {
          totalCount = _sessionCount;
        }
      }
      // If we can't read from stats, use at least the session count
      if (totalCount == 0) totalCount = _sessionCount;

      final brainState = BrainState.fromCount(totalCount);
      await prefs.setInt('overlay_reel_count', totalCount);
      await prefs.setString('overlay_platform', platform);
      await prefs.setString('overlay_brain_emoji', brainState.emoji);
      await prefs.setInt('overlay_brain_color', brainState.color.toARGB32());
    } catch (e) {
      print('[ReelDetector] Failed to increment overlay count: $e');
    }
  }

  // ─── Event Processing ──────────────────────────────────────────────

  void _handleEvent(
    AccessibilityEvent event, {
    required bool trackInstagram,
    required bool trackYouTube,
  }) {
    final pkg = event.packageName;
    if (pkg == null) return;

    // Only process events from supported apps
    final isInstagram = pkg == _instagramPackage;
    final isYouTube = pkg == _youtubePackage;

    // If user switched to a non-supported app, hide overlay
    if (!isInstagram && !isYouTube) {
      if (_isOverlayVisible && pkg != _lastForegroundPackage) {
        // User left Instagram/YouTube — hide overlay
        if (event.eventType == EventType.typeWindowStateChanged) {
          _isInReelsSection = false;
          _scrollEventCount = 0;
          _hideOverlay();
          _lastForegroundPackage = pkg;
        }
      }
      return;
    }

    _lastForegroundPackage = pkg;

    if (isInstagram && !trackInstagram) return;
    if (isYouTube && !trackYouTube) return;

    final platform = isInstagram ? 'instagram' : 'youtube';

    // Track which section the user is in
    _detectReelsSection(event, platform);

    // Check for scroll/content change events that indicate a new reel
    if (_isReelScrollEvent(event)) {
      _onPotentialReelScroll(platform);
    }
  }

  /// Detect if the user is in the Reels/Shorts section.
  void _detectReelsSection(AccessibilityEvent event, String platform) {
    final texts = [
      if (event.text != null) event.text!,
      ...?event.subNodes?.map((node) => node.text).whereType<String>(),
    ];
    final capturedText = event.text?.toLowerCase() ?? '';

    if (event.eventType == EventType.typeWindowStateChanged) {
      // Window state changes happen when navigating to a new section
      bool wasInReels = _isInReelsSection;

      if (platform == 'instagram') {
        // Instagram Reels indicators
        _isInReelsSection = capturedText.contains('reel') ||
            texts.any((t) =>
                t.toLowerCase().contains('reel') ||
                t.toLowerCase().contains('reels'));
      } else {
        // YouTube Shorts indicators
        _isInReelsSection = capturedText.contains('short') ||
            texts.any((t) =>
                t.toLowerCase().contains('short') ||
                t.toLowerCase().contains('shorts'));
      }

      if (_isInReelsSection) {
        _scrollEventCount = 0;
        print('[ReelDetector] Entered $platform reels section');
        // Show overlay when entering reels
        _showOverlay(platform);
      } else if (wasInReels && !_isInReelsSection) {
        // User navigated away from reels section within the app
        _hideOverlay();
      }
    }

    // Also check content changes for Reels/Shorts URL or section
    if (event.eventType == EventType.typeWindowContentChanged) {
      if (platform == 'instagram') {
        if (capturedText.contains('reel') ||
            texts.any((t) => t.toLowerCase().contains('reel'))) {
          if (!_isInReelsSection) {
            _isInReelsSection = true;
            _showOverlay(platform);
          }
        }
      } else {
        if (capturedText.contains('short') ||
            texts.any((t) => t.toLowerCase().contains('short'))) {
          if (!_isInReelsSection) {
            _isInReelsSection = true;
            _showOverlay(platform);
          }
        }
      }
    }
  }

  /// Check if this accessibility event looks like a reel scroll.
  bool _isReelScrollEvent(AccessibilityEvent event) {
    // TYPE_VIEW_SCROLLED — user swiped to next reel
    if (event.eventType == EventType.typeViewScrolled) {
      return true;
    }

    // TYPE_WINDOW_CONTENT_CHANGED with subtree change — new content loaded
    if (event.eventType == EventType.typeWindowContentChanged &&
        event.contentChangeTypes ==
            ContentChangeTypes.contentChangeTypeSubtree) {
      // Only count if we're in the reels section
      return _isInReelsSection;
    }

    return false;
  }

  /// Process a potential reel scroll with debouncing.
  void _onPotentialReelScroll(String platform) {
    final now = DateTime.now();

    // Debounce: ignore events within the cooldown period
    if (_lastCountTime != null &&
        now.difference(_lastCountTime!) < _debounceDuration) {
      return;
    }

    // If we're in the reels section, or this is a direct scroll event
    if (_isInReelsSection || _scrollEventCount > 0) {
      _scrollEventCount++;

      // Skip the first scroll event (user just opened reels, didn't scroll yet)
      // This matches the extension's behavior of not counting the first reel
      if (_scrollEventCount <= 1) return;

      _lastCountTime = now;

      print(
          '[ReelDetector] 🎬 Reel detected on $platform (scroll #$_scrollEventCount)');
      _reelController.add(platform);

      // Update overlay count
      _incrementOverlayCount(platform);
    }
  }
}
