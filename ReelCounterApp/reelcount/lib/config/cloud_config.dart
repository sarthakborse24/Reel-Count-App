/// Cloud configuration for Firebase + Supabase.
/// These match the Chrome extension's utils/config.js so both platforms
/// share the same backend.
class CloudConfig {
  CloudConfig._();

  // ─── Firebase (used only for anonymous/Google auth via REST API) ───
  static const String firebaseApiKey =
      'AIzaSyD41jXc02pa22EudYs5vC6PtwgTXJspb7s';

  // ─── Supabase ─────────────────────────────────────────────────────
  static const String supabaseUrl =
      'https://mwlynsmowdqdxogsidio.supabase.co';

  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
      'eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im13bHluc21vd2RxZHhvZ3NpZGlvIiwi'
      'cm9sZSI6ImFub24iLCJpYXQiOjE3ODAxMzcxNzgsImV4cCI6MjA5NTcxMzE3OH0.'
      'E0zaMkbf5w7WNwWWk67uIkzVthYaU9BI1mBUorB26Y4';

  // ─── Google Sign-In ───────────────────────────────────────────────
  // TODO: Replace with your Web Client ID from Google Cloud Console
  //       APIs & Services → Credentials → OAuth 2.0 Client IDs → Web
  static const String googleWebClientId =
      'YOUR_WEB_CLIENT_ID.apps.googleusercontent.com';
}
