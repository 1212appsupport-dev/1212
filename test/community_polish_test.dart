import 'dart:async';
import 'package:app_1212/main.dart';
import 'package:app_1212/account_cleanup.dart';
import 'package:app_1212/legal_documents.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

class CommunityFake extends Fake implements FirebaseBackend {
  @override
  final bool enabled = true;
  @override
  final String? userId = 'owner';
  final circle = StreamController<ParentCircle?>.broadcast();
  final actions = <CircleAction>[];
  String? editedName;
  final value = const ParentCircle(
      id: 'g',
      name: 'Nearby parents',
      ownerUserId: 'owner',
      isPublic: false,
      inviteCode: 'abcdefghijklmnopqrstuv',
      memberCount: 2,
      maxMembers: 100);
  @override
  Stream<ParentCircle?> watchCircle(String id) => circle.stream;
  @override
  Stream<List<String>> circleMembers(String id,
          {bool removed = false, int limit = 50}) =>
      Stream.value(removed ? [] : ['owner', 'one']);
  @override
  Future<Map<String, dynamic>?> loadPublicProfile(String uid) async =>
      {'name': 'Alex'};
  @override
  Future<void> manageCircle(String id, CircleAction action,
      {String? targetId, String? name, String? description}) async {
    actions.add(action);
    editedName = name;
    if (action == CircleAction.transfer) {
      circle.add(ParentCircle(
          id: 'g', name: value.name, ownerUserId: targetId!, memberCount: 2));
    }
  }
}

