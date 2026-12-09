import 'dart:async';
import 'package:app_1212/main.dart';
import 'package:app_1212/saved_items.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fixtures.dart';

AppState account(String uid) => AppState()..signInWith('Test', userId: uid);
BabyItem toy() =>
    seedState().allItems.first.copyWith(id: 'real-toy', ownerUserId: 'seller');

void main() {
  testWidgets(
      'production never invents listings, chats or a cached-marker login',
      (tester) async {
    SharedPreferences.setMockInitialValues({'1212_signed_in_v1': true});
    await tester.pumpWidget(const TwelveTwelveApp());
    await tester.pumpAndSettle();
    expect(find.text('VTech 益智學習桌'), findsNothing);
    expect(find.text('Amy 媽媽'), findsNothing);
    await tester.tap(find.widgetWithText(NavigationDestination, '我的'));
    await tester.pumpAndSettle();
    expect(find.text('登入 1212'), findsOneWidget);
    expect(find.text('Test parent'), findsNothing);
  });

  test(
      'favorite isolation survives remote listing replacement and account switching',
      () {
    final a = account('a')..replaceItems([toy()]);
    a.toggleFavorite('real-toy');
    final backup = a.savedItems.toJson();
    a.replaceItems([toy().copyWith(isFavorite: false)]);
    expect(a.favorites.single.id, 'real-toy');
    expect(
        toy()
            .copyWith(isFavorite: true)
            .toCloudJson()
            .containsKey('isFavorite'),
        isFalse);
    a.signInWith('Test', userId: 'b');
    expect(a.favorites, isEmpty);
    a.signInWith('Test', userId: 'a');
    a.savedItems.restore(backup);
    a.mergeFavoriteIds([]);
    expect(a.favorites.single.id, 'real-toy');
  });

  test('favorite retry cannot acknowledge a newer toggle, even ABA', () {
    final saved = SavedItems()..toggle('toy');
    final first = Map.of(saved.changes);
    saved.toggle('toy');
    saved.toggle('toy');
    saved.acknowledge(first);
    expect(saved.changes, isNotEmpty);
    saved.merge([]);
    expect(saved.ids, contains('toy'));
    saved.toggle('toy');
    saved.merge(['toy']);
    expect(saved.ids, isEmpty);
  });

  test('failed listing survives cloud replacement, retry and app restart',
      () async {
    final state = account('seller');
    final item = toy();
    state.replaceItems([item]);
    state.queueListing(item);
    expect(
        await state.syncListing(
            item.id, (_) async => throw StateError('offline')),
        isFalse);
    state.replaceItems([]);
    expect(state.findItem(item.id), isNotNull);
    expect(state.listingSyncErrors, contains(item.id));
    final restored =
        BabyItem.fromJson(state.pendingListings[item.id]!.toJson());
    final next = account('seller')..queueListing(restored);
    next.replaceItems([]);
    expect(await next.syncListing(item.id, (v) async => v), isTrue);
    expect(next.pendingListings, isEmpty);
    expect(next.findItem(item.id), isNotNull);
  });

  test(
      'in-flight listing acknowledgement cannot erase a newer edit or cross accounts',
      () async {
    final state = account('seller');
    final item = toy();
    state.replaceItems([item]);
    state.queueListing(item);
    final done = Completer<BabyItem>();
    final job = state.syncListing(item.id, (_) => done.future);
    state.updateListingStatus(item.id, ListingStatus.paused);
    done.complete(item);
    await job;
    expect(state.pendingListings[item.id]!.listingStatus, ListingStatus.paused);
    final second = Completer<BabyItem>();
    final job2 = state.syncListing(item.id, (_) => second.future);
    state.signInWith('Test', userId: 'other');
    second.complete(item);
    await job2;
    expect(state.pendingListings, isEmpty);
    expect(state.conversations, isEmpty);
  });

  test(
      'swap decisions enforce roles, one decision and acceptance before completion',
      () {
    final buyer = account('buyer');
    final item = toy();
    final offer = buyer.addSwapOffer(
        item: item,
        offeredItem: 'Books',
        message: 'Clean books',
        photoPaths: ['/local/photo.jpg']);
    expect(offer.offeredPhotoPaths, ['/local/photo.jpg']);
    expect(offer.toJson()['offeredPhotoPaths'], isEmpty);
    expect(offer.toJson(includeLocalState: true)['offeredPhotoPaths'],
        ['/local/photo.jpg']);
    expect(buyer.decideSwap(offer.id, SwapStatus.accepted), isFalse);
    buyer.completeConversation(offer.id);
    expect(buyer.conversations.single.isCompleted, isFalse);
    final outsider = account('other')..replaceConversations([offer]);
    expect(outsider.decideSwap(offer.id, SwapStatus.declined), isFalse);
    final seller = account('seller')..replaceConversations([offer]);
    expect(seller.decideSwap(offer.id, SwapStatus.accepted), isTrue);
    expect(seller.decideSwap(offer.id, SwapStatus.declined), isFalse);
    seller.completeConversation(offer.id);
    expect(seller.conversations.single.isCompleted, isTrue);
    expect(
        () => buyer.addSwapOffer(item: item, offeredItem: ' ', message: 'hi'),
        throwsArgumentError);
  });

  test('declined and cancelled offers cannot produce review credit', () {
    final buyer = account('buyer');
    final offer =
        buyer.addSwapOffer(item: toy(), offeredItem: 'Books', message: 'Hello');
    expect(buyer.decideSwap(offer.id, SwapStatus.cancelled), isTrue);
    buyer.completeConversation(offer.id);
    expect(
        buyer.reviewConversation(
            offer.id, const ReviewResult(rating: 5, note: '')),
        isFalse);
    expect(buyer.completedCount, 0);
    expect(buyer.tradeLevel.badgeCount, 1);
  });

  testWidgets('swap draft starts empty and blocks missing required input',
      (tester) async {
    var submitted = false;
    await tester.pumpWidget(MaterialApp(
        home: SwapOfferPage(
            language: 'English',
            item: toy(),
            onSubmit: (_, __, ___) => submitted = true)));
    expect(find.text('木製積木一套'), findsNothing);
    await tester.tap(find.text('Send swap offer'));
    await tester.pump();
    expect(submitted, isFalse);
    expect(find.text('Enter your item and a message.'), findsOneWidget);
  });

  testWidgets(
      'notifications show real incoming events once and persist read markers',
      (tester) async {
    final state = account('buyer');
    final offer = state.addContactConversation(toy());
    state.mergeRemoteConversations([offer]);
    expect(state.notices, isEmpty);
    final reply = offer.copyWith(messages: [
      ...offer.messages,
      ChatMessage(
          id: 'reply',
          senderUserId: 'seller',
          text: 'Available',
          sentAt: DateTime.now())
    ]);
    state.mergeRemoteConversations([reply]);
    state.mergeRemoteConversations([reply]);
    expect(state.notices.length, 1);
    Conversation? opened;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: NotificationsPage(
                language: 'English',
                appState: state,
                onOpenConversation: (c) => opened = c,
                onOpenListings: () {},
                onChanged: () {}))));
    expect(find.text('Available'), findsOneWidget);
    await tester.tap(find.text('Available'));
    await tester.pump();
    expect(opened!.id, offer.id);
    expect(state.readNoticeIds, contains('message:${offer.id}:reply'));
    state.signOut();
    expect(state.notices, isEmpty);
  });
  testWidgets('removing a favorite updates the open favorites page immediately',
      (tester) async {
    final state = account('buyer')..replaceItems([toy()]);
    state.toggleFavorite('real-toy');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FavoritesPage(
                language: 'English',
                appState: state,
                items: state.favorites,
                onToggleFavorite: (item) => state.toggleFavorite(item.id)))));
    expect(find.text(toy().title), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pump();
    expect(find.text('No favorites yet'), findsOneWidget);
    expect(find.text(toy().title), findsNothing);
  });

  testWidgets('following list opens the selected user and can unfollow them',
      (tester) async {
    final state = account('buyer')..toggleFollowUser('seller');
    String? opened;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FollowingPage(
                language: 'English',
                appState: state,
                backend: null,
                onOpen: (id) => opened = id,
                onChanged: () {}))));
    await tester.tap(find.text('Seller'));
    expect(opened, 'seller');
    await tester.tap(find.text('Unfollow'));
    await tester.pump();
    expect(find.text('No followed users yet'), findsOneWidget);
  });

  testWidgets(
      'failed listing explains storage status and provides a working retry button',
      (tester) async {
    var retries = 0;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      ListingTile(
          language: 'English',
          item: toy(),
          hasReviewed: false,
          pendingSync: true,
          syncError: 'retry',
          onRetrySync: () => retries++,
          onStatusChanged: (_) {},
          onReview: () {},
          onEdit: () {},
          onDelete: () {})
    ]))));
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
    expect(find.text('Sync incomplete. Saved on this phone.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'publish result never claims cloud success while its upload is pending',
      (tester) async {
    final state = account('seller');
    final item = toy();
    state.replaceItems([item]);
    state.queueListing(item);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PublishSuccessPage(
                language: 'English',
                item: item,
                appState: state,
                onRetry: () {}))));
    expect(find.text('Saved — sync pending'), findsOneWidget);
    expect(find.text('Posted successfully'), findsNothing);
    await state.syncListing(item.id, (v) async => v);
    await tester.pump();
    expect(find.text('Posted successfully'), findsOneWidget);
  });

  test(
      'chat names and buying/selling roles depend on the signed-in participant',
      () {
    final c = Conversation(
        id: 'roles',
        parentName: 'Seller',
        item: toy(),
        lastMessage: 'Hello',
        tag: '購買',
        buyerUserId: 'buyer',
        sellerUserId: 'seller',
        buyerName: 'Alex',
        sellerName: 'Pat');
    expect(c.tradeRole('seller'), '售賣');
    expect(c.tradeRole('buyer'), '購買');
    expect(c.counterpartyName('seller', 'English'), 'Alex');
    expect(c.counterpartyName('buyer', 'English'), 'Pat');
    final restored = Conversation.fromJson(c.toJson());
    expect(restored.buyerName, 'Alex');
    expect(restored.sellerName, 'Pat');
  });
  test(
      'legacy recovery preserves only own missing posts and never overwrites newer cloud versions',
      () {
    final own = toy().copyWith(id: 'listing-local', ownerUserId: 'seller');
    final existing = own.copyWith(id: 'listing-already-cloud');
    final other = own.copyWith(id: 'listing-other', ownerUserId: 'other');
    final deleted = own.copyWith(
        id: 'listing-deleted', listingStatus: ListingStatus.deleted);
    final found = recoverLegacyListings(
        [own, existing, other, deleted, seedState().allItems.first],
        [existing.copyWith(listingStatus: ListingStatus.completed)],
        'seller');
    expect(found.map((v) => v.id), ['listing-local']);
  });
  test(
      'private favorites and local paths never leave the device through a chat snapshot',
      () {
    final item = BabyItem.fromJson({
      ...toy().copyWith(isFavorite: true).toJson(),
      'photoPaths': ['/private/local.jpg', 'https://example.invalid/photo.jpg']
    });
    final c = Conversation(
        id: 'private-snapshot',
        parentName: 'Seller',
        item: item,
        lastMessage: 'Hi',
        tag: '購買');
    final wire = c.toJson()['item'] as Map;
    expect(wire.containsKey('isFavorite'), isFalse);
    expect(wire['photoPaths'], ['https://example.invalid/photo.jpg']);
    expect((c.toJson(includeLocalState: true)['item'] as Map)['photoPaths'],
        hasLength(2));
  });
}
