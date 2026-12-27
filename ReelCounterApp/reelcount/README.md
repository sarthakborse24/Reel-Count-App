# Reel Counter for Android

[Setup, screenshots and limitations](../../README.md)

The dashboard and settings use Flutter. The Android accessibility service owns the floating counter and feed blocker. Both read the same date-keyed daily totals from local preferences.

## Development

Use Flutter 3.44.0 or a compatible SDK, Android SDK tools, and a connected Android device or emulator. Run these commands from this directory.

~~~sh
flutter pub get
flutter test
flutter run
~~~

For the three native feed-session tests, run the Gradle wrapper from the Android directory.

~~~sh
cd android
./gradlew :app:testDebugUnitTest
~~~

On Windows use `gradlew.bat` instead. The two Flutter tests cover offline setup, manual counting, settings, and refreshing native totals when the app resumes.

## Build an APK

~~~sh
flutter build apk --debug
~~~

The test APK is written to `build/app/outputs/flutter-apk/app-debug.apk`. Use `--split-per-abi` for smaller architecture-specific APKs. Release signing reads `android/key.properties` when present and otherwise falls back to debug signing. Keep signing credentials and keystores outside version control.

## Where to look

- [ReelService.kt](android/app/src/main/kotlin/com/example/reelcount/ReelService.kt) identifies supported feeds and updates daily counts.
- [FeedSession.kt](android/app/src/main/kotlin/com/example/reelcount/FeedSession.kt) filters repeated events from the same swipe.
- [CounterWindow.kt](android/app/src/main/kotlin/com/example/reelcount/CounterWindow.kt) draws the counter and limit screen.
- [AppState](lib/providers/app_state.dart) refreshes the dashboard and coordinates settings.
