import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/cloud_config.dart';
import '../models/user_profile.dart';

/// Supabase REST API wrapper.
/// Mirrors the Chrome extension's backend calls using the same endpoints.
class SupabaseService {
  SupabaseService._();

  static const _baseUrl = CloudConfig.supabaseUrl;
  static const _anonKey = CloudConfig.supabaseAnonKey;

  static Map<String, String> get _headers => {
        'apikey': _anonKey,
        'Authorization': 'Bearer $_anonKey',
        'Content-Type': 'application/json',
      };

  // ─── Profile Operations ─────────────────────────────────────────────

  /// Upsert user profile — same as extension's upsertSupabaseProfile()
  static Future<void> upsertProfile({
    required String uid,
    required String friendCode,
    required String username,
    String avatar = '🧠',
    int dailyCount = 0,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/rest/v1/users'),
        headers: {
          ..._headers,
          'Prefer': 'resolution=merge-duplicates',
        },
        body: jsonEncode({
          'firebase_uid': uid,
          'friend_code': friendCode,
          'username': username,
          'avatar': avatar,
          'daily_count': dailyCount,
          'weekly_count': dailyCount * 6,
        }),
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        print('[Supabase] Profile upsert successful');
      } else {
        print('[Supabase] Profile upsert error: ${res.statusCode} ${res.body}');
      }
    } catch (e) {
      print('[Supabase] Profile upsert failed: $e');
    }
  }

  /// Update specific profile fields
  static Future<void> updateProfile(
      String uid, Map<String, dynamic> fields) async {
    try {
      await http.patch(
        Uri.parse('$_baseUrl/rest/v1/users?firebase_uid=eq.$uid'),
        headers: _headers,
        body: jsonEncode(fields),
      );
    } catch (e) {
      print('[Supabase] Profile update failed: $e');
    }
  }

  // ─── Count Operations ───────────────────────────────────────────────

  /// Atomically increment reel count on the server.
  /// Same as extension's syncProfileToCloud() calling increment_user_reels RPC.
  /// Returns the new server-side count, or 0 on failure.
  static Future<int> incrementReelCount(String uid) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/rest/v1/rpc/increment_user_reels'),
        headers: _headers,
        body: jsonEncode({'user_uid': uid}),
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final serverCount = jsonDecode(res.body);
        if (serverCount is int) {
          print('[Supabase] Server count after increment: $serverCount');
          return serverCount;
        }
      } else {
        print(
            '[Supabase] Increment RPC error: ${res.statusCode} ${res.body}');
      }
    } catch (e) {
      print('[Supabase] Increment RPC failed: $e');
    }
    return 0;
  }

  // ─── Friend Operations ──────────────────────────────────────────────

  /// Look up a user by friend code — same as extension's friend lookup.
  static Future<UserProfile?> lookupByFriendCode(String code) async {
    try {
      final res = await http.get(
        Uri.parse(
            '$_baseUrl/rest/v1/users?friend_code=eq.$code&select=*'),
        headers: _headers,
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = jsonDecode(res.body) as List<dynamic>;
        if (list.isNotEmpty) {
          return UserProfile.fromJson(list[0] as Map<String, dynamic>);
        }
      }
    } catch (e) {
      print('[Supabase] Friend lookup failed: $e');
    }
    return null;
  }

  /// Fetch multiple friend profiles by their codes.
  static Future<List<UserProfile>> getFriendProfiles(
      List<String> codes) async {
    if (codes.isEmpty) return [];

    try {
      final codeList = codes.map((c) => '"$c"').join(',');
      final res = await http.get(
        Uri.parse(
            '$_baseUrl/rest/v1/users?friend_code=in.($codeList)&select=*'),
        headers: _headers,
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = jsonDecode(res.body) as List<dynamic>;
        return list
            .map((e) => UserProfile.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      print('[Supabase] Friend profiles fetch failed: $e');
    }
    return [];
  }

  /// Get own profile from Supabase
  static Future<UserProfile?> getProfile(String uid) async {
    try {
      final res = await http.get(
        Uri.parse(
            '$_baseUrl/rest/v1/users?firebase_uid=eq.$uid&select=*'),
        headers: _headers,
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = jsonDecode(res.body) as List<dynamic>;
        if (list.isNotEmpty) {
          return UserProfile.fromJson(list[0] as Map<String, dynamic>);
        }
      }
    } catch (e) {
      print('[Supabase] Profile fetch failed: $e');
    }
    return null;
  }
}
