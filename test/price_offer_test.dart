import 'dart:async';
import 'package:app_1212/main.dart';
import 'package:app_1212/saved_search.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

PriceOffer change(PriceOffer? before, PriceOfferAction action, String actor,
        {int? amount, bool available = true, bool completed = false}) =>
    nextPriceOffer(
        current: before,
        action: action,
        userId: actor,
        buyerId: 'buyer',
        sellerId: 'seller',
        askingCents: 38000,
        available: available,
        completed: completed,
        amountCents:
            amount ?? (action == PriceOfferAction.asking ? 38000 : null));
Conversation sale({PriceOffer? offer, bool completed = false}) => Conversation(
    id: 'sale-chat',
    parentName: 'Pat',
    buyerName: 'Pat',
    sellerName: 'Daisy',
    item: seedState().allItems.firstWhere((v) => v.tradeType == TradeType.sale),
    lastMessage: 'Hello',
    tag: '購買',
    buyerUserId: 'buyer',
    sellerUserId: 'seller',
    priceOffer: offer,
    isCompleted: completed,
    sellerConfirmedCompletion: completed);

void main() {
  setUp(() => setFixturePreferences({}));
  test('money parses exact cents and rejects invalid or oversized prices', () {
    expect(parseOfferCents('350.05'), 35005);
    expect(parseOfferCents(' 0.01 '), 1);
    expect(offerMoney(35005), 'HK\$350.05');
    expect(offerMoney(35000), 'HK\$350');
    for (final input in [
      '0',
      '-1',
      '1.001',
      '1e3',
      'NaN',
      '1,000',
      '1000000.01',
      ''
    ]) {
      expect(parseOfferCents(input), isNull, reason: input);
    }
  });
  test(
      'buyer offer, seller counter, buyer acceptance and cancellation respect turns',
      () {
    final first = change(null, PriceOfferAction.make, 'buyer', amount: 30050);
    expect(first.revision, 1);
    expect(() => change(first, PriceOfferAction.accept, 'buyer'),
        throwsStateError);
    expect(() => change(first, PriceOfferAction.accept, 'outsider'),
        throwsStateError);
    expect(
        () => change(first, PriceOfferAction.counter, 'buyer', amount: 32000),
        throwsStateError);
    final counter =
        change(first, PriceOfferAction.counter, 'seller', amount: 35000);
    expect(counter.proposerUserId, 'seller');
    expect(counter.revision, 2);
    final agreed = change(counter, PriceOfferAction.accept, 'buyer');
    expect(agreed.status, PriceOfferStatus.accepted);
    expect(agreed.amountCents, 35000);
    expect(() => change(agreed, PriceOfferAction.decline, 'seller'),
        throwsStateError);
    final cancelled = change(agreed, PriceOfferAction.cancel, 'buyer');
    expect(cancelled.status, PriceOfferStatus.cancelled);
    expect(
        change(cancelled, PriceOfferAction.asking, 'buyer').amountCents, 38000);
  });
  test(
      'asking-price request needs a seller acceptance; unavailable/finished trades reject offers',
      () {
    expect(() => change(null, PriceOfferAction.make, 'seller', amount: 30000),
        throwsStateError);
    expect(() => change(null, PriceOfferAction.make, 'buyer', amount: 38001),
        throwsArgumentError);
    final asking = change(null, PriceOfferAction.asking, 'buyer');
    expect(asking.status, PriceOfferStatus.pending);
    expect(() => change(null, PriceOfferAction.asking, 'buyer', amount: 30000),
        throwsStateError);
    expect(
        () =>
            change(asking, PriceOfferAction.accept, 'seller', available: false),
        throwsStateError);
    expect(
        () =>
            change(asking, PriceOfferAction.accept, 'seller', completed: true),
        throwsStateError);
    final declined = change(asking, PriceOfferAction.decline, 'seller');
    expect(() => change(declined, PriceOfferAction.accept, 'seller'),
        throwsStateError);
    expect(
        change(declined, PriceOfferAction.make, 'buyer', amount: 32000)
            .revision,
        3);
  });
  test(
      'offer survives caches and remote replacement without changing public listing price',
      () {
    final agreed = change(
        change(null, PriceOfferAction.make, 'buyer', amount: 30000),
        PriceOfferAction.accept,
        'seller');
    final c = sale(offer: agreed);
    final copy = Conversation.fromJson(
        Map<String, dynamic>.from(c.toJson(includeLocalState: true)));
    expect(copy.priceOffer!.amountCents, 30000);
    expect(copy.item.price, 380);
    expect(sale().toJson().containsKey('priceOffer'), false);
    final state = AppState()
      ..signInWith('Test', userId: 'buyer')
      ..replaceConversations([c]);
    state.mergeRemoteConversations([
      c.copyWith(priceOffer: change(agreed, PriceOfferAction.cancel, 'seller'))
    ]);
    expect(state.conversations.single.priceOffer!.status,
        PriceOfferStatus.cancelled);
    state.completeConversation(c.id);
    expect(state.conversations.single.isCompleted, false);
  });
  testWidgets(
      'search star is beside the input and toggles the same saved filters',
      (tester) async {
    var saved = <SavedSearch>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
                builder: (_, update) => SearchPage(
                    savedSearches: saved,
                    onSaveSearches: (v) => update(() => saved = v),
                    items: const [],
                    language: 'English',
                    onToggleFavorite: (_) {},
                    onOpenItem: (_) {},
                    onShowAll: () {},
                    onShowSwap: () {})))));
    expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('save-search')))
            .onPressed,
        isNull);
    await tester.enterText(find.byType(TextField), 'camera');
    await tester.pumpAndSettle();
    final star = find.byKey(const ValueKey('save-search'));
    expect(find.ancestor(of: star, matching: find.byType(SearchBar)),
        findsOneWidget);
    await tester.tap(star);
    await tester.pumpAndSettle();
    expect(saved.single.query, 'camera');
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    await tester.tap(star);
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
    expect(find.text('Save search'), findsNothing);
  });
  for (final language in ['English', '繁體中文']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'offer, visible sale action and composer fit at $language scale $scale',
          (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final first =
            change(null, PriceOfferAction.make, 'buyer', amount: 30000);
        final c = sale(offer: first);
        final state = AppState()
          ..signInWith('Test', userId: 'seller')
          ..replaceConversations([c]);
        await tester.pumpWidget(MaterialApp(
            home: SoftBackground(
                child: ChatPage(
                    language: language,
                    conversation: c,
                    appState: state,
                    onPriceOffer: (_, __, ___) async => true,
                    onComplete: () async => true))));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('offer-accept')), findsOneWidget);
        expect(find.byKey(const ValueKey('offer-decline')), findsOneWidget);
        expect(find.byKey(const ValueKey('offer-counter')), findsOneWidget);
        expect(find.byKey(const ValueKey('chat-mark-sold')), findsNothing);
        state.applyTradeUpdate(c.copyWith(
            priceOffer: change(first, PriceOfferAction.accept, 'seller')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('chat-mark-sold')), findsOneWidget);
        expect(find.byType(ChatInputBar), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets(
      'visible mark sold waits for acknowledgement, updates item, and opens rating in chat',
      (tester) async {
    final agreed = change(
        change(null, PriceOfferAction.make, 'buyer', amount: 32000),
        PriceOfferAction.accept,
        'seller');
    final c = sale(offer: agreed), ack = Completer<bool>();
    final state = AppState()
      ..signInWith('Test', userId: 'seller')
      ..replaceItems([c.item])
      ..replaceConversations([c]);
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: SoftBackground(
            child: ChatPage(
                language: 'English',
                appState: state,
                conversation: c,
                onComplete: () {
                  calls++;
                  return ack.future;
                }))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chat-mark-sold')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(find.text('Trade completed'), findsNothing);
    state.applyTradeUpdate(
        c.copyWith(isCompleted: true, sellerConfirmedCompletion: true));
    ack.complete(true);
    await tester.pumpAndSettle();
    expect(state.findItem(c.item.id)!.listingStatus, ListingStatus.completed);
    expect(find.text('Rate buyer'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-review')));
    await tester.pumpAndSettle();
    expect(calls, 2);
  });
  for (final uid in ['buyer', 'seller']) {
    testWidgets(
        '$uid can rate the other party from a completed chat independently',
        (tester) async {
      final c = sale(completed: true);
      final state = AppState()
        ..signInWith('Test', userId: uid)
        ..replaceConversations([c]);
      var reviews = 0;
      await tester.pumpWidget(MaterialApp(
          home: SoftBackground(
              child: ChatPage(
                  language: 'English',
                  appState: state,
                  conversation: c,
                  onComplete: () async {
                    reviews++;
                    return true;
                  }))));
      await tester.pumpAndSettle();
      expect(find.text(uid == 'buyer' ? 'Rate seller' : 'Rate buyer'),
          findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('chat-review')));
      await tester.pumpAndSettle();
      expect(reviews, 1);
      state.applyTradeUpdate(uid == 'buyer'
          ? c.copyWith(buyerRating: 0)
          : c.copyWith(sellerRating: 5));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-review')), findsNothing);
      expect(find.text('You have reviewed this trade'), findsOneWidget);
    });
  }
  testWidgets(
      'price dialog rejects excess precision and amount above the listing',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: PriceOfferDialog(language: 'English', askingCents: 38000))));
    for (final amount in ['400', '1.234', '-2']) {
      await tester.enterText(
          find.byKey(const ValueKey('offer-amount')), amount);
      await tester.tap(find.byKey(const ValueKey('submit-offer')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Enter a price above'), findsOneWidget);
    }
  });

  for (final uid in ['buyer', 'seller']) {
    testWidgets(
        '$uid submits a real review from the completed chat without returning to profile',
        (tester) async {
      final c = sale(completed: true);
      final state = AppState()
        ..signInWith('Test', userId: uid)
        ..replaceItems(
            [c.item.copyWith(listingStatus: ListingStatus.completed)])
        ..replaceConversations([c]);
      var confirmations = 0;
      await tester.pumpWidget(TwelveTwelveApp(
          initialState: state,
          confirmTrade: (value) async {
            confirmations++;
            return value;
          }));
      await tester.pumpAndSettle();
      await tester.tap(find.text('訊息'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(MessageTile));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('chat-review')));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewSheet), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('rate-zero')));
      await tester.enterText(
          find.byType(TextField).last, 'Actual handover review');
      await tester.ensureVisible(find.text('提交評價'));
      await tester.tap(find.text('提交評價'));
      await tester.pumpAndSettle();
      final updated = state.conversations.single;
      expect(updated.hasReviewFrom(uid), true);
      expect(updated.ratingReceivedBy(uid == 'buyer' ? 'seller' : 'buyer'), 0);
      expect(updated.hasReviewFrom(uid == 'buyer' ? 'seller' : 'buyer'), false);
      expect(confirmations, 0, reason: 'Reviewing must not repeat completion');
      expect(find.byType(ChatPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'sale details show offer and listed-price actions alongside normal chat at large text',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final c = sale(), state = AppState()..signInWith('Test', userId: 'buyer');
    await tester.pumpWidget(MaterialApp(
        home: ItemDetailPage(
            language: 'English',
            item: c.item,
            appState: state,
            sellerName: 'Daisy',
            isFollowingOwner: false,
            onToggleFollowOwner: () {},
            onToggleFavorite: () {},
            onCreateSwapOffer: (_, __, ___) {},
            onContact: () => c,
            onSendContactMessage: (_, __) {},
            onCompleteConversation: (_) async => false,
            onReport: () {},
            onPriceOffer: (_, __, ___) async => true)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('listing-make-offer')), findsOneWidget);
    expect(find.byKey(const ValueKey('listing-buy-asking')), findsOneWidget);
    expect(find.text('Contact seller'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final kind in ['購買', '售賣']) {
    testWidgets('$kind record keeps agreed price and opens the linked chat',
        (tester) async {
      final agreed = change(
          change(null, PriceOfferAction.make, 'buyer', amount: 32050),
          PriceOfferAction.accept,
          'seller');
      final c = sale(offer: agreed, completed: true);
      Conversation? opened;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: RecordPage(
                  language: 'English',
                  type: kind,
                  conversations: [c],
                  items: [
                    c.item.copyWith(listingStatus: ListingStatus.completed)
                  ],
                  onOpenConversation: (value) => opened = value))));
      await tester.pumpAndSettle();
      expect(find.text('HK\$320.50'), findsOneWidget);
      await tester.tap(find.text(c.item.title));
      await tester.pumpAndSettle();
      expect(opened?.id, c.id);
    });
  }
}
