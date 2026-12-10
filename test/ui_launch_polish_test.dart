import 'fixtures.dart';
import 'dart:async';

import 'package:app_1212/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

BabyItem reviewItem(
        {List<String> photos = const [],
        String station = '太古站',
        String? swapWish}) =>
    BabyItem.fromJson({
      ...seedState().allItems.first.toJson(),
      'title': 'Test camera',
      'tradeType': 'sale',
      'price': 200,
      'photoPaths': photos,
      'station': station,
      'cleanliness': '需自行清潔',
      'swapWish': swapWish,
    });

Widget details(BabyItem item) => MaterialApp(
        home: SoftBackground(
            child: ItemDetailPage(
      language: 'English',
      item: item,
      sellerName: 'Pat',
      isFollowingOwner: false,
      onToggleFollowOwner: () {},
      onToggleFavorite: () {},
      onCreateSwapOffer: (_, __, ___) {},
      onContact: () => null,
      onSendContactMessage: (_, __) {},
      onCompleteConversation: (_) async => true,
      onReport: () {},
    )));

void main() {
  testWidgets(
      'detail contact actions and seller card fit enlarged English text',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(details(reviewItem(swapWish: 'Books')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Follow'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'AI suggestions stay readable with large English text and translated system labels',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      SmartSuggestionCard(
          language: 'English',
          category: '玩具',
          recognizedText: 'KIDS CAMERA',
          applied: true,
          onRefresh: () {})
    ]))));
    await tester.pumpAndSettle();
    expect(find.text('Toys'), findsOneWidget);
    expect(find.text('KIDS CAMERA'), findsOneWidget);
    expect(find.textContaining('HK\$'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['繁體中文', 'English']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'core layouts stay usable at 360px, $language and ${scale}x text',
          (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        setFixturePreferences(
            {'1212_signed_in_v1': true, '1212_language_v1': language});
        final t = AppText(language);
        await tester.pumpWidget(fixtureApp());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'home');
        await tester.tap(find.widgetWithText(
            NavigationDestination, t('搜尋', 'Search', '搜索')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'search');
        await tester.tap(find.text(t('篩選', 'Filter', '筛选')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'filters');
        await tester.tapAt(const Offset(5, 40));
        await tester.pumpAndSettle();
        await tester.tap(
            find.widgetWithText(NavigationDestination, t('刊登', 'Post', '刊登')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'post top');
        await tester.scrollUntilVisible(
            find.text(t('適合年齡 *', 'Suitable age *', '适合年龄 *')), 200,
            scrollable: find.byType(Scrollable).first);
        await Scrollable.ensureVisible(
            tester.element(find.text(t('適合年齡 *', 'Suitable age *', '适合年龄 *'))),
            alignment: .35);
        await tester.pumpAndSettle();
        await tester.tap(find.text(t('適合年齡 *', 'Suitable age *', '适合年龄 *')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'age choices');
        await tester.tap(find.text(t('0-3 個月', '0–3 months', '0-3 个月')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
            find.text(t('確認並預覽', 'Confirm and preview', '确认并预览')), 200,
            scrollable: find.byType(Scrollable).first);
        expect(tester.takeException(), isNull, reason: 'post bottom');
        await tester.tap(find.widgetWithText(
            NavigationDestination, t('訊息', 'Messages', '消息')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'messages');
        await tester.tap(find.text('Amy 媽媽'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'chat');
        Navigator.of(tester.element(find.byType(ChatPage))).pop();
        await tester.pumpAndSettle();
        await tester.tap(
            find.widgetWithText(NavigationDestination, t('我的', 'Me', '我的')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'profile');
      });
    }
  }

  setUp(() => setFixturePreferences({}));

  test('text and primary action colors retain readable contrast', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return (x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05));
    }

    expect(contrast(AppColors.action, Colors.white), greaterThanOrEqualTo(4.5));
    expect(
        contrast(AppColors.ink, AppColors.softPink), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.purpleInk, AppColors.softPurple),
        greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.green, Colors.white), greaterThanOrEqualTo(4.5));
    expect(
        contrast(AppColors.muted, AppColors.canvas), greaterThanOrEqualTo(4.5));
  });

  testWidgets(
      'details show only actual handover and condition without invented reviews',
      (tester) async {
    await tester.pumpWidget(details(reviewItem(station: '速遞到付')));
    await tester.pumpAndSettle();
    expect(find.textContaining('4.8'), findsNothing);
    expect(find.textContaining('Online'), findsNothing);
    expect(find.textContaining('pickup available'), findsNothing);
    expect(find.text('Offer swap'), findsNothing);
    expect(find.text('Follow'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Needs cleaning'), 180,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Needs cleaning'), findsOneWidget);
    expect(find.textContaining('no obvious stains'), findsNothing);
    expect(find.textContaining('Courier — recipient pays postage'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'all listing photos swipe and open a zoomable viewer at the selected photo',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(details(reviewItem(
        photos: const ['/missing/a.jpg', '/missing/b.jpg', '/missing/c.jpg'])));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
    final gallery = find.byKey(const ValueKey('item-photo-gallery'));
    await tester.drag(gallery, const Offset(-360, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(gallery);
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewerPage), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsWidgets);
    await tester.drag(
        find.descendant(
            of: find.byType(PhotoViewerPage), matching: find.byType(PageView)),
        const Offset(-360, 0));
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewerPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'an unmatched station search can be cleared without losing selections',
      (tester) async {
    List<String>? stations;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MultiStationSelector(
      language: 'English',
      value: const ['太古'],
      onChanged: (value) => stations = value,
    ))));
    await tester.tap(find.text('Meeting stations (choose several)'));
    await tester.pumpAndSettle();
    final search = find.byType(TextField);
    await tester.enterText(search, 'No such station');
    await tester.pumpAndSettle();
    expect(find.text('No stations found'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('No stations found'), findsNothing);
    expect(find.byType(CheckboxListTile), findsWidgets);
    await tester.tap(find.text('Use 1 stations'));
    await tester.pumpAndSettle();
    expect(stations, ['太古']);
  });

  testWidgets('home uses full-width grid photos and equally sized actions',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    final first = find.byType(ItemPhotoCard).first;
    final photo =
        find.descendant(of: first, matching: find.byType(AspectRatio)).first;
    expect(tester.getSize(photo).width, closeTo(173, 1));
    expect(tester.getSize(photo).height, closeTo(173, 1));
    expect(
        tester
            .getSize(find.ancestor(
                of: find.text('刊登物品'),
                matching: find.byWidgetPredicate((w) => w is FilledButton)))
            .height,
        tester
            .getSize(find.ancestor(
                of: find.text('查看交換'),
                matching: find.byWidgetPredicate((w) => w is OutlinedButton)))
            .height);
    expect(find.text('30 秒上架'), findsNothing);
  });

  testWidgets('English suggestions can be selected without another dropdown',
      (tester) async {
    setFixturePreferences({'1212_language_v1': 'English'});
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Search'));
    await tester.pumpAndSettle();
    expect(find.byType(ItemTile), findsNothing);
    await tester.enterText(find.byType(TextField), 'Toys');
    await tester.pumpAndSettle();
    expect(find.text('Suggestions'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Toys'));
    await tester.pumpAndSettle();
    expect(find.text('Suggestions'), findsNothing);
    expect(find.byType(ItemTile), findsWidgets);
    expect(
        find.byType(DropdownButton<String>), findsOneWidget); // Sorting only.
  });

  testWidgets(
      'a long age range list is fully reachable in the same selection sheet',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SelectableChoiceRow(
      language: 'English',
      label: 'Suitable age *',
      values: kAgeRanges,
      value: '18-24 個月',
      onChanged: (_) {},
    ))));
    await tester.tap(find.text('Suitable age *'));
    await tester.pumpAndSettle();
    final last = find.descendant(
        of: find.byType(BottomSheet), matching: find.text('Over 6 years'));
    await tester.scrollUntilVisible(last, 200,
        scrollable: find
            .descendant(
                of: find.byType(BottomSheet), matching: find.byType(Scrollable))
            .first);
    expect(last, findsOneWidget);
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });

  test(
      'the free boost slot is per owner, reserved while paused and consumed after completion',
      () {
    final state = seedState()..signInWith('test', userId: 'owner');
    final foreign = state.allItems.first.copyWith(
        id: 'foreign', ownerUserId: 'another-parent', isBoosted: true);
    state.replaceItems([foreign]);
    expect(state.canUseFreeBoost, isTrue);
    final own = foreign.copyWith(id: 'own', ownerUserId: 'owner');
    state.replaceItems([foreign, own]);
    expect(state.canUseFreeBoost, isFalse);
    state.updateListingStatus('own', ListingStatus.paused);
    expect(state.canUseFreeBoost, isFalse);
    state.updateListingStatus('own', ListingStatus.completed);
    expect(state.canUseFreeBoost, isFalse);
    state.updateListingStatus('own', ListingStatus.deleted);
    expect(state.canUseFreeBoost, isFalse);
  });

  test(
      'failed synchronization keeps the same messages for retry and confirms only after acknowledgement',
      () async {
    final state = seedState()..signInWith('test', userId: 'buyer');
    final conversation = state.addContactConversation(state.allItems.first);
    state.addChatMessage(conversation.id, 'Saturday?');
    List<ChatMessage> messages() =>
        state.conversations.firstWhere((c) => c.id == conversation.id).messages;
    final ids = messages().map((m) => m.id).toList();
    final ack = Completer<void>();
    final syncing =
        state.syncConversation(conversation.id, save: (_) => ack.future);
    expect(
        messages().every((m) => m.delivery == MessageDelivery.pending), isTrue);
    ack.completeError(StateError('offline'));
    expect(await syncing, isFalse);
    expect(
        messages().every((m) => m.delivery == MessageDelivery.failed), isTrue);
    final local = state.conversations
        .firstWhere((c) => c.id == conversation.id)
        .toJson(includeLocalState: true);
    expect(
        Conversation.fromJson(Map<String, dynamic>.from(local))
            .messages
            .last
            .delivery,
        MessageDelivery.failed);
    final wire =
        state.conversations.firstWhere((c) => c.id == conversation.id).toJson();
    expect(
        (wire['messages'] as List)
            .every((m) => !(m as Map).containsKey('localDelivery')),
        isTrue);
    expect(await state.syncConversation(conversation.id, save: (_) async {}),
        isTrue);
    expect(messages().map((m) => m.id), ids);
    expect(
        messages().every((m) => m.delivery == MessageDelivery.synced), isTrue);
  });

  test(
      'stale cloud snapshots keep the local outbox while server acknowledgement clears its pending state',
      () async {
    final state = seedState()..signInWith('test', userId: 'buyer');
    final c = state.addContactConversation(state.allItems.first);
    state.addChatMessage(c.id, 'New offline message');
    final local = state.conversations.firstWhere((v) => v.id == c.id);
    state.mergeRemoteConversations([c]);
    expect(state.conversations.single.messages, hasLength(2));
    expect(state.conversations.single.messages.last.delivery,
        MessageDelivery.local);
    state.mergeRemoteConversations([
      local.copyWith(
          messages: local.messages
              .map((m) => m.copyWith(delivery: MessageDelivery.synced))
              .toList())
    ]);
    expect(state.conversations.single.messages, hasLength(2));
    expect(
        state.conversations.single.messages
            .every((m) => m.delivery == MessageDelivery.synced),
        isTrue);
    state.mergeRemoteConversations([c]);
    expect(state.conversations.single.messages, hasLength(2));
    expect(state.conversations.single.messages.last.delivery,
        MessageDelivery.synced);
  });

  testWidgets(
      'chat hides unavailable media tools and exposes real local status and timestamps',
      (tester) async {
    final state = seedState()..signInWith('test', userId: 'buyer');
    final c = state.addContactConversation(state.allItems.first);
    state.addChatMessage(c.id, 'Hi there');
    await tester.pumpWidget(MaterialApp(
        home: SoftBackground(
            child: ChatPage(
                language: 'English', conversation: c, appState: state))));
    await tester.pumpAndSettle();
    expect(find.textContaining('Online'), findsNothing);
    expect(find.textContaining('within an hour'), findsNothing);
    expect(find.byIcon(Icons.mic_none), findsNothing);
    expect(find.byIcon(Icons.add_circle_outline), findsNothing);
    expect(find.text('Saved on this device'), findsWidgets);
    expect(
        find.text(messageTimeLabel(
            state.conversations.first.messages.last.sentAt!, 'English')),
        findsWidgets);
  });

  testWidgets(
      'failed messages expose a retry action without claiming to be read',
      (tester) async {
    var retried = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MessageDeliveryLabel(
                delivery: MessageDelivery.failed,
                language: 'English',
                onRetry: () async {
                  retried++;
                }))));
    await tester.tap(find.text('Sync pending · Retry'));
    await tester.pumpAndSettle();
    expect(retried, 1);
    expect(find.textContaining('Read'), findsNothing);
  });
}
