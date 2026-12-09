import 'dart:async';
import 'package:app_1212/main.dart';
import 'package:app_1212/reputation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

TransactionReview review(String id, int stars,
        {String note = '', bool hidden = false}) =>
    TransactionReview(
        id: id,
        itemId: id,
        conversationId: 'chat-$id',
        authorUserId: 'buyer',
        recipientUserId: 'seller',
        authorName: 'Pat',
        rating: stars,
        note: note,
        hidden: hidden);
void main() {
  setUp(() => setFixturePreferences({}));
  test(
      'public performance includes low ratings while experience uses positive completed trades',
      () {
    final data = UserReputation(completedItemIds: [
      'a',
      'b',
      'a'
    ], reviews: [
      review('a', 5),
      review('b', 1),
      review('hidden', 5, hidden: true)
    ]);
    expect(data.average, 3);
    expect(data.reviewCount, 2);
    expect(data.completedCount, 2);
    expect(data.qualifyingCount, 1);
    expect(data.starCount(1), 1);
    expect(UserReputation(completedItemIds: [], reviews: []).average, isNull);
  });
  test(
      'meeting locations round trip and old single-station conversations keep compatible wire data',
      () {
    final original = seedState().allItems.first;
    final json = {
      ...original.toJson(),
      'ownerName': 'Daisy',
      'meetingStations': ['太古', '沙田']
    };
    final item = BabyItem.fromJson(json);
    expect(item.copyWith(isFavorite: true).meetingStations, ['太古', '沙田']);
    expect(BabyItem.fromJson(item.toCloudJson()).effectiveMeetingStations,
        ['太古', '沙田']);
    expect(item.handoverText('English'), contains('Sha Tin'));
    final legacy = BabyItem.fromJson({...original.toJson()}
      ..remove('ownerName')
      ..remove('meetingStations'));
    expect(legacy.effectiveMeetingStations, ['太古']);
    expect(legacy.toCloudJson().containsKey('ownerName'), false);
    expect(legacy.toCloudJson().containsKey('meetingStations'), false);
  });
  test(
      'one free boost is never restored by completion, deletion or empty cloud value',
      () {
    final state = seedState()..signInWith('Test', userId: 'owner');
    state.markFreeBoostUsed('old');
    state.markFreeBoostUsed(null);
    state.replaceItems([]);
    expect(state.canUseFreeBoost, false);
  });
  testWidgets('exchange shortcut returns to every available item',
      (tester) async {
    final state = seedState();
    await tester.pumpWidget(TwelveTwelveApp(initialState: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看交換'));
    await tester.pumpAndSettle();
    expect(state.swapOnly, true);
    expect(find.text('查看全部'), findsOneWidget);
    await tester.tap(find.text('查看全部'));
    await tester.pumpAndSettle();
    expect(state.swapOnly, false);
    expect(find.text('查看交換'), findsOneWidget);
  });
  testWidgets('multiple stations can be selected across regions and retained',
      (tester) async {
    var values = ['太古'];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MultiStationSelector(
                language: 'English',
                value: values,
                onChanged: (v) => values = v))));
    await tester.tap(find.text('Meeting stations (choose several)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sha Tin');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Sha Tin Station'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use 2 stations'));
    await tester.pumpAndSettle();
    expect(values, ['太古', '沙田']);
    expect(tester.takeException(), isNull);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('public reputation fits small screens at text scale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ListView(children: [
        ReputationSummary(
            language: 'English',
            reputation: UserReputation(
                completedItemIds: ['a', 'b'],
                reviews: [review('a', 5), review('b', 1)]))
      ]))));
      await tester.pumpAndSettle();
      expect(find.text('3.0 / 5'), findsOneWidget);
      expect(find.text('2 transaction reviews'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('a new account has no invented five star rating', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReputationSummary(
                language: 'English',
                reputation:
                    UserReputation(completedItemIds: [], reviews: [])))));
    await tester.pumpAndSettle();
    expect(find.text('— / 5'), findsOneWidget);
    expect(find.text('Moon · Level 1 · 0 completed trades'), findsOneWidget);
  });
  testWidgets('seller name updates directly without opening another profile',
      (tester) async {
    final profiles = StreamController<Map<String, dynamic>?>();
    addTearDown(profiles.close);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PublicSellerName(
                profileStream: profiles.stream,
                fallback: 'Seller',
                language: 'English'))));
    profiles.add({'name': 'Daisy Chan'});
    await tester.pumpAndSettle();
    expect(find.text('Daisy Chan'), findsOneWidget);
    expect(find.text('Seller'), findsNothing);
    profiles.add({'name': 'Daisy'});
    await tester.pumpAndSettle();
    expect(find.text('Daisy'), findsOneWidget);
  });
  testWidgets('public comments load and the recipient can send a response',
      (tester) async {
    String? sent;
    final data = UserReputation(
        completedItemIds: ['a'],
        reviews: [review('a', 1, note: 'Late handover')]);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      ReputationPanel(
          language: 'English',
          userId: 'seller',
          currentUserId: 'seller',
          reputationStream: Stream.value(data),
          onRetry: () => Stream.value(data),
          onReply: (r, note) async {
            sent = note;
          })
    ]))));
    await tester.pumpAndSettle();
    expect(find.text('Late handover'), findsOneWidget);
    expect(find.text('1.0 / 5'), findsOneWidget);
    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sorry for the delay.');
    await tester.tap(find.widgetWithText(TextButton, 'Reply').last);
    await tester.pumpAndSettle();
    expect(sent, 'Sorry for the delay.');
    expect(tester.takeException(), isNull);
  });
}
