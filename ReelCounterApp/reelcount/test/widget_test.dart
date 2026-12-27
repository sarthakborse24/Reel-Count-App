import 'package:reelcount/services/stats_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reelcount/main.dart';

void main() {
  testWidgets('return from settings refreshes service and native counts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'local_mode': true,
      'daily_limit': 5,
    });
    var connected = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('reelcount/tracking'),
      (_) async => connected,
    );
    await tester.pumpWidget(const ReelCounterApp());
    await tester.pumpAndSettle();
    expect(find.text('Tracking is off'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      StatsService(prefs).todayKey(),
      '{"total":5,"youtube":3,"instagram":2}',
    );
    connected = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Live counter'), findsOneWidget);
    expect(find.text('Feeds paused'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Active — counting reels'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('offline setup, manual count, limit and blocking persist', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('reelcount/tracking'),
      (_) async => false,
    );
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ReelCounterApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start without an account'));
    await tester.pumpAndSettle();
    expect(find.text('Tracking is off'), findsOneWidget);
    await tester.tap(find.text('Limit  50'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.tap(find.text('Save limit'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add manually'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Instagram Reel'));
    await tester.pumpAndSettle();
    expect(find.text('4 left'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -420));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block at the limit').first);
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('block_at_limit'), false);
    expect(prefs.getInt('daily_limit'), 5);
    await tester.pumpWidget(const SizedBox());
  });
}
