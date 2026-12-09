import 'fixtures.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app_1212/main.dart';

void main() {
  setUp(() {
    setFixturePreferences({});
  });

  test('hides paused and completed listings from public lists', () {
    final state = seedState();

    state.updateListingStatus('learning-table', ListingStatus.paused);
    state.updateListingStatus('stroller', ListingStatus.completed);

    expect(state.items.map((item) => item.id), ['wood-blocks']);
    expect(state.allItems.map((item) => item.id),
        containsAll(['learning-table', 'stroller', 'wood-blocks']));
  });

  test('soft deletes listings without removing data', () {
    final state = seedState();

    state.deleteListing('learning-table');

    expect(
        state.findItem('learning-table')?.listingStatus, ListingStatus.deleted);
    expect(
        state.items.map((item) => item.id), isNot(contains('learning-table')));
    expect(state.allItems.map((item) => item.id), contains('learning-table'));
    expect(state.conversations.map((conversation) => conversation.item.id),
        contains('learning-table'));
  });

  test('prioritizes items matching child age range', () {
    final state = seedState();

    state.setChildAgeRange('2-3 歲');

    expect(state.items.first.id, 'wood-blocks');
  });

  test('prioritizes selected age before followed parents', () {
    final state = seedState();
    final stroller = state.findItem('stroller')!;

    state.setChildAgeRange('2-3 歲');
    state.toggleFollowOwner(stroller);

    expect(state.items.first.id, 'wood-blocks');
    expect(state.followingCount, 1);
  });

  test('round-trips item and conversation local data', () {
    final state = seedState();
    final item = state.allItems.first.copyWith(isFavorite: false);
    final conversation = state.conversations.first.copyWith(
      lastMessage: '測試訊息',
      messages: const [
        ChatMessage(senderUserId: 'buyer-1', text: '第一句'),
        ChatMessage(senderUserId: 'seller-1', text: '測試訊息'),
      ],
    );

    final restoredItem = BabyItem.fromJson(item.toJson());
    final restoredConversation = Conversation.fromJson(conversation.toJson());

    expect(restoredItem.id, item.id);
    expect(restoredItem.photoPaths, item.photoPaths);
    expect(restoredItem.ownerUserId, item.ownerUserId);
    expect(restoredConversation.lastMessage, '測試訊息');
    expect(restoredConversation.messages.last.text, '測試訊息');
    expect(restoredConversation.messages.last.senderUserId, 'seller-1');
    expect(restoredConversation.buyerUserId, conversation.buyerUserId);

    final legacyConversation = Conversation.fromJson({
      ...conversation.toJson(),
      'messages': ['舊格式訊息'],
    });
    expect(legacyConversation.messages.single.text, '舊格式訊息');
    expect(legacyConversation.messages.single.senderUserId,
        conversation.buyerUserId);
  });

  test('chat messages retain sender identity and time', () {
    final state = seedState()..signInWith('Google');
    final conversation = state.addContactConversation(state.allItems.first);
    state.addChatMessage(conversation.id, '我想約星期六交收');

    final sent = state.conversations.first.messages.last;
    expect(sent.text, '我想約星期六交收');
    expect(sent.senderUserId, state.currentUserId);
    expect(sent.sentAt, isNotNull);
  });

  test('two local accounts can publish, contact, and exchange messages', () {
    final seller = seedState()..signInWith('Test', userId: 'seller-a');
    final buyer = seedState()..signInWith('Test', userId: 'buyer-b');
    final outsider = seedState()..signInWith('Test', userId: 'other-c');

    final listing = seller.addListing(const DraftListing(
      title: '木製玩具',
      category: '玩具',
      tradeType: TradeType.sale,
      condition: '九成新',
      handover: '面交',
      station: '太古',
      description: '配件齊全',
      photoPaths: [],
      ageRange: '2-3 歲',
      cleanliness: '已清潔',
      price: 50,
    ));
    buyer.replaceItems(seller.allItems
        .map((item) => BabyItem.fromJson(item.toJson()))
        .toList());
    expect(buyer.findItem(listing.id)?.ownerUserId, 'seller-a');

    final conversation =
        buyer.addContactConversation(buyer.findItem(listing.id)!);
    buyer.addChatMessage(conversation.id, '星期六可以交收嗎？');
    seller.replaceConversations(buyer.conversations
        .map((chat) => Conversation.fromJson(chat.toJson()))
        .toList());
    expect(seller.conversations.first.messages.last.text, '星期六可以交收嗎？');
    seller.addChatMessage(conversation.id, '可以，太古站見。');
    buyer.replaceConversations(seller.conversations
        .map((chat) => Conversation.fromJson(chat.toJson()))
        .toList());
    expect(buyer.conversations.first.messages.last.senderUserId, 'seller-a');
    expect(buyer.conversations.first.messages.last.text, '可以，太古站見。');

    outsider.replaceConversations(buyer.conversations.toList());
    outsider.addChatMessage(conversation.id, '唔應該送出');
    expect(outsider.conversations.first.messages.last.text, '可以，太古站見。');
  });

  test('merges messages sent from stale views without losing either reply', () {
    final time = DateTime(2026, 12, 3, 12);
    final first = ChatMessage(
        id: 'buyer-1', senderUserId: 'buyer', text: '想要', sentAt: time);
    final buyerReply = ChatMessage(
        id: 'buyer-2',
        senderUserId: 'buyer',
        text: '星期六得嗎？',
        sentAt: time.add(const Duration(seconds: 1)));
    final sellerReply = ChatMessage(
        id: 'seller-1',
        senderUserId: 'seller',
        text: '得',
        sentAt: time.add(const Duration(seconds: 2)));

    final merged = mergeChatMessages(
        [first, sellerReply], [first, buyerReply, buyerReply]);
    expect(merged.map((message) => message.text), ['想要', '星期六得嗎？', '得']);

    final conversation = Conversation.fromJson({
      ...seedState().conversations.first.toJson(),
      'lastMessage': '舊預覽',
      'messages': [sellerReply.toJson(), first.toJson(), buyerReply.toJson()],
    });
    expect(conversation.lastMessage, '得');
    expect(conversation.messages.map((message) => message.text),
        ['想要', '星期六得嗎？', '得']);
  });

  test(
      'two participants using the same old message id both keep their messages',
      () {
    final messages = mergeChatMessages([
      const ChatMessage(id: 'same-time', senderUserId: 'buyer', text: 'A'),
    ], [
      const ChatMessage(id: 'same-time', senderUserId: 'seller', text: 'B'),
    ]);
    expect(messages.map((message) => message.text), ['A', 'B']);
    expect(newChatMessageId('buyer'), isNot(newChatMessageId('buyer')));
  });

  test('offline replay only sends unsaved own messages, preserving their order',
      () {
    const saved = ChatMessage(id: '1', senderUserId: 'buyer', text: 'saved');
    const foreign = ChatMessage(id: '2', senderUserId: 'seller', text: 'reply');
    const first =
        ChatMessage(id: '2', senderUserId: 'buyer', text: 'offline 1');
    const second =
        ChatMessage(id: '3', senderUserId: 'buyer', text: 'offline 2');
    expect(
        unsyncedOwnMessages(
            [saved, foreign, first, second, second], [saved, foreign], 'buyer'),
        [first, second]);
  });

  test('photo labels suggest only recognizable baby item categories', () {
    expect(suggestFromImageLabels(['Toy', 'Indoor'])?.category, '玩具');
    expect(suggestFromImageLabels(['Baby stroller'])?.category, '出行用品');
    expect(suggestFromImageLabels(['Book'])?.category, '書本教材');
    expect(suggestFromImageLabels(['Sky', 'Person']), isNull);
  });

  testWidgets('photo recognition uses the native image channel',
      (tester) async {
    const channel = MethodChannel('app_1212/photo_recognition');
    String? receivedPath;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      receivedPath = (call.arguments as Map)['path'] as String;
      return ['Toy', 'Indoor'];
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    final labels = await recognizePhotoLabels('/tmp/toy.jpg');
    expect(receivedPath, '/tmp/toy.jpg');
    expect(suggestFromImageLabels(labels)?.category, '玩具');
  });

  testWidgets('parent circle chat does not imply local messages are shared',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: ParentCirclesPage(language: '繁體中文', backend: null),
      ),
    ));

    expect(find.textContaining('請先登入，先可以建立、加入同使用群組'), findsOneWidget);
    expect(find.byKey(const ValueKey('create-circle')), findsNothing);
  });

  test(
      'renaming a profile survives serialization without altering the account identity',
      () {
    final state = seedState()..signInDemo();
    final uid = state.currentUserId;
    state.updateProfileName('  Justin 爸爸  ');
    final restored = AccountProfile.fromJson(state.accountProfile!.toJson());
    expect(restored.name, 'Justin 爸爸');
    expect(restored.userId, uid);
    state.updateProfileName('   ');
    expect(state.profileName, 'Justin 爸爸');
    expect(suggestFromImageLabels(['Toy', 'text:KIDS CAMERA'])?.title, '兒童相機');
  });

  testWidgets('search is empty until a keyword or filter is selected',
      (tester) async {
    await tester.pumpWidget(fixtureApp());
    await tester.tap(find.text('搜尋'));
    await tester.pumpAndSettle();
    expect(find.text('VTech 益智學習桌'), findsNothing);
    expect(find.text('Combi BB 車'), findsNothing);
    expect(find.textContaining('輸入關鍵字'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'BB');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Combi BB 車'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ItemTile, 'Combi BB 車'), findsOneWidget);
  });

  testWidgets(
      'profile edits names, removes friends and persists the Home photo layout',
      (tester) async {
    setFixturePreferences({'1212_signed_in_v1': true});
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('好友'), findsNothing);
    expect(find.textContaining('好評交易升級'), findsNothing);
    expect(find.textContaining('次四星或以上好評'), findsNothing);
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar).first);
    expect(avatar.radius, 58);
    expect(tester.getSize(find.byType(LevelBadgeRow)).width, lessThan(100));
    expect(find.text('暫未有評價'), findsNothing);
    expect(find.text('編輯名稱'), findsNothing);
    await tester.tap(find.byTooltip('編輯名稱'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '爸爸 Justin');
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();
    expect(find.text('爸爸 Justin'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('large-photo-setting')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('雙欄大圖'));
    await tester.pumpAndSettle();
    expect(
        (await SharedPreferences.getInstance()).getBool('1212_large_photos_v1'),
        isTrue);
    await tester.tap(find.text('首頁'));
    await tester.pumpAndSettle();
    expect(find.byType(ItemPhotoCard), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('new listing has no demo product or made-up description',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PublishPage(
                language: 'English',
                canUseFreeBoost: true,
                onPreview: (_) {}))));
    expect(find.text('VTech 益智學習桌'), findsNothing);
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.first.controller!.text, isEmpty);
    expect(find.byType(PhotoSlots), findsOneWidget);
    expect(tester.getTopLeft(find.byType(PhotoSlots)).dy,
        greaterThan(tester.getTopLeft(find.byType(PhotoFirstCard)).dy));
    expect(tester.getTopLeft(find.byType(PhotoSlots)).dy,
        lessThan(tester.getTopLeft(find.byType(TextField).first).dy));
  });

  test('group models retain privacy, capacity and full state', () {
    final code = newCircleInviteCode();
    expect(RegExp(r'^[A-Za-z0-9_-]{22}$').hasMatch(code), isTrue);
    expect(newCircleInviteCode(), isNot(code));
    final group = ParentCircle.fromJson('private', {
      'name': 'School mums',
      'isPublic': false,
      'maxMembers': 1000,
      'memberCount': 1000,
      'ownerUserId': 'owner',
      'inviteCode': code
    });
    expect(group.isPublic, isFalse);
    expect(group.isFull, isTrue);
    expect(group.inviteCode, code);
    expect(kCircleMemberLimits, [100, 1000]);
  });

  testWidgets('creation collects private visibility and member limit',
      (tester) async {
    (String, String, bool, int)? result;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => FilledButton(
                    onPressed: () async {
                      result =
                          await showCreateParentGroupDialog(context, '繁體中文');
                    },
                    child: const Text('Create'))))));
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'School mums');
    await tester.tap(find.text('私人'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('100 人'));
    await tester.pumpAndSettle();
    expect(find.text('1000 人'), findsWidgets);
    expect(find.text('200 人'), findsNothing);
    await tester.tap(find.text('1000 人').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('建立並加入'));
    await tester.pumpAndSettle();
    expect(result, ('School mums', '', false, 1000));
    expect(tester.takeException(), isNull);
  });

  test('round-trips account profile for future migration', () {
    final profile = AccountProfile(
      userId: 'local-apple-user',
      name: 'Michelle 媽媽',
      signInMethod: 'Apple',
      lastActiveAt: DateTime(2026, 9, 9),
      avatarUrl: 'https://example.com/avatar.jpg',
      familySurvey: const {
        'caregiverRole': 'mom',
        'childrenCount': '2',
        'reusableItemsRange': '6-10',
      },
    );

    final restored = AccountProfile.fromJson(profile.toJson());

    expect(restored.userId, 'local-apple-user');
    expect(restored.signInMethod, 'Apple');
    expect(restored.name, 'Michelle 媽媽');
    expect(restored.avatarUrl, 'https://example.com/avatar.jpg');
    expect(restored.familySurvey?['childrenCount'], '2');
    expect(
      kMtrStationsByRegion.values.expand((stations) => stations).toSet().length,
      99,
    );
  });

  test('phone sign-in accepts Hong Kong numbers only', () {
    expect(isHongKongPhoneNumber('+852 9123 4567'), isTrue);
    expect(isHongKongPhoneNumber('+852-2123-4567'), isTrue);
    expect(isHongKongPhoneNumber('+1 415 555 0123'), isFalse);
    expect(isHongKongPhoneNumber('+852 1234567'), isFalse);
  });

  test('stores item reports for admin review', () {
    final state = seedState();

    final report = state.reportItem(state.allItems.first, '衛生問題');

    expect(state.reports.single.id, report.id);
    expect(state.reports.single.reason, '衛生問題');
    expect(state.reports.single.itemId, state.allItems.first.id);
  });

  test('blocks current user from protected actions', () {
    final state = seedState()..signInWith('Apple');

    state.blockUser(state.currentUserId);

    expect(state.isCurrentUserBlocked, isTrue);
  });

  testWidgets('admin reports page shows stored reports',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = seedState();
    state.reportItem(state.allItems.first, '疑似危險用品');

    Future<void> pumpAdminPage() async {
      await tester.pumpWidget(MaterialApp(
        home: SoftBackground(
          child: AdminReportsPage(
            language: '繁體中文',
            reports: state.reports,
            items: state.allItems,
            conversations: state.conversations,
            blockedUserIds: state.blockedUserIds,
            onBlockItem: (item) =>
                state.updateListingStatus(item.id, ListingStatus.blocked),
            onRestoreItem: (item) =>
                state.updateListingStatus(item.id, ListingStatus.active),
            onBlockUser: state.blockUser,
            onUnblockUser: state.unblockUser,
          ),
        ),
      ));
    }

    await pumpAdminPage();

    expect(find.text('管理員後台'), findsOneWidget);
    expect(find.text('刊登管理'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('舉報紀錄'), 300);
    expect(find.text('原因：疑似危險用品'), findsOneWidget);
    await tester.ensureVisible(find.text('下架物品'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('下架物品'));
    expect(state.allItems.first.listingStatus, ListingStatus.blocked);
    await pumpAdminPage();
    await tester.scrollUntilVisible(find.text('舉報紀錄'), 300);
    await tester.ensureVisible(find.text('恢復物品'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('恢復物品'));
    expect(state.allItems.first.listingStatus, ListingStatus.active);
    await tester.ensureVisible(find.text('停權刊登者'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('停權刊登者'));
    expect(state.blockedUserIds, contains(state.allItems.first.ownerUserId));
    expect(state.blockedUserIds,
        isNot(contains(state.reports.single.reporterUserId)));
    await pumpAdminPage();
    await tester.scrollUntilVisible(find.text('舉報紀錄'), 300);
    await tester.ensureVisible(find.text('解除刊登者停權'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('解除刊登者停權'));
    expect(state.blockedUserIds,
        isNot(contains(state.allItems.first.ownerUserId)));
  });

  test('builds notifications from current local state', () {
    final state = seedState();
    state.updateListingStatus('learning-table', ListingStatus.paused);
    state.updateListingStatus('stroller', ListingStatus.completed);

    final listingUpdates = state.allItems
        .where((item) => item.listingStatus != ListingStatus.active)
        .map((item) => item.listingStatusLabel);

    expect(state.conversations.length, 2);
    expect(listingUpdates, containsAll(['已暫停', '已售出']));
  });

  test('marks completed listing as reviewed by current user', () {
    final state = seedState();

    state.updateListingStatus('stroller', ListingStatus.completed);
    state.markReviewed('stroller');

    expect(state.findItem('stroller')?.isReviewed, isTrue);
    expect(state.reviewCount, 0);
  });

  test('only four star or higher received reviews count for achievement', () {
    final state = seedState();

    state.markReviewed('stroller', rating: 3, note: '物品乾淨');

    expect(state.findItem('stroller')?.isReviewed, isTrue);
    expect(state.findItem('stroller')?.reviewRating, 3);
    expect(state.findItem('stroller')?.reviewNote, '物品乾淨');
    expect(state.reviewCount, 0);

    state.markReceivedReview('stroller', rating: 5, note: '交收準時');

    expect(state.findItem('stroller')?.receivedReviewRating, 5);
    expect(state.findItem('stroller')?.receivedReviewNote, '交收準時');
    expect(state.reviewCount, 0);
  });

  test('maps review count to achievement badges', () {
    final state = seedState();
    state.signInWith('test', userId: 'seller');

    expect(state.reviewCount, 0);
    expect(state.completedCount, 0);
    expect(state.achievementLabel, '1 個月亮');

    List<Conversation> ratedTrades(int count) => List.generate(count, (i) {
          final item = state.allItems.first
              .copyWith(id: 'rated-item-$i', ownerUserId: 'seller');
          return Conversation(
            id: 'rated-trade-$i',
            parentName: '買家',
            item: item,
            lastMessage: '交易已完成',
            tag: '售賣',
            buyerUserId: 'buyer-$i',
            sellerUserId: 'seller',
            isCompleted: true,
            buyerRating: 4,
          );
        });

    state.replaceConversations(ratedTrades(24));
    expect(state.reviewCount, 24);
    expect(state.completedCount, 24);
    expect(state.achievementLabel, '5 個月亮');

    state.replaceConversations(ratedTrades(25));
    expect(state.achievementLabel, '1 粒星星');
    expect(state.achievementAssetPath, 'assets/images/star_levels.jpeg');
  });

  test(
      'completion is participant-only and idempotent, and long reviews are rejected',
      () {
    final state = seedState()..signInWith('test', userId: 'seller');
    final item = state.allItems.first.copyWith(ownerUserId: 'seller');
    final trade = Conversation(
        id: 'completion',
        parentName: 'Buyer',
        item: item,
        lastMessage: 'Ready',
        tag: '售賣',
        buyerUserId: 'buyer',
        sellerUserId: 'seller');
    state.replaceConversations([trade]);
    state.signInWith('test', userId: 'outsider');
    state.completeConversation(trade.id);
    expect(state.conversations, isEmpty);
    state.signInWith('test', userId: 'seller');
    state.replaceConversations([trade]);
    state.completeConversation(trade.id);
    state.completeConversation(trade.id);
    expect(state.conversations.single.messages, hasLength(1));
    expect(state.findItem(item.id)!.listingStatus, ListingStatus.completed);
    expect(
        state.reviewConversation(
            trade.id, ReviewResult(rating: 4, note: 'x' * 1001)),
        isFalse);
    expect(
        state.reviewConversation(
            trade.id, const ReviewResult(rating: 4, note: 'Good')),
        isTrue);
  });

  test('allows only one completed participant review per transaction', () {
    final state = seedState()..signInWith('test', userId: 'seller');
    final seed = state.conversations.first;
    final conversation = Conversation(
      id: 'eligible-review',
      parentName: seed.parentName,
      item: seed.item,
      lastMessage: '交易已完成',
      tag: '售賣',
      buyerUserId: 'buyer',
      sellerUserId: 'seller',
      isCompleted: true,
    );
    state.replaceConversations([conversation]);

    expect(
        state.reviewConversation(
            conversation.id, const ReviewResult(rating: 4, note: '準時交收')),
        isTrue);
    expect(
        state.reviewConversation(
            conversation.id, const ReviewResult(rating: 5, note: '改評價')),
        isFalse);
    expect(state.reviewCount, 0);
    expect(state.conversations.single.ratingReceivedBy('buyer'), 4);
  });

  test('boosted listing moves to top and remains consumed after completion',
      () {
    final state = seedState();

    final boosted = state.addListing(const DraftListing(
      title: '置頂玩具',
      category: '玩具',
      tradeType: TradeType.free,
      condition: '九成新',
      handover: '面交',
      station: '太古',
      description: '',
      photoPaths: [],
      ageRange: '6-9 個月',
      cleanliness: '已清潔',
      isBoosted: true,
    ));

    expect(state.items.first.id, boosted.id);
    expect(state.canUseFreeBoost, isFalse);

    state.updateListingStatus(boosted.id, ListingStatus.completed);

    expect(state.canUseFreeBoost, isFalse);
  });

  test('editing a listing updates the existing item', () {
    final state = seedState();

    state.updateListingFromDraft(
      'learning-table',
      const DraftListing(
        title: '已改名玩具',
        category: '書本教材',
        tradeType: TradeType.swap,
        condition: '全新未用（無包裝）',
        handover: '面交',
        station: '沙田',
        description: '已清潔，可交換。',
        photoPaths: [],
        ageRange: '2-3 歲',
        cleanliness: '已清潔',
        isBoosted: false,
        swapWish: '書本教材：圖書',
      ),
    );

    final item = state.findItem('learning-table')!;
    expect(item.title, '已改名玩具');
    expect(item.station, '沙田站');
    expect(item.tradeType, TradeType.swap);
    expect(item.swapWish, '書本教材：圖書');
  });

  test('completing a conversation completes listing without another free boost',
      () {
    final state = seedState();
    final boosted = state.addListing(const DraftListing(
      title: '置頂玩具',
      category: '玩具',
      tradeType: TradeType.sale,
      condition: '九成新',
      handover: '面交',
      station: '太古',
      description: '已清潔。',
      photoPaths: [],
      ageRange: '2-3 歲',
      cleanliness: '已清潔',
      isBoosted: true,
      price: 80,
    ));
    final conversation = state.addContactConversation(boosted);

    state.completeConversation(conversation.id);

    expect(state.findItem(boosted.id)?.listingStatus, ListingStatus.completed);
    expect(state.conversations.first.lastMessage, '交易已完成');
    expect(state.canUseFreeBoost, isFalse);
  });

  testWidgets('purchase records only show completed conversations',
      (WidgetTester tester) async {
    final state = seedState();
    final item = state.allItems.first;
    final conversation = state.addContactConversation(item);

    await tester.pumpWidget(MaterialApp(
      home: SoftBackground(
        child: RecordPage(
          language: '繁體中文',
          type: '購買',
          conversations: state.conversations,
          items: state.allItems,
        ),
      ),
    ));

    expect(find.text(item.title), findsNothing);

    state.completeConversation(conversation.id);
    await tester.pumpWidget(MaterialApp(
      home: SoftBackground(
        child: RecordPage(
          language: '繁體中文',
          type: '購買',
          conversations: state.conversations,
          items: state.allItems,
        ),
      ),
    ));

    expect(find.text(item.title), findsOneWidget);
    expect(find.text('交易完成'), findsOneWidget);
  });

  testWidgets('sales records show saved review note',
      (WidgetTester tester) async {
    final state = seedState();
    state.updateListingStatus('stroller', ListingStatus.completed);
    state.markReceivedReview('stroller', rating: 5, note: '交收準時、物品乾淨');

    await tester.pumpWidget(MaterialApp(
      home: SoftBackground(
        child: RecordPage(
          language: '繁體中文',
          type: '售賣',
          conversations: state.conversations,
          items: state.allItems,
        ),
      ),
    ));

    expect(find.text('收到評價 · 5 星 · 交收準時、物品乾淨'), findsOneWidget);
  });

  test('keeps item category and hygiene restriction', () {
    const item = BabyItem(
      id: 'bottle',
      title: '全新奶樽',
      category: '餵食用品',
      ageRange: '6-9 個月',
      condition: '全新未拆',
      station: '太古站',
      tradeType: TradeType.free,
      trustLine: '全新未拆',
      sampleColor: AppColors.softBlue,
      sampleIcon: Icons.local_drink_outlined,
      cleanliness: '全新未拆',
    );

    final restored = BabyItem.fromJson(item.toJson());

    expect(restored.category, '餵食用品');
    expect(restored.isHygieneRestricted, isTrue);
  });

  testWidgets('ignores broken local data instead of crashing',
      (WidgetTester tester) async {
    setFixturePreferences({
      '1212_items_v1': 'not-json',
      '1212_conversations_v1': '{"bad": true}',
      '1212_language_v1': 'Unknown',
      '1212_child_age_range_v1': 'wrong',
    });

    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();

    expect(find.text('快速搵啱用嘅 BB 好物'), findsNothing);
  });

  testWidgets('shows the 1212 home screen', (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());

    expect(find.text('快速搵啱用嘅 BB 好物'), findsNothing);
    expect(find.text('精選好物'), findsOneWidget);
    expect(find.byType(AgeRecommendationPill), findsNothing);
    expect(find.text('刊登物品'), findsOneWidget);
    expect(find.text('查看交換'), findsOneWidget);
    expect(find.text('首頁'), findsOneWidget);
    expect(find.text('搜尋'), findsOneWidget);
    expect(find.text('刊登'), findsOneWidget);
  });

  testWidgets('blocks publish and messages until sign in',
      (WidgetTester tester) async {
    setFixturePreferences({'1212_signed_in_v1': false});

    await tester.pumpWidget(fixtureApp());

    await tester.tap(find.text('刊登'));
    await tester.pumpAndSettle();

    expect(find.text('請先登入'), findsOneWidget);
    expect(find.byType(PublishPage), findsNothing);

    await tester.tap(find.text('稍後'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('訊息'));
    await tester.pumpAndSettle();

    expect(find.text('請先登入'), findsOneWidget);
  });

  testWidgets('failed Firebase login keeps the user signed out',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());

    await tester.tap(find.text('我的'));
    await tester.pump();

    expect(find.text('訪客爸媽'), findsOneWidget);

    await tester.tap(find.text('使用 Apple 登入'));
    await tester.pump();

    expect(find.text('訪客爸媽'), findsOneWidget);
    expect(find.text('Michelle 媽媽'), findsNothing);
    expect(find.text('未能完成登入，請檢查網絡後再試。'), findsOneWidget);
  });

  testWidgets('shows default message conversations',
      (WidgetTester tester) async {
    setFixturePreferences({'1212_signed_in_v1': true});
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('訊息'));
    await tester.pumpAndSettle();

    expect(find.text('Amy 媽媽'), findsOneWidget);
    expect(find.text('Cherry 媽媽'), findsOneWidget);

    await tester.tap(find.text('購買').first);
    await tester.pump();

    expect(find.text('Amy 媽媽'), findsOneWidget);
    expect(find.text('Cherry 媽媽'), findsNothing);

    await tester.tap(find.text('售賣').first);
    await tester.pump();

    expect(find.text('Amy 媽媽'), findsNothing);
    expect(find.text('Cherry 媽媽'), findsOneWidget);
  });

  testWidgets('search page shows all age filters', (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());

    await tester.tap(find.text('搜尋'));
    await tester.pump();
    await tester.tap(find.text('篩選'));
    await tester.pumpAndSettle();

    expect(find.text('0-3 個月'), findsOneWidget);
    expect(find.text('12-18 個月'), findsOneWidget);
    expect(find.text('6 歲以上'), findsOneWidget);
    expect(find.text('港鐵站附近'), findsNothing);
  });

  testWidgets('search page filters by trade type', (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());

    await tester.tap(find.text('搜尋'));
    await tester.pump();
    await tester.tap(find.text('篩選'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('出售').last);
    await tester.tap(find.text('套用篩選'));
    await tester.pumpAndSettle();

    expect(find.text('出售'), findsOneWidget);
    expect(find.text('1 件相符物品'), findsOneWidget);
    expect(find.text('清除篩選'), findsOneWidget);
    expect(find.text('Combi BB 車'), findsOneWidget);
    expect(find.text('VTech 益智學習桌'), findsNothing);

    await tester.tap(find.text('清除篩選'));
    await tester.pump();

    expect(find.textContaining('輸入關鍵字'), findsOneWidget);
    expect(find.text('Combi BB 車'), findsNothing);
  });

  testWidgets('search page filters by one compact selector',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());

    await tester.tap(find.text('搜尋'));
    await tester.pump();
    await tester.tap(find.text('篩選'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('可交換').last);
    await tester.ensureVisible(find.text('2-3 歲').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('2-3 歲').last);
    await tester.ensureVisible(find.text('套用篩選'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('套用篩選'));
    await tester.pumpAndSettle();

    expect(find.text('木製積木一套'), findsOneWidget);
    expect(find.text('Combi BB 車'), findsNothing);
  });

  testWidgets('search page picks MTR station in second layer',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());

    await tester.tap(find.text('搜尋'));
    await tester.pump();
    await tester.tap(find.text('篩選'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('新界'));
    await tester.pump();
    await tester.tap(find.text('港鐵站'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '沙田');
    await tester.pumpAndSettle();
    await tester.tap(find.text('沙田站'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('套用篩選'));
    await tester.pumpAndSettle();

    expect(find.text('Combi BB 車'), findsOneWidget);
    expect(find.text('VTech 益智學習桌'), findsNothing);
  });

  testWidgets('search page suggests similar terms while typing',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());

    await tester.tap(find.text('搜尋'));
    await tester.pump();
    await tester.enterText(find.byType(SearchBar), '沙田');
    await tester.pump();

    expect(find.text('搜尋建議'), findsOneWidget);
    await tester.tap(find.text('沙田站').last);
    await tester.pumpAndSettle();

    expect(find.text('Combi BB 車'), findsOneWidget);
    expect(find.text('VTech 益智學習桌'), findsNothing);
  });

  testWidgets('search page has compact sort selector',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());

    await tester.tap(find.text('搜尋'));
    await tester.pump();
    await tester.tap(find.text('最近刊登'));
    await tester.pumpAndSettle();
    expect(find.text('價錢高至低'), findsWidgets);
    await tester.tap(find.text('免費／交換優先').last);
    await tester.pumpAndSettle();

    expect(find.text('免費／交換優先'), findsOneWidget);
  });

  testWidgets('publish page marks required fields and blocks incomplete submit',
      (WidgetTester tester) async {
    setFixturePreferences({'1212_signed_in_v1': true});
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('刊登'));
    await tester.pumpAndSettle();

    expect(find.text('標題 *'), findsOneWidget);
    expect(find.text('類別 *'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('確認並預覽'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('確認並預覽'));
    await tester.pump();

    expect(find.text('請先加入至少 1 張相片'), findsOneWidget);
    expect(find.text('預覽發布'), findsNothing);
  });

  testWidgets('shows notification center from current data',
      (WidgetTester tester) async {
    await tester.pumpWidget(fixtureApp());

    await tester.tap(find.text('我的'));
    await tester.pump();
    await tester.drag(find.byType(ListView).first, const Offset(0, -520));
    await tester.pump();

    expect(find.text('通知中心'), findsWidgets);
  });

  testWidgets('chat asks before completing transaction',
      (WidgetTester tester) async {
    final conversation = Conversation.fromJson({
      ...seedState().conversations.first.toJson(),
      'buyerUserId': 'buyer',
      'sellerUserId': 'local-guest-user'
    });
    var completed = false;

    await tester.pumpWidget(MaterialApp(
      home: SoftBackground(
        child: ChatPage(
          language: '繁體中文',
          conversation: conversation,
          onComplete: () async => completed = true,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('chat-mark-sold')));
    await tester.pumpAndSettle();

    expect(find.text('確認已送出？'), findsOneWidget);
    expect(completed, isFalse);

    await tester.tap(find.text('確認'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    expect(find.text('交易已完成'), findsOneWidget);
  });

  testWidgets('listing management buttons update immediately',
      (WidgetTester tester) async {
    final state = seedState();
    final item = state.allItems.first;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListingManagementPage(
          language: '繁體中文',
          reviewedItemIds: const {},
          items: [item],
          onStatusChanged: (changed, status) async {
            state.updateListingStatus(changed.id, status);
            return true;
          },
          onReview: (_) {},
          onEdit: (_) {},
          onDelete: (_) async => false,
        ),
      ),
    ));
    await tester.tap(find.text('暫停'));
    await tester.pump();
    expect(state.findItem(item.id)?.listingStatus, ListingStatus.paused);
    expect(find.text('恢復刊登'), findsOneWidget);
  });

  testWidgets('completed listing hides active management actions',
      (WidgetTester tester) async {
    final item = seedState()
        .allItems
        .first
        .copyWith(listingStatus: ListingStatus.completed);

    await tester.pumpWidget(MaterialApp(
      home: SoftBackground(
        child: ListingManagementPage(
          language: '繁體中文',
          reviewedItemIds: const {},
          items: [item],
          onStatusChanged: (_, __) async => true,
          onReview: (_) {},
          onEdit: (_) {},
          onDelete: (_) async => true,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('編輯'), findsNothing);
    expect(find.text('暫停'), findsNothing);
    expect(find.text('標記已送出'), findsNothing);
    expect(find.text('給對方評價'), findsOneWidget);
    expect(find.text('模擬收到評價'), findsNothing);
    expect(find.text('刪除刊登'), findsNothing);
    expect(find.byTooltip('刪除刊登'), findsOneWidget);
  });

  for (final alreadyCompleted in [false, true]) {
    testWidgets(
        'listing review links only the chosen buyer (completed=$alreadyCompleted)',
        (tester) async {
      final seed = seedState()..signInDemo();
      final item = seed.allItems.first.copyWith(
          ownerUserId: seed.currentUserId,
          listingStatus: alreadyCompleted
              ? ListingStatus.completed
              : ListingStatus.active);
      final conversations = List.generate(
          2,
          (i) => Conversation(
              id: 'review-trade-$i',
              parentName: 'Buyer $i',
              item: item,
              buyerUserId: 'buyer-$i',
              sellerUserId: seed.currentUserId,
              lastMessage: 'Buyer $i handover',
              tag: '購買'));
      setFixturePreferences({
        '1212_signed_in_v1': true,
        '1212_items_v1': jsonEncode([item.toJson()]),
        '1212_conversations_v1':
            jsonEncode(conversations.map((c) => c.toJson()).toList()),
      });
      await tester.pumpWidget(fixtureApp(
          confirmTrade: (c) async =>
              c.copyWith(isCompleted: true, sellerConfirmedCompletion: true)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('我的刊登'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('我的刊登'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(alreadyCompleted ? '給對方評價' : '標記已送出'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text(alreadyCompleted ? '給對方評價' : '標記已送出'), findsOneWidget);
      await tester.tap(find.text(alreadyCompleted ? '給對方評價' : '標記已送出'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buyer 1 handover'));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewSheet), findsOneWidget);
      await tester.tap(find.byTooltip('評 4 星'));
      await tester.enterText(find.byType(TextField), 'Friendly buyer');
      await tester.tap(find.text('提交評價'));
      await tester.pumpAndSettle();
      expect(find.text('已評價'), findsOneWidget);
      expect(find.text('給對方評價'), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      final saved =
          (jsonDecode(prefs.getString('1212_conversations_v1_local-demo-user')!)
                  as List)
              .map((v) => Conversation.fromJson(Map<String, dynamic>.from(v)))
              .toList();
      expect(saved[0].isCompleted, isFalse);
      expect(saved[0].sellerRating, isNull);
      expect(saved[1].isCompleted, isTrue);
      expect(saved[1].ratingReceivedBy('buyer-1'), 4);
      expect(saved[1].sellerReviewNote, 'Friendly buyer');
      expect(saved[1].sellerConfirmedCompletion, isTrue);
      final restored = seedState()
        ..signInDemo()
        ..replaceConversations(saved);
      expect(
          restored.reviewConversation(
              saved[1].id, const ReviewResult(rating: 1, note: 'duplicate')),
          isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'a listing without a buyer can complete outside the app without a fabricated review',
      (tester) async {
    final state = seedState()..signInDemo();
    final item =
        state.allItems.first.copyWith(ownerUserId: state.currentUserId);
    setFixturePreferences({
      '1212_signed_in_v1': true,
      '1212_conversations_v1': '[]',
      '1212_items_v1': jsonEncode([item.toJson()]),
    });
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('我的刊登'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的刊登'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('標記已送出'));
    await tester.pumpAndSettle();
    expect(find.text('未有相關交易對話，暫時無法給對方評價。'), findsOneWidget);
    await tester.tap(find.text('已於平台外完成（不評價）'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewSheet), findsNothing);
    expect(find.text('給對方評價'), findsOneWidget);
    await tester.tap(find.text('給對方評價'));
    await tester.pumpAndSettle();
    expect(find.text('未有相關交易對話，暫時無法給對方評價。'), findsOneWidget);
  });

  testWidgets('review failure keeps the draft for retry', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReviewSheet(
      item: seedState().allItems.first,
      onSubmit: (_) async {
        attempts++;
        throw StateError('offline');
      },
    ))));
    await tester.enterText(find.byType(TextField), 'Keep this comment');
    await tester.tap(find.text('提交評價'));
    await tester.pumpAndSettle();
    expect(find.text('未能提交，請檢查連線後重試。'), findsOneWidget);
    expect(find.text('Keep this comment'), findsOneWidget);
    await tester.tap(find.text('提交評價'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
  });

  test('translates core UI labels', () {
    const english = AppText('English');
    const simplified = AppText('简体中文');

    expect(english('首頁', 'Home', '首页'), 'Home');
    expect(simplified('首頁', 'Home', '首页'), '首页');
  });
}
