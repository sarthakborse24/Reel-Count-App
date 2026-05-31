import 'dart:convert';
import 'dart:math';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/cloud_config.dart';
import 'supabase_service.dart';

/// Handles Firebase authentication via REST API + Google Sign-In.
/// Uses the same Firebase project as the Chrome extension so the UID matches.
class AuthService {
  static const _uidKey = 'firebase_uid';
  static const _emailKey = 'user_email';
  static const _nameKey = 'user_display_name';
  static const _friendCodeKey = 'my_friend_code';
  static const _usernameKey = 'my_username';

  final SharedPreferences _prefs;
  final GoogleSignIn _googleSignIn;

  AuthService(this._prefs)
      : _googleSignIn = GoogleSignIn(
          serverClientId: CloudConfig.googleWebClientId,
          scopes: ['email', 'profile'],
        );

  // ─── Getters ──────────────────────────────────────────────────────────

  String? get uid => _prefs.getString(_uidKey);
  String? get email => _prefs.getString(_emailKey);
  String? get displayName =>
      _prefs.getString(_nameKey) ?? _prefs.getString(_usernameKey);
  String? get friendCode => _prefs.getString(_friendCodeKey);
  String get username => _prefs.getString(_usernameKey) ?? displayName ?? 'You';
  bool get isSignedIn => uid != null && uid!.isNotEmpty;

  // ─── Google Sign-In → Firebase Auth ───────────────────────────────────

  /// Sign in with Google, exchange token for Firebase UID.
  Future<String?> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // user cancelled

      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;

      if (idToken == null) {
        // Fallback: use access token
        return await _signInWithAccessToken(googleAuth.accessToken!);
      }

      // Exchange Google ID token for Firebase auth
      return await _signInWithIdToken(idToken, googleUser);
    } catch (e) {
      // If Google Sign-In fails (e.g., not configured), fall back to anonymous
      print('[AuthService] Google Sign-In failed: $e');
      print('[AuthService] Falling back to anonymous auth...');
      return await signInAnonymously();
    }
  }

  Future<String?> _signInWithIdToken(
      String idToken, GoogleSignInAccount googleUser) async {
    final res = await http.post(
      Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithIdp'
        '?key=${CloudConfig.firebaseApiKey}',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'postBody': 'id_token=$idToken&providerId=google.com',
        'requestUri': 'http://localhost',
        'returnIdpCredential': true,
        'returnSecureToken': true,
      }),
    );

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (data.containsKey('localId')) {
      await _saveUserData(
        uid: data['localId'] as String,
        email: googleUser.email,
        name: googleUser.displayName ?? 'User',
      );
      return data['localId'] as String;
    }
    return null;
  }

  Future<String?> _signInWithAccessToken(String accessToken) async {
    final res = await http.post(
      Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithIdp'
        '?key=${CloudConfig.firebaseApiKey}',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'postBody': 'access_token=$accessToken&providerId=google.com',
        'requestUri': 'http://localhost',
        'returnIdpCredential': true,
        'returnSecureToken': true,
      }),
    );

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (data.containsKey('localId')) {
      await _saveUserData(
        uid: data['localId'] as String,
        email: data['email'] as String? ?? '',
        name: data['displayName'] as String? ?? 'User',
      );
      return data['localId'] as String;
    }
    return null;
  }

  // ─── Anonymous Auth (fallback, same as current extension) ─────────────

  /// Firebase anonymous auth via REST API — same as the extension's approach.
  Future<String?> signInAnonymously() async {
    try {
      // Check if already authenticated
      final existingUid = uid;
      if (existingUid != null && existingUid.isNotEmpty) return existingUid;

      final res = await http.post(
        Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/accounts:signUp'
          '?key=${CloudConfig.firebaseApiKey}',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'returnSecureToken': true}),
      );

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data.containsKey('localId')) {
        await _saveUserData(
          uid: data['localId'] as String,
          email: '',
          name: 'You',
        );
        return data['localId'] as String;
      }
    } catch (e) {
      print('[AuthService] Anonymous auth failed: $e');
    }
    return null;
  }

  // ─── Sign Out ─────────────────────────────────────────────────────────

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _prefs.remove(_uidKey);
    await _prefs.remove(_emailKey);
    await _prefs.remove(_nameKey);
    // Keep friend code and username on sign out
  }

  // ─── Profile Helpers ──────────────────────────────────────────────────

  Future<void> _saveUserData({
    required String uid,
    required String email,
    required String name,
  }) async {
    await _prefs.setString(_uidKey, uid);
    await _prefs.setString(_emailKey, email);
    await _prefs.setString(_nameKey, name);

    // Generate friend code if none exists
    if (friendCode == null || friendCode!.isEmpty) {
      final code = _generateFriendCode();
      await _prefs.setString(_friendCodeKey, code);
    }

    // Set username if not set
    if (_prefs.getString(_usernameKey) == null) {
      await _prefs.setString(_usernameKey, name);
    }

    // Sync profile to Supabase
    try {
      await SupabaseService.upsertProfile(
        uid: uid,
        friendCode: _prefs.getString(_friendCodeKey)!,
        username: _prefs.getString(_usernameKey) ?? name,
      );
    } catch (e) {
      print('[AuthService] Failed to sync profile: $e');
    }
  }

  Future<void> updateUsername(String name) async {
    await _prefs.setString(_usernameKey, name);
    if (uid != null) {
      await SupabaseService.updateProfile(uid!, {'username': name});
    }
  }

  /// Generate friend code in the same format as the extension: REEL-XXXX-XXXX
  String _generateFriendCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random.secure();
    String randPart() => List.generate(
          4,
          (_) => chars[rng.nextInt(chars.length)],
        ).join();
    return 'REEL-${randPart()}-${randPart()}';
  }
}
