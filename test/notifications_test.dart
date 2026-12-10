import 'dart:convert';
import 'package:app_1212/main.dart';
import 'package:app_1212/notification_events.dart';
import 'package:app_1212/saved_search.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

void main() {
  setUp(() => setFixturePreferences({}));
  testWidgets('avatar retry and notification writes survive an app restart',
      (tester) async {
    final state = AppState()..signInWith('Test', userId: 'retry-user');
    setFixturePreferences({
      '1212_private_v2_retry-user': jsonEncode({
        'pendingWrites': {
          'avatar:upload': '/private/photo.jpg',
          'notification:message:chat:m1': {
            'id': 'message:chat:m1',
            'kind': 'message',
            'text': 'Hello',
            'targetId': 'chat',
            'source': {'messageId': 'm1'},
            'createdAt': '2026-12-07T00:00:00Z',
            'read': true
          }
        }
      })
    });
    await tester.pumpWidget(TwelveTwelveApp(initialState: state));
    await tester.pumpAndSettle();
    expect(state.pendingWrites.entries['avatar:upload']?.value,
        '/private/photo.jpg');
    expect(
        (state.pendingWrites.entries['notification:message:chat:m1']?.value
            as Map)['read'],
        true);
    state.signOut();
    expect(state.pendingWrites.entries, isEmpty);
    expect(state.notices, isEmpty);
  });
  testWidgets('Search and seller pages remain complete when Home is swap-only',
      (tester) async {
    final state = seedState();
    await tester.pumpWidget(TwelveTwelveApp(initialState: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看交換'));
    await tester.pumpAndSettle();
    expect(state.swapOnly, true);
    await tester.tap(find.text('搜尋'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Combi');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Combi BB 車'), findsOneWidget);
    expect(state.swapOnly, true);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SellerProfilePage(
                language: 'English',
                userId: 'parent-cherry',
                appState: state,
                backend: null,
                onOpenItem: (_) {},
                onChanged: () {}))));
    await tester.pumpAndSettle();
    expect(find.text('No active listings'), findsNothing);
    expect(find.text('Combi BB 車'), findsOneWidget);
  });
  testWidgets(
      'buyer is asked to request confirmation rather than promised immediate completion',
      (tester) async {
    final state = seedState()..signInWith('Test', userId: 'buyer');
    final c = Conversation.fromJson({
      ...seedState().conversations.first.toJson(),
      'buyerUserId': 'buyer',
      'sellerUserId': 'seller',
      'isCompleted': false
    });
    state.replaceConversations([c]);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ChatPage(
                language: 'English',
                conversation: c,
                appState: state,
                onComplete: () async => false))));
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ask owner to confirm completion'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This will mark'), findsNothing);
    expect(find.textContaining('owner'), findsWidgets);
  });
  testWidgets(
      'a full bookmark list warns without losing the oldest and submitted searches are recorded',
      (tester) async {
    final original =
        List.generate(20, (i) => SavedSearch(id: 'old-$i', query: 'old $i'));
    List<SavedSearch>? saved;
    SavedSearch? searched;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SearchPage(
                language: 'English',
                items: seedState().items,
                savedSearches: original,
                onSaveSearches: (v) => saved = v,
                onSearchPerformed: (v) => searched = v,
                onToggleFavorite: (_) {},
                onOpenItem: (_) {},
                onShowAll: () {},
                onShowSwap: () {}))));
    await tester.enterText(find.byType(TextField).first, 'new query');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(searched?.query, 'new query');
    expect(searched?.createdAt, isNotNull);
    await tester.tap(find.byKey(const ValueKey('save-search')));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.textContaining('20 saved searches'), findsOneWidget);
    expect(original.last.id, 'old-19');
    expect(
        searchSignature(
            const SavedSearch(id: 'a', query: 'car', ages: ['a', 'b'])),
        searchSignature(SavedSearch(
            id: 'b',
            query: 'car',
            ages: const ['b', 'a'],
            createdAt: DateTime.now())));
  });
  test('matching uses literal tokens, real filters and multiple stations', () {
    final item = {
      'title': 'Combi baby stroller',
      'category': '出行用品',
      'tradeType': 'sale',
      'ageRange': '6-9 個月',
      'station': '太古站',
      'meetingStations': ['太古', '沙田']
    };
    expect(
        matchesSearchNotice(
            const SavedSearch(id: 'a', query: 'baby stroller', station: '沙田'),
            item),
        true);
    expect(
        matchesSearchNotice(
            const SavedSearch(id: 'a', query: 'travel gear'), item),
        true);
    for (final s in [
      const SavedSearch(id: 'a', query: '['),
      const SavedSearch(id: 'a', query: 'stroller', trades: ['swap']),
      const SavedSearch(id: 'a', query: ''),
      const SavedSearch(id: 'a', query: 'stroller', region: '九龍')
    ]) {
      expect(matchesSearchNotice(s, item), false);
    }
  });
  test(
      'real item events deduplicate, honor opt-in and never alert for own searches',
      () {
    final state = seedState()..signInWith('Test', userId: 'buyer');
    state.mergePrivateProfile({
      'notificationPreferences': {'search_matches': true},
      'searchAlertsSince': '2026-12-06T00:00:00Z',
      'recentSearches': [const SavedSearch(id: 'q', query: 'Combi').toJson()]
    });
    final item = BabyItem.fromJson({
      ...seedState().allItems.firstWhere((v) => v.id == 'stroller').toJson(),
      'publishedAt': '2026-12-07T00:00:00Z'
    });
    state.discoverListingNotices([item]);
    state.discoverListingNotices([item]);
    expect(state.notices.keys, ['search_match:stroller']);
    state.readNotice('search_match:stroller');
    final otherPhone = AppNotice(
        id: 'search_match:stroller',
        kind: 'search_match',
        text: item.title,
        targetId: item.id,
        createdAt: DateTime.now(),
        readAt: DateTime.now(),
        persisted: true,
        source: const {'listingId': 'stroller'});
    state.mergeCloudNotices([otherPhone]);
    expect(state.unreadNoticeCount, 0);
    state.mergePrivateProfile({
      'notificationPreferences': {'search_matches': false}
    });
    state.notices.clear();
    state.discoverListingNotices([item]);
    expect(state.notices, isEmpty);
  });
  test(
      'group photo notices exclude own and pre-subscription messages and read only their own room',
      () {
    final state = seedState()..signInWith('Test', userId: 'buyer'),
        since = DateTime(2026, 12, 7);
    state.discoverCircleNotices(
        'room',
        [
          CircleMessage(
              id: 'old',
              senderUserId: 'seller',
              senderName: 'S',
              text: 'old',
              sentAt: since.subtract(const Duration(seconds: 1))),
          CircleMessage(
              id: 'mine',
              senderUserId: 'buyer',
              senderName: 'B',
              text: 'mine',
              sentAt: since),
          CircleMessage(
              id: 'photo',
              senderUserId: 'seller',
              senderName: 'S',
              text: '',
              photoPaths: const ['https://example.com/photo'],
              sentAt: since)
        ],
        since);
    expect(state.notices.keys, ['circle:room:photo']);
    expect(state.unreadMessageCount, 1);
    state.readCircleNotices('other');
    expect(state.unreadMessageCount, 1);
    state.readCircleNotices('room');
    expect(state.unreadMessageCount, 0);
    final restored = AppNotice.fromJson(state.notices.values.single.toJson());
    expect(restored.source['messageId'], 'photo');
  });
  testWidgets(
      'notification opens the correct item and exposes separate preferences',
      (tester) async {
    final state = seedState()..signInWith('Test', userId: 'buyer');
    state.addNotice(AppNotice(
        id: 'favorite_sold:item',
        kind: 'favorite_sold',
        text: 'Toy car',
        targetId: 'item',
        createdAt: DateTime.now(),
        source: const {'tradeType': 'sale'}));
    String? target;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: NotificationsPage(
                language: 'English',
                appState: state,
                onOpenConversation: (_) {},
                onOpenListings: () {},
                onChanged: () {},
                onOpenItem: (id) => target = id,
                onPreferenceChanged: (k, v) {}))));
    await tester.tap(find.text('Saved item sold'));
    await tester.pumpAndSettle();
    expect(target, 'item');
    expect(state.unreadNoticeCount, 0);
    await tester.tap(find.text('Notification settings'));
    await tester.pumpAndSettle();
    expect(find.text('New search matches'), findsOneWidget);
  });
  testWidgets(
      'an uncached chat notice delegates opening before marking it read',
      (tester) async {
    final state = AppState()..signInWith('Test', userId: 'buyer');
    final notice = AppNotice(
        id: 'message:chat:m1',
        kind: 'message',
        text: 'Hello',
        targetId: 'chat',
        createdAt: DateTime.now());
    state.addNotice(notice);
    String? openedTarget;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: NotificationsPage(
                language: 'English',
                appState: state,
                onOpenConversation: (_) => fail('The chat is not cached'),
                onOpenConversationNotice: (_, event) async {
                  openedTarget = event.targetId;
                },
                onOpenListings: () {},
                onChanged: () {}))));
    await tester.tap(find.text('New message'));
    await tester.pumpAndSettle();
    expect(openedTarget, 'chat');
    expect(state.readNoticeIds, isNot(contains(notice.id)));
  });

  testWidgets(
      'phone notification denial shows a settings shortcut and refreshes',
      (tester) async {
    final state = AppState()
      ..signInWith('Test', userId: 'buyer')
      ..updatePushPermission(AuthorizationStatus.denied);
    var settingsOpened = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: NotificationsPage(
                language: 'English',
                appState: state,
                onOpenConversation: (_) {},
                onOpenListings: () {},
                onChanged: () {},
                onPreferenceChanged: (_, __) {},
                onOpenNotificationSettings: () => settingsOpened = true))));
    await tester.tap(find.text('Notification settings'));
    await tester.pumpAndSettle();
    final shortcut = find.text('Open phone notification settings');
    await tester.scrollUntilVisible(shortcut, 200);
    expect(find.textContaining('disabled in system settings'), findsOneWidget);
    await tester.tap(shortcut);
    expect(settingsOpened, isTrue);
    state.updatePushPermission(AuthorizationStatus.authorized);
    await tester.pumpAndSettle();
    expect(shortcut, findsNothing);
  });
}
