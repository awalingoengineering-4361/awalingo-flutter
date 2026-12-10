import 'package:awalingo/screens/onboarding/onboarding_screens.dart';
import 'package:awalingo/services/onboarding_prefs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows all three onboarding cards in Figma order', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Test Your Knowledge'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Curate Your Mother Tongue'), findsOneWidget);
    expect(await OnboardingPrefs.hasSeen(), isFalse);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Made By You For The World'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);

    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Sign-in destination'), findsOneWidget);
    expect(await OnboardingPrefs.hasSeen(), isTrue);
    expect(
      Navigator.of(tester.element(find.text('Sign-in destination'))).canPop(),
      isFalse,
    );
  });

  testWidgets('short screens can scroll to the onboarding controls', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(textScale: 2));
    await tester.pumpAndSettle();

    final next = find.text('Next');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();

    expect(find.text('Curate Your Mother Tongue'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Skip takes a new user directly to sign-in', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Sign-in destination'), findsOneWidget);
    expect(await OnboardingPrefs.hasSeen(), isTrue);
  });
}

Widget _app({double textScale = 1}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: const Onboarding1Screen(),
  routes: {
    '/onboarding4': (_) => const Onboarding4Screen(),
    '/onboarding5': (_) => const Onboarding5Screen(),
    '/signin': (_) => const Scaffold(body: Text('Sign-in destination')),
  },
);
