import 'dart:convert';

import 'package:awalingo/widgets/relaunch_gift_prompt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../support/offline_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a saved prompt still leaves the gift available', (tester) async {
    final fixture = OfflineFixture()..offline = false;
    await fixture.initialize(userId: 'remembered-user');
    addTearDown(fixture.dispose);
    SharedPreferences.setMockInitialValues({
      'awalingo:relaunch-offer-seen:awaquiz-relaunch-2026:remembered-user':
          true,
    });
    fixture.intercept = (request) async {
      expect(request.url.pathSegments.last, 'get_relaunch_campaign_status');
      return http.Response(
        jsonEncode({
          'campaignCode': 'awaquiz-relaunch-2026',
          'state': 'ELIGIBLE',
          'rewardCowries': 20,
          'closesAt': null,
          'cowryBalance': 0,
        }),
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      );
    };
    await fixture.mount(
      tester,
      Scaffold(
        body: RelaunchGiftPrompt(
          userId: 'remembered-user',
          onAward: () => fail('Unexpected automatic award'),
          onPlay: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Claim Now'), findsNothing);
    expect(find.text('Claim 20 free Cowries'), findsOneWidget);
    await tester.tap(find.text('Claim 20 free Cowries'));
    await tester.pumpAndSettle();
    expect(find.text('Claim Now'), findsOneWidget);
  });

  testWidgets('the offer can be dismissed and claimed explicitly later', (
    tester,
  ) async {
    final fixture = OfflineFixture()..offline = false;
    await fixture.initialize();
    addTearDown(fixture.dispose);
    var claimCalls = 0;
    var awards = 0;
    var plays = 0;
    final status = {
      'campaignCode': 'awaquiz-relaunch-2026',
      'state': 'ELIGIBLE',
      'rewardCowries': 20,
      'closesAt': DateTime.now()
          .add(const Duration(days: 1))
          .toUtc()
          .toIso8601String(),
      'claimedAt': null,
      'cowryBalance': 0,
    };
    fixture.intercept = (request) async {
      final body = switch (request.url.pathSegments.last) {
        'get_relaunch_campaign_status' => status,
        'claim_relaunch_campaign' => (() {
          expect(jsonDecode(request.body), {'p_source': 'FLUTTER'});
          claimCalls++;
          status['state'] = 'CLAIMED';
          status['cowryBalance'] = 20;
          return {'outcome': 'CLAIMED', 'campaign': status};
        })(),
        _ => throw StateError('Unexpected test request'),
      };
      return http.Response(
        jsonEncode(body),
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      );
    };

    await fixture.mount(
      tester,
      Scaffold(
        body: RelaunchGiftPrompt(
          userId: 'offline-user',
          onAward: () => awards++,
          onPlay: () => plays++,
        ),
      ),
    );
    for (var i = 0; i < 50 && find.text('Claim Now').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(
      find.text('Claim Now'),
      findsOneWidget,
      reason:
          'Observed requests: ${fixture.requests.map((r) => r.url.path).join(', ')}',
    );
    final dialogText = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(Text),
    );
    expect(tester.widgetList<Text>(dialogText).map((text) => text.data), [
      'Claim 20 free Cowries',
      'Claim Now',
    ]);
    expect(claimCalls, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getBool(
        'awalingo:relaunch-offer-seen:awaquiz-relaunch-2026:offline-user',
      ),
      isTrue,
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(claimCalls, 0);
    await tester.tap(find.text('Claim 20 free Cowries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claim Now'));
    await tester.pumpAndSettle();
    expect(tester.widgetList<Text>(dialogText).map((text) => text.data), [
      '20 Cowries added',
      'Play AwaQuiz',
    ]);
    expect(claimCalls, 1);
    expect(awards, 1);
    await tester.tap(find.text('Play AwaQuiz'));
    await tester.pumpAndSettle();
    expect(plays, 1);
    expect(find.text('Claim 20 free Cowries'), findsNothing);
  });
}
