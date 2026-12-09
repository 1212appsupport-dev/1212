import 'dart:convert';
import 'package:app_1212/main.dart';
import 'package:app_1212/saved_search.dart';
import 'package:app_1212/admin_identity.dart';
import 'package:app_1212/circle_photo_outbox.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

void main() {
  setUp(() => setFixturePreferences({}));
  test(
      'only Firebase-verified owner identities qualify, never an editable profile email',
      () {
    expect(
        isOwnerAdminClaims({
          'email': 'jtccheung5@gmail.com',
          'email_verified': true,
          'firebase': {'sign_in_provider': 'google.com'}
        }),
        true);
    expect(
        isOwnerAdminClaims({
          'phone_number': '+85269274083',
          'firebase': {'sign_in_provider': 'phone'}
        }),
        true);
    expect(
        isOwnerAdminClaims({
          'email': 'jtccheung5@gmail.com',
          'email_verified': false,
          'firebase': {'sign_in_provider': 'google.com'}
        }),
        false);
    expect(
        isOwnerAdminClaims({
          'email': 'jtccheung5@gmail.com',
          'email_verified': true,
          'firebase': {'sign_in_provider': 'password'}
        }),
        false);
    expect(isOwnerAdminClaims({'phone_number': '+85269274083'}), false);
    expect(isOwnerAdminClaims({'isAdmin': true, 'role': 'admin'}), false);
  });
  test(
      'account serialization retains every saved filter and does not carry searches across accounts',
      () {
    const saved = SavedSearch(
        id: 's',
        query: 'car',
        sort: '價錢低至高',
        trades: ['sale'],
        ages: ['6-9 個月'],
        categories: ['出行用品'],
        region: '新界',
        station: '沙田');
    final state = seedState()..signInWith('Test', userId: 'first');
    state.pendingWrites.put('profile:savedSearches', [saved.toJson()]);
    state.mergePrivateProfile({});
    final decoded = AccountProfile.fromJson(
        jsonDecode(jsonEncode(state.accountProfile!.toJson())));
    expect(decoded.savedSearches.single.toJson(), saved.toJson());
    state.signOut();
    state.signInWith('Test', userId: 'second');
    expect(state.accountProfile!.savedSearches, isEmpty);
    expect(state.pendingWrites.entries, isEmpty);
  });
  test(
      'hold hides a listing without completing a trade; release brings it back',
      () {
    final state = seedState();
    final item = state.items.first;
    state.updateListingStatus(item.id, ListingStatus.held);
    expect(state.items.any((v) => v.id == item.id), false);
    expect(state.findItem(item.id)!.listingStatusLabel, '已保留');
    expect(BabyItem.fromJson(state.findItem(item.id)!.toJson()).listingStatus,
        ListingStatus.held);
    expect(state.completedCount, 0);
    state.updateListingStatus(item.id, ListingStatus.active);
    expect(state.items.any((v) => v.id == item.id), true);
  });
  test(
      'gift boosts are consumed separately from the original lifetime free boost',
      () {
    final state = seedState()..signInWith('Test', userId: 'owner');
    state.markFreeBoostUsed('original');
    state.boostCredits = 1;
    expect(state.canUseFreeBoost, true);
    final listing = state.addListing(const DraftListing(
        title: 'Books',
        category: '書本教材',
        tradeType: TradeType.sale,
        condition: '九成新',
        handover: '面交',
        station: '太古',
        description: 'Good',
        photoPaths: [],
        ageRange: '18-24 個月',
        cleanliness: '已清潔',
        isBoosted: true));
    expect(listing.isBoosted, true);
    expect(state.boostCredits, 0);
    expect(state.freeBoostListingId, 'original');
    state.updateListingStatus(listing.id, ListingStatus.completed);
    expect(state.canUseFreeBoost, false);
  });
  test(
      'photo retry retains its stable ID, caption, original files and sender scope',
      () {
    const message = PendingCirclePhotos(
        id: 'photo1',
        circleId: 'group',
        senderUid: 'owner',
        text: 'Hi',
        paths: ['/local/photo.jpg']);
    final restored =
        PendingCirclePhotos.fromJson(jsonDecode(jsonEncode(message.toJson())));
    expect(restored.toJson(), message.toJson());
    final path = 'circle_photos/owner/group/photo1/${'a' * 64}.jpg';
    expect(validCirclePhotoPath(path, 'group', 'owner', 'photo1'), true);
    expect(validCirclePhotoPath(path, 'other', 'owner', 'photo1'), false);
    expect(validCirclePhotoPath(path, 'group', 'stranger', 'photo1'), false);
    expect(
        validCirclePhotoPath(
            'https://example.com/photo.jpg', 'group', 'owner', 'photo1'),
        false);
  });
  testWidgets(
      'restored bookmark runs the complete saved filter and can be removed',
      (tester) async {
    final items = seedState().items;
    List<SavedSearch> searches = [
      const SavedSearch(
          id: 's',
          query: 'Combi',
          sort: '價錢低至高',
          trades: ['sale'],
          ages: ['6-9 個月'],
          categories: ['出行用品'],
          region: '新界',
          station: '沙田')
    ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
                builder: (c, setState) => SearchPage(
                    items: items,
                    language: 'English',
                    savedSearches: searches,
                    onSaveSearches: (v) => setState(() => searches = v),
                    onToggleFavorite: (_) {},
                    onOpenItem: (_) {},
                    onShowAll: () {},
                    onShowSwap: () {})))));
    await tester.tap(find.textContaining('Combi').first);
    await tester.pumpAndSettle();
    expect(find.text('Combi BB 車'), findsOneWidget);
    expect(find.text('VTech 益智學習桌'), findsNothing);
    await tester.tap(find.byTooltip('Remove search'));
    await tester.pumpAndSettle();
    expect(searches, isEmpty);
  });
  testWidgets(
      'save button captures the entered query without auto-running a fake search',
      (tester) async {
    List<SavedSearch> saved = [];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SearchPage(
                items: seedState().items,
                language: 'English',
                onSaveSearches: (v) => saved = v,
                onToggleFavorite: (_) {},
                onOpenItem: (_) {},
                onShowAll: () {},
                onShowSwap: () {}))));
    expect(find.text('VTech 益智學習桌'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Combi');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-search')));
    await tester.pumpAndSettle();
    expect(saved.single.query, 'Combi');
    expect(saved.single.sort, '最近刊登');
  });
  testWidgets('listing controls use sold and a reversible hold status',
      (tester) async {
    final item =
        seedState().items.where((v) => v.tradeType == TradeType.sale).first;
    ListingStatus? status;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListingTile(
                language: 'English',
                item: item,
                hasReviewed: false,
                onStatusChanged: (v) => status = v,
                onReview: () {},
                onEdit: () {},
                onDelete: () {}))));
    expect(find.text('Mark complete'), findsNothing);
    expect(find.text('Sold'), findsOneWidget);
    await tester.tap(find.text('Hold'));
    expect(status, ListingStatus.held);
  });
  test(
      'malformed saved searches cannot break profile or administrator account loading',
      () {
    final profile = AccountProfile.fromJson({
      'userId': 'u',
      'name': 'Pat',
      'savedSearches': [
        null,
        3,
        {},
        {
          'id': 'bad',
          'trades': [23]
        },
        {'id': 'good', 'query': 'book'}
      ]
    });
    expect(profile.savedSearches.map((v) => v.id), ['good']);
    expect(profile.lastActiveAt.year, 1970);
  });
  testWidgets(
      'profile hides UID and groups admin rows at the bottom with a different color',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ProfilePage(
                language: 'English',
                isSignedIn: true,
                isAdmin: true,
                currentUserId: 'secret-profile-uid',
                profileName: 'JC',
                reviewCount: 0,
                averageRating: null,
                completedCount: 0,
                achievementAssetPath: 'assets/grade/moon.png',
                achievementBadgeCount: 1,
                achievementLabel: '',
                achievementRemainingToNext: 5,
                avatarPath: null,
                avatarUrl: null,
                followingCount: 0,
                followerCount: 0,
                largePhotos: true,
                onLayoutChanged: (_) {},
                onSignIn: (_) {},
                onChangeProfilePhoto: () async {},
                onSignOut: () {},
                onEditName: () {},
                onFavorites: () {},
                onListings: () {},
                onNotifications: () {},
                onPurchases: () {},
                onSales: () {},
                onChildProfile: () {},
                onLanguage: () {},
                onAdminReports: () {},
                onTerms: () {},
                onPrivacy: () {},
                onSafety: () {},
                onCloudHealth: () {},
                onReviewReports: () {}))));
    expect(find.textContaining('secret-profile-uid'), findsNothing);
    final admin = find.widgetWithText(ProfileOption, 'Admin dashboard');
    await tester.ensureVisible(admin);
    await tester.pumpAndSettle();
    expect(tester.widget<ProfileOption>(admin).backgroundColor,
        AppColors.headerBlue);
    expect(
        tester
            .widget<ProfileOption>(
                find.widgetWithText(ProfileOption, 'Review reports'))
            .backgroundColor,
        AppColors.headerBlue);
    expect(
        tester.getTopLeft(admin).dy,
        greaterThan(tester
            .getTopLeft(find.widgetWithText(ProfileOption, 'Safety guide'))
            .dy));
  });
  testWidgets(
      'administrator can open Users then inspect recorded contact and activity details',
      (tester) async {
    final account = AccountProfile(
        userId: 'pat',
        name: 'Pat',
        signInMethod: 'Google',
        lastActiveAt: DateTime.utc(2026, 12, 7, 9),
        email: 'pat@example.com',
        lastSeenAt: DateTime.utc(2026, 12, 7, 10));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AdminReportsPage(
                language: 'English',
                reports: const [],
                items: const [],
                conversations: const [],
                blockedUserIds: const {},
                accounts: [account],
                onBlockItem: (_) {},
                onRestoreItem: (_) {},
                onBlockUser: (_) {},
                onUnblockUser: (_) {}))));
    await tester.tap(find.text('Users').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pat'));
    await tester.pumpAndSettle();
    expect(find.text('Email：pat@example.com'), findsOneWidget);
    expect(find.textContaining('Last active：'), findsOneWidget);
    expect(find.textContaining(formatActivityTime(account.lastSeenAt!)),
        findsOneWidget);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('sold and hold actions fit a small screen at scale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final item = seedState()
          .items
          .where((v) => v.tradeType == TradeType.sale)
          .first
          .copyWith(listingStatus: ListingStatus.held);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ListView(children: [
        ListingTile(
            language: 'English',
            item: item,
            hasReviewed: false,
            onStatusChanged: (_) {},
            onReview: () {},
            onEdit: () {},
            onDelete: () {})
      ]))));
      expect(find.text('On hold'), findsOneWidget);
      expect(find.text('Release hold'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
