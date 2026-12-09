import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/providers/app_providers.dart';
import 'package:mobile/core/services/local_storage_service.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('First-time user sees onboarding guide', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_done': false,
      'coach_mark_done': false,
    });
    await LocalStorageService.init();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [useMapLibre3DProvider.overrideWithValue(false)],
        child: const DisasterShieldApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Live Disaster Radar'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('Returning user sees redesigned home dashboard with 8 command tiles', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_done': true,
      'coach_mark_done': true,
    });
    await LocalStorageService.init();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [useMapLibre3DProvider.overrideWithValue(false)],
        child: const DisasterShieldApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('DisasterShield'), findsOneWidget);
    expect(find.text('DISASTER COMMAND CENTER'), findsOneWidget);
    expect(find.text('Safe Routes'), findsOneWidget);

    // 8 uniform command tiles + nav bar items
    expect(find.text('Radar'), findsWidgets);
    expect(find.text('Report'), findsWidgets);
    expect(find.text('SOS'), findsWidgets);
    expect(find.text('Tracker'), findsWidgets);
    expect(find.text('Safety'), findsWidgets);
    expect(find.text('Weather'), findsOneWidget);
    expect(find.text('Routes'), findsOneWidget);
    expect(find.text('Falcon AI'), findsWidgets);
  });

  for (final width in [320.0, 360.0, 393.0, 412.0]) {
    testWidgets('Zero overflow at width ${width.toInt()} with 1.3x font scale', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'onboarding_done': true,
        'coach_mark_done': true,
      });
      await LocalStorageService.init();

      tester.view.physicalSize = Size(width * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [useMapLibre3DProvider.overrideWithValue(false)],
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: const DisasterShieldApp(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
    });
  }
}
