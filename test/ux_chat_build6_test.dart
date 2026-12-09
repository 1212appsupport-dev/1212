import 'dart:async';
import 'package:app_1212/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

class SafetyFake extends Fake implements FirebaseBackend {
  SafetyFake({this.block = const PeerBlockState()});
  PeerBlockState block;
  bool changed = false;
  String? reportReason;
  @override
  bool get enabled => true;
  @override
  String? get userId => 'me';
  @override
  Stream<PeerBlockState> watchPeerBlock(String peer) => Stream.value(block);
  @override
  Future<void> setPeerBlocked(String peer, String name, bool blocked) async {
    changed = true;
    block = PeerBlockState(byMe: blocked);
  }

  @override
  Future<void> reportChatSafety(
      {required String target,
      required String reason,
      String scope = 'user',
      String sourceId = '',
      String messageId = '',
      int messageIndex = -1}) async {
    reportReason = reason;
  }
}

void main() {
  setUp(() => setFixturePreferences({}));
  test(
      'photo outbox persists local files privately and adopts confirmed scoped paths',
      () {
    const local = ChatMessage(
        id: 'm1',
        senderUserId: 'me',
        text: 'Photo',
        photoPaths: ['/phone/photo.jpg'],
        delivery: MessageDelivery.failed);
    expect((local.toJson()['photoPaths'] as List), isEmpty);
    expect((local.toJson(includeLocalState: true)['photoPaths'] as List),
        ['/phone/photo.jpg']);
    final restored = ChatMessage.fromJson(local.toJson(includeLocalState: true),
        legacySender: 'me');
    expect(restored.photoPaths, local.photoPaths);
    expect(restored.delivery, MessageDelivery.failed);
    final path = 'chat_photos/me/chat/m1/${'a' * 64}.jpg';
    expect(validPrivatePhotoPath(path, 'chat', 'me', 'm1'), true);
    expect(validPrivatePhotoPath(path, 'other', 'me', 'm1'), false);
    expect(validPrivatePhotoPath(path, 'chat', 'other', 'm1'), false);
    expect(
        validPrivatePhotoPath(
            'https://example.test/photo.jpg', 'chat', 'me', 'm1'),
        false);
    final remote =
        local.copyWith(photoPaths: [path], delivery: MessageDelivery.synced);
    expect(
        mergeChatMessages(
                [remote], [local.copyWith(delivery: MessageDelivery.synced)])
            .single
            .photoPaths,
        [path]);
    final chat = Conversation(
        id: directChatId('me', 'other'),
        parentName: 'Other',
        item: directChatContext,
        lastMessage: '',
        tag: '私訊',
        isDirectChat: true,
        buyerUserId: 'me',
        sellerUserId: 'other');
    final state = AppState()
      ..signInWith('Me', userId: 'me')
      ..replaceConversations([chat]);
    state.addChatPhotos(chat.id, ['/phone/photo.jpg']);
    expect(state.conversations.single.messages.single.photoPaths,
        ['/phone/photo.jpg']);
    expect(state.conversations.single.messages.single.delivery,
        MessageDelivery.local);
  });
  testWidgets('blocked chat retains history but disables composing and photos',
      (tester) async {
    final backend = SafetyFake(block: const PeerBlockState(byPeer: true));
    final chat = Conversation(
        id: directChatId('me', 'other'),
        parentName: 'Other',
        item: directChatContext,
        lastMessage: 'History',
        tag: '私訊',
        isDirectChat: true,
        buyerUserId: 'me',
        sellerUserId: 'other',
        messages: [
          const ChatMessage(id: 'm1', senderUserId: 'other', text: 'History')
        ]);
    final state = AppState()
      ..signInWith('Me', userId: 'me')
      ..replaceConversations([chat]);
    await tester.pumpWidget(MaterialApp(
        home: ChatPage(
            language: 'English',
            backend: backend,
            appState: state,
            conversation: chat)));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, false);
    expect(find.byKey(const ValueKey('add-private-photo')), findsNothing);
    expect(find.textContaining('Private messages are blocked'), findsOneWidget);
  });
  testWidgets('block requires confirmation and report requires a reason',
      (tester) async {
    final backend = SafetyFake();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ChatSafetyMenu(
                backend: backend,
                language: 'English',
                peer: 'other',
                name: 'Other'))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chat-safety-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block private messages'));
    await tester.pumpAndSettle();
    expect(backend.changed, false);
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(backend.changed, true);
    await tester.tap(find.byKey(const ValueKey('chat-safety-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report user'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Submit'))
            .onPressed,
        isNull);
    await tester.enterText(find.byKey(const ValueKey('safety-report-reason')),
        'Unwanted messages');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(backend.reportReason, 'Unwanted messages');
    expect(find.text('Report submitted to administrators.'), findsOneWidget);
  });
  testWidgets(
      'English preview translates condition and omits irrelevant courier station',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: PublishPreviewPage(
      language: 'English',
      draft: const DraftListing(
          title: 'Camera',
          category: '玩具',
          tradeType: TradeType.sale,
          condition: '九成新',
          handover: '速遞到付',
          station: '太古',
          description: 'Camera',
          photoPaths: [],
          ageRange: '18-24 個月',
          cleanliness: '已清潔',
          price: 200),
      onPublish: () async {},
    )));
    expect(find.textContaining('九成新'), findsNothing);
    expect(find.textContaining('Tai Koo Station'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('English listing management translates system metadata',
      (tester) async {
    final item = seedState().items.first;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListingTile(
      language: 'English',
      item: item,
      hasReviewed: false,
      onStatusChanged: (_) {},
      onReview: () {},
      onEdit: () {},
      onDelete: () {},
    ))));
    expect(find.text(item.meta), findsNothing);
    expect(item.meta, contains(RegExp(r'[\u4e00-\u9fff]')));
    expect(tester.takeException(), isNull);
  });
  testWidgets('Search station picker matches English and Chinese station names',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SearchPage(
      items: seedState().items,
      language: 'English',
      onToggleFavorite: (_) {},
      onOpenItem: (_) {},
      onShowAll: () {},
      onShowSwap: () {},
    ))));
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Territories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MTR station'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Sha Tin');
    await tester.pumpAndSettle();
    expect(find.text('Sha Tin Station'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '沙田');
    await tester.pumpAndSettle();
    expect(find.text('Sha Tin Station'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('long private chat opens at latest messages', (tester) async {
    final chat = Conversation(
        id: directChatId('me', 'other'),
        parentName: 'Other',
        item: directChatContext,
        lastMessage: 'latest message 49',
        tag: '私訊',
        buyerUserId: 'me',
        sellerUserId: 'other',
        isDirectChat: true,
        originCircleId: 'g',
        messages: List.generate(
            50,
            (i) => ChatMessage(
                id: 'm$i',
                senderUserId: 'other',
                text: i == 49 ? 'latest message 49' : 'old message $i',
                sentAt: DateTime(2026, 12, 8, 10, i))));
    final state = AppState()
      ..signInWith('Me', userId: 'me')
      ..replaceConversations([chat]);
    await tester.pumpWidget(MaterialApp(
        home: ChatPage(
            language: 'English', appState: state, conversation: chat)));
    await tester.pumpAndSettle();
    expect(find.text('old message 0').hitTestable(), findsNothing);
    expect(find.text('latest message 49').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'reading earlier messages keeps position until new-message prompt is tapped',
      (tester) async {
    final chat = Conversation(
        id: directChatId('me', 'other'),
        parentName: 'Other',
        item: directChatContext,
        lastMessage: 'line 39',
        tag: '私訊',
        isDirectChat: true,
        buyerUserId: 'me',
        sellerUserId: 'other',
        messages: List.generate(
            40,
            (i) => ChatMessage(
                id: 'm$i',
                senderUserId: 'other',
                text: 'line $i',
                sentAt: DateTime(2026, 12, 9, 10, i))));
    final state = AppState()
      ..signInWith('Me', userId: 'me')
      ..replaceConversations([chat]);
    await tester.pumpWidget(MaterialApp(
        home: ChatPage(
            language: 'English', appState: state, conversation: chat)));
    await tester.pumpAndSettle();
    final position =
        tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('line 0').hitTestable(), findsOneWidget);
    state.replaceConversations([
      chat.copyWith(messages: [
        ...chat.messages,
        const ChatMessage(
            id: 'new', senderUserId: 'other', text: 'Newest reply')
      ], lastMessage: 'Newest reply')
    ]);
    await tester.pumpAndSettle();
    expect(find.text('line 0').hitTestable(), findsOneWidget);
    expect(find.byKey(const ValueKey('new-private-messages')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('new-private-messages')));
    await tester.pumpAndSettle();
    expect(find.text('Newest reply').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('publish button prevents duplicate submissions', (tester) async {
    var calls = 0;
    final pending = Completer<void>();
    await tester.pumpWidget(MaterialApp(
        home: PublishPreviewPage(
      language: 'English',
      draft: const DraftListing(
          title: 'Camera',
          category: '玩具',
          tradeType: TradeType.sale,
          condition: '九成新',
          handover: '面交',
          station: '太古',
          description: 'Camera',
          photoPaths: [],
          ageRange: '18-24 個月',
          cleanliness: '已清潔',
          price: 200),
      onPublish: () {
        calls++;
        return pending.future;
      },
    )));
    await tester.tap(find.text('Publish'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('confirm-publish')));
    await tester.pump();
    expect(calls, 1);
    pending.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
