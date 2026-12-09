import 'dart:async';
import 'package:app_1212/main.dart';
import 'package:app_1212/social_counts.dart';
import 'package:app_1212/reputation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('popularity never changes a completed-trade rating or experience level',
      () {
    final state = AppState();
    state.setReputation(UserReputation(completedItemIds: [
      'a'
    ], reviews: [
      const TransactionReview(
          id: 'a_s',
          itemId: 'a',
          conversationId: 'c',
          authorUserId: 'b',
          recipientUserId: 's',
          authorName: 'Pat',
          rating: 2,
          note: 'Late')
    ]));
    final level = state.tradeLevel.name('English');
    state.setFollowerCount(1200);
    expect(state.followerCount, 1200);
    expect(state.averageRating, 2);
    expect(state.completedCount, 1);
    expect(state.tradeLevel.name('English'), level);
    state.signOut();
    expect(state.followerCount, isNull);
  });
  test(
      'public counts contain aggregates without exposing a private follow list',
      () {
    final counts =
        SocialCounts.fromJson({'followerCount': 20, 'followingCount': 4});
    expect(counts.followers, 20);
    expect(counts.following, 4);
    expect(SocialCounts.fromJson({'followerCount': -9}).followers, 0);
  });
  testWidgets('own profile shows separate following and follower totals',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: ProfileSocialStats(
                following: 12, followers: 38, language: 'English'))));
    expect(find.text('12 Following'), findsOneWidget);
    expect(find.text('38 Followers'), findsOneWidget);
  });
  testWidgets(
      'public popularity updates from the cloud stream and never invents an unloaded count',
      (tester) async {
    final counts = StreamController<SocialCounts>();
    addTearDown(counts.close);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PublicFollowerCount(
                language: 'English', countsStream: counts.stream))));
    expect(find.text('— Followers'), findsOneWidget);
    counts.add(const SocialCounts(followers: 8));
    await tester.pumpAndSettle();
    expect(find.text('8 Followers'), findsOneWidget);
    counts.addError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('— Followers'), findsOneWidget);
  });
  test(
      'zero reviews are included in the average and stay separate from no reviews',
      () {
    TransactionReview review(String id, int score) => TransactionReview(
        id: id,
        itemId: id,
        conversationId: id,
        authorUserId: 'a',
        recipientUserId: 'b',
        authorName: 'Pat',
        rating: score,
        note: '');
    final rating = UserReputation(completedItemIds: [
      'a',
      'b'
    ], reviews: [
      review('a', 0),
      review('b', 5),
      review('bad', -1),
      review('bad2', 6)
    ]);
    expect(rating.average, 2.5);
    expect(rating.reviewCount, 2);
    expect(rating.starCount(0), 1);
    expect(rating.qualifyingCount, 1);
    expect(UserReputation(completedItemIds: [], reviews: []).average, isNull);
  });
  testWidgets('the review form can explicitly submit zero', (tester) async {
    ReviewResult? submitted;
    const item = BabyItem(
        id: 'x',
        title: 'Book',
        ageRange: '2-3 歲',
        condition: '九成新',
        station: '太古站',
        tradeType: TradeType.free,
        trustLine: '',
        sampleColor: Colors.white,
        sampleIcon: Icons.book);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReviewSheet(
                language: 'English',
                item: item,
                onSubmit: (value) async => submitted = value))));
    await tester.tap(find.byKey(const ValueKey('rate-zero')));
    await tester.pumpAndSettle();
    expect(find.text('0 / 5'), findsOneWidget);
    final button = find.text('Submit review');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(submitted?.rating, 0);
  });
  testWidgets('Uber-style average is displayed to one decimal place',
      (tester) async {
    final reviews = List.generate(
        5,
        (i) => TransactionReview(
            id: 'r$i',
            itemId: 'i$i',
            conversationId: 'c$i',
            authorUserId: 'b$i',
            recipientUserId: 'seller',
            authorName: 'Pat',
            rating: i == 4 ? 4 : 5,
            note: ''));
    final reputation = UserReputation(
        completedItemIds: List.generate(5, (i) => 'i$i'), reviews: reviews);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReputationSummary(
                language: 'English', reputation: reputation))));
    expect(find.text('4.8 / 5'), findsOneWidget);
  });
}
