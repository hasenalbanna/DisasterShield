import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/services/local_storage_service.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('First-time user sees onboarding guide', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding_v1': false});
    await LocalStorageService.init();

    await tester.pumpWidget(const ProviderScope(child: DisasterShieldApp()));

    expect(find.text('Quick Start Guide'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('Returning user sees navigation shell and home dashboard', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding_v1': true});
    await LocalStorageService.init();

    await tester.pumpWidget(const ProviderScope(child: DisasterShieldApp()));

    expect(find.text('DisasterShield'), findsOneWidget);
    expect(find.text('Radar'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);
    expect(find.text('Tracker'), findsOneWidget);
    expect(find.text('Safety'), findsOneWidget);
  });
}
