import 'dart:async';
import 'dart:convert';
import 'package:app_1212/main.dart';
import 'package:app_1212/pending_writes.dart';
import 'package:app_1212/reputation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

BabyItem product(String id, String age,
        {String owner = 'seller',
        TradeType type = TradeType.swap,
        DateTime? time}) =>
    BabyItem.fromJson({
      ...seedState().allItems.first.toJson(),
      'id': id,
      'title': id,
      'ageRange': age,
      'ownerUserId': owner,
      'tradeType': type.name,
      'publishedAt': time?.toIso8601String()
    });
void main() {
  setUp(() => setFixturePreferences({}));
  test(
      'profile age ranks exact then adjacent ages in both recommendation and swap lists',
      () {
    final state = AppState()
      ..signInWith('Test', userId: 'parent')
      ..replaceItems([
        product('far', '6歲以上', owner: 'followed'),
        product('near', '12-18 個月'),
        product('exact', '18-24 個月'),
        product('sale', '18-24 個月', type: TradeType.sale)
      ]);
    state.toggleFollowUser('followed');
    state.setChildAgeRange('18-24 個月');
    expect(state.items.map((v) => v.id).take(2), contains('exact'));
    expect(state.items.indexWhere((v) => v.id == 'near'),
        lessThan(state.items.indexWhere((v) => v.id == 'far')));
    state.showSwapItemsOnly();
    expect(state.items.map((v) => v.id), ['exact', 'near', 'far']);
  });
  test(
      'profile age sync retains a pending choice and never leaks between accounts',
      () {
    final state = AppState()..signInWith('Test', userId: 'a');
    state.setChildAgeRange('18-24 個月');
    state.pendingWrites.put('profile:childAgeRange', '18-24 個月');
    state.mergePrivateProfile({'childAgeRange': '3-4 歲'});
    expect(state.childAgeRange, '18-24 個月');
    final sent = state.pendingWrites.entries['profile:childAgeRange']!;
    state.pendingWrites.acknowledge('profile:childAgeRange', sent.revision);
    state.mergePrivateProfile({'childAgeRange': '2-3 歲'});
    expect(state.childAgeRange, '2-3 歲');
    state.signInWith('Test', userId: 'b');
    expect(state.childAgeRange, isEmpty);
    expect(state.pendingWrites.entries, isEmpty);
  });
  test(
      'persistent writes retain report IDs and newer profile edits through restart and old acknowledgements',
      () {
    final queue = PendingWrites()
      ..put('profile:name', 'First')
      ..put('report:one', {'id': 'one', 'reason': 'Unsafe'});
    final old = queue.entries['profile:name']!;
    queue.put('profile:name', 'Second');
    queue.acknowledge('profile:name', old.revision);
    expect(queue.entries['profile:name']!.value, 'Second');
    final restored = PendingWrites()
      ..restore(
          Map<String, dynamic>.from(jsonDecode(jsonEncode(queue.toJson()))));
    expect((restored.entries['report:one']!.value as Map)['id'], 'one');
    expect(restored.entries['profile:name']!.value, 'Second');
  });
  test('follow mutations overlay an older cloud snapshot including unfollow',
      () {
    final state = AppState()..signInWith('Test', userId: 'a');
    state.toggleFollowUser('seller');
    state.replaceFollowedUsers([]);
    expect(state.followedUserIds, contains('seller'));
    state.toggleFollowUser('seller');
    state.replaceFollowedUsers(['seller']);
    expect(state.followedUserIds, isEmpty);
  });
  test('published time wins over ID and persists when editing', () {
    final older = product('z', '18-24 個月', time: DateTime.utc(2026, 12, 1)),
        newer = product('a', '18-24 個月', time: DateTime.utc(2026, 12, 7));
    final items = [older, newer]..sort(comparePublicationNewest);
    expect(items.first.id, 'a');
    expect(BabyItem.fromJson(newer.toJson()).publishedAt, newer.publishedAt);
    expect(newer.copyWith(isFavorite: true).publishedAt, newer.publishedAt);
  });
  test(
      'Hong Kong formatting and automatic/manual credential races are handled once',
      () {
    for (final input in ['91234567', '+852 9123 4567', '00852-9123-4567']) {
      expect(normalizeHongKongPhoneNumber(input), '+85291234567');
      expect(isHongKongPhoneNumber(normalizeHongKongPhoneNumber(input)), true);
    }
    expect(
        isHongKongPhoneNumber(normalizeHongKongPhoneNumber('+8613912345678')),
        false);
    final guard = PhoneLoginAttempt(), old = 1;
    expect(guard.start(), old);
    expect(guard.beginVerification(old), true);
    expect(guard.beginVerification(old), false);
    guard.releaseVerification();
    expect(guard.beginVerification(old), true);
    expect(guard.finish(old), true);
    expect(guard.finish(old), false);
    final next = guard.start();
    expect(guard.isCurrent(old), false);
    expect(guard.isCurrent(next), true);
    guard.cancel();
    expect(guard.isCurrent(next), false);
  });
  testWidgets(
      'recent sort is chronological even when an older owner is followed',
      (tester) async {
    final old = product('Camera old', '18-24 個月',
            owner: 'followed', time: DateTime.utc(2026, 12, 1)),
        recent = product('Camera recent', '18-24 個月',
            time: DateTime.utc(2026, 12, 7));
    final state = AppState()
      ..signInWith('Test', userId: 'viewer')
      ..replaceItems([old, recent])
      ..toggleFollowUser('followed');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SearchPage(
                items: state.items,
                language: 'English',
                onToggleFavorite: (_) {},
                onOpenItem: (_) {},
                onShowAll: () {},
                onShowSwap: () {}))));
    await tester.enterText(find.byType(TextField).first, 'Camera');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Camera recent')).dy,
        lessThan(tester.getTopLeft(find.text('Camera old')).dy));
  });
  testWidgets(
      'chat waits for acknowledgement and keeps completion available after failure',
      (tester) async {
    final ack = Completer<bool>();
    final c = Conversation.fromJson({
      ...seedState().conversations.first.toJson(),
      'buyerUserId': 'buyer',
      'sellerUserId': 'local-guest-user'
    });
    await tester.pumpWidget(MaterialApp(
        home: SoftBackground(
            child: ChatPage(
                language: '繁體中文',
                conversation: c,
                onComplete: () => ack.future))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chat-mark-sold')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('確認'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('交易已完成'), findsNothing);
    expect(find.text('確認中…'), findsOneWidget);
    ack.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('交易已完成'), findsNothing);
    expect(find.byTooltip('更多選項'), findsOneWidget);
  });
  testWidgets(
      'buyer request is visible and the owner still has a confirmation action',
      (tester) async {
    final state = AppState()..signInWith('Test', userId: 'seller');
    final item = product('toy', '18-24 個月');
    final c = Conversation(
        id: 'chat',
        parentName: 'Buyer',
        item: item,
        lastMessage: 'hello',
        tag: '售賣',
        buyerUserId: 'buyer',
        sellerUserId: 'seller',
        completionRequestedByBuyer: true);
    state.replaceConversations([c]);
    await tester.pumpWidget(MaterialApp(
        home: SoftBackground(
            child: ChatPage(
                language: 'English',
                appState: state,
                conversation: c,
                onComplete: () async => true))));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'The other person requested completion. Confirm the handover below.'),
        findsOneWidget);
    expect(find.byTooltip('More options'), findsOneWidget);
    expect(find.text('Trade completed'), findsNothing);
  });
  testWidgets(
      'review report action passes the real review while a hidden comment retains its star',
      (tester) async {
    const review = TransactionReview(
        id: 'toy_seller',
        itemId: 'toy',
        conversationId: 'chat',
        authorUserId: 'buyer',
        recipientUserId: 'seller',
        authorName: 'Pat',
        rating: 1,
        note: '',
        commentHidden: true);
    final rep = UserReputation(completedItemIds: ['toy'], reviews: [review]);
    String? reported;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      ReputationPanel(
          language: 'English',
          userId: 'seller',
          currentUserId: 'seller',
          reputationStream: Stream.value(rep),
          onRetry: () => Stream.value(rep),
          onReply: (_, __) async {},
          onReport: (r) => reported = r.id)
    ]))));
    await tester.pumpAndSettle();
    expect(find.text('1.0 / 5'), findsOneWidget);
    expect(
        find.text(
            'Comment hidden by an administrator; the star rating is retained.'),
        findsOneWidget);
    expect(find.text('Reply'), findsNothing);
    await tester.tap(find.byTooltip('Report review'));
    expect(reported, 'toy_seller');
  });
}