void main() {
  setUp(() => setFixturePreferences({}));
  test(
      'documents use the confirmed individual operator and contact in both languages',
      () {
    final config =
        jsonDecode(File('legal/config.json').readAsStringSync()) as Map;
    expect(config['operatorName'], legalOperatorName);
    expect(config['operatorType'], 'individual');
    expect(config['supportEmail'], legalSupportEmail);
    for (final lang in ['English', '繁體中文']) {
      for (final id in ['terms', 'privacy', 'safety']) {
        final text = legalDocument(id, lang).sections.join(' ');
        expect(text, contains('CHEUNG TIN CHAU JUSTIN'));
        expect(text, contains(legalSupportEmail));
        expect(text, isNot(contains('operator is awaiting confirmation')));
      }
    }
    expect(legalPublicationReady(config), true);
    expect(legalStoreReleaseReady(config), false);
    expect(config['accountDeletionReady'], false);
  });
  test('a failed push cleanup never prevents sign-out, cache or file cleanup',
      () async {
    expect(accountCleanupKey('first'), isNot(accountCleanupKey('second')));
    final ran = <String>[];
    final result = await runCleanupSteps({
      'push': () async {
        ran.add('push');
        throw StateError('permission-denied');
      },
      'auth': () async {
        ran.add('auth');
      },
      'cache': () async {
        ran.add('cache');
        throw StateError('disk');
      },
      'files': () async {
        ran.add('files');
      },
      'state': () async {
        ran.add('state');
      }
    });
    expect(ran, ['push', 'auth', 'cache', 'files', 'state']);
    expect(result, {'push', 'cache'});
  });
  test(
      'direct chats round-trip without listing or trade fields and cannot earn a rating or trade credit',
      () {
    final id = directChatId('one', 'two');
    expect(id, directChatId('two', 'one'));
    expect(directChatId('a', 'bc'), isNot(directChatId('ab', 'c')));
    final chat = Conversation(
        id: id,
        parentName: 'Alex',
        item: directChatContext,
        lastMessage: 'Hi',
        tag: '私訊',
        buyerUserId: 'one',
        sellerUserId: 'two',
        isDirectChat: true,
        originCircleId: 'g',
        messages: [
          ChatMessage(
              id: 'm',
              senderUserId: 'one',
              text: 'Hi',
              sentAt: DateTime(2026, 12, 8))
        ]);
    final data = chat.toJson();
    expect(data.containsKey('item'), false);
    expect(data.containsKey('priceOffer'), false);
    expect(data.containsKey('buyerRating'), false);
    final restored = Conversation.fromJson(Map<String, dynamic>.from(data));
    expect(restored.isDirectChat, true);
    expect(restored.copyWith(lastMessage: 'Reply').originCircleId, 'g');
    final state = AppState()
      ..signInWith('Test', userId: 'one')
      ..replaceConversations([restored]);
    state.completeConversation(id);
    expect(state.conversations.single.isCompleted, false);
    expect(
        state.reviewConversation(
            id, const ReviewResult(rating: 5, note: 'No trade')),
        false);
  });
  testWidgets(
      'standalone chat has a composer and no fake item, price or completion controls',
      (tester) async {
    final c = Conversation(
        id: directChatId('one', 'two'),
        parentName: 'Alex',
        buyerName: 'Jo',
        sellerName: 'Alex',
        item: directChatContext,
        lastMessage: 'Hi',
        tag: '私訊',
        buyerUserId: 'one',
        sellerUserId: 'two',
        isDirectChat: true,
        originCircleId: 'g');
    final state = AppState()
      ..signInWith('Test', userId: 'one')
      ..replaceConversations([c]);
    await tester.pumpWidget(MaterialApp(
        home: SoftBackground(
            child: ChatPage(
                language: 'English',
                appState: state,
                conversation: c,
                onComplete: () async => true,
                onPriceOffer: (_, __, ___) async => true))));
    await tester.pumpAndSettle();
    expect(find.byType(ChatInputBar), findsOneWidget);
    expect(find.byType(MiniItemCard), findsNothing);
    expect(find.byKey(const ValueKey('chat-mark-sold')), findsNothing);
    expect(find.byTooltip('More options'), findsNothing);
    expect(find.text('Alex'), findsOneWidget);
  });
  testWidgets('group member profile has an actionable private-message entry',
      (tester) async {
    var opened = false;
    final state = AppState()..signInWith('Test', userId: 'one');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SellerProfilePage(
                language: 'English',
                userId: 'two',
                appState: state,
                backend: null,
                onOpenItem: (_) {},
                onChanged: () {},
                onMessage: () => opened = true))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-message')));
    expect(opened, true);
  });
  testWidgets(
      'English mini item metadata translates platform labels rather than user titles',
      (tester) async {
    final item = seedState().allItems.last;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: MiniItemCard(language: 'English', item: item))));
    await tester.pumpAndSettle();
    expect(find.textContaining('可交換'), findsNothing);
    expect(find.textContaining('Swap'), findsOneWidget);
    expect(find.textContaining(item.title), findsOneWidget);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets(
        'group owner controls fit and transfer requires explicit confirmation at $scale',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final backend = CommunityFake();
      addTearDown(backend.circle.close);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: GroupManagementPage(
                  groupId: 'g',
                  language: 'English',
                  backend: backend,
                  currentUserId: 'owner'))));
      backend.circle.add(backend.value);
      await tester.pumpAndSettle();
      expect(find.text('Reset invite code'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Alex'));
      await tester.tap(find.byType(PopupMenuButton<CircleAction>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transfer ownership'));
      await tester.pumpAndSettle();
      expect(backend.actions, isEmpty);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(backend.actions, [CircleAction.transfer]);
      expect(find.textContaining('ownership transferred'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets(
        'support opens only an editable email draft with a copy fallback at $scale',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final calls = <MethodCall>[];
      const channel = MethodChannel('app_1212/support');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return false;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(const MaterialApp(
          home: Scaffold(body: SupportContactPage(language: 'English'))));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('email-support')));
      await tester.tap(find.byKey(const ValueKey('email-support')));
      await tester.pumpAndSettle();
      expect(calls.single.method, 'composeEmail');
      expect((calls.single.arguments as Map)['email'],
          '1212app.support@gmail.com');
      expect(
          find.textContaining('Could not open an email app'), findsOneWidget);
      expect(find.byKey(const ValueKey('copy-support-email')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
      'an offline deletion keeps a durable request and never claims it has synced',
      (tester) async {
    final state = seedState()..signInDemo();
    final item =
        state.allItems.first.copyWith(ownerUserId: state.currentUserId);
    state.replaceItems([item]);
    state.replaceConversations([]);
    await tester.pumpWidget(TwelveTwelveApp(initialState: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('我的刊登'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的刊登'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('刪除刊登'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('刪除'));
    await tester.pumpAndSettle();
    expect(
        state.pendingListings[item.id]!.listingStatus, ListingStatus.deleted);
    expect(find.textContaining('等待同步；其他人仍可能見到刊登'), findsOneWidget);
    expect(find.text('刊登已刪除並同步。'), findsNothing);
  });
}
