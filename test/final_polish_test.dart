import 'package:app_1212/main.dart';
import 'package:app_1212/legal_documents.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

class HealthCheckFake extends Fake implements FirebaseBackend {
  @override
  Future<List<String>> healthCheck() async =>
      ['Firestore 刊登讀取：OK', 'Storage 相片上載：未啟用或未授權'];
}

void main() {
  setUp(() => setFixturePreferences({}));
  testWidgets('English admin listings translate system metadata',
      (tester) async {
    final item = seedState().allItems.first;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AdminReportsPage(
      language: 'English',
      reports: const [],
      items: [item],
      conversations: const [],
      blockedUserIds: const {},
      onBlockItem: (_) {},
      onRestoreItem: (_) {},
      onBlockUser: (_) {},
      onUnblockUser: (_) {},
    ))));
    await tester.pumpAndSettle();
    expect(find.text('${item.statusLabel} · ${item.meta}'), findsNothing);
  });
  testWidgets(
      'new listing must require an explicit age, location and cleaning choice',
      (tester) async {
    tester.view.physicalSize = const Size(600, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PublishPage(
      language: 'English',
      canUseFreeBoost: true,
      onPreview: (_) {},
    ))));
    await tester.pumpAndSettle();
    final matches = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data ?? '')
        .where((t) =>
            t == '18–24 months' ||
            t == '18-24 months' ||
            t == 'Tai Koo Station' ||
            t == 'Cleaned')
        .toList();
    expect(matches, isEmpty,
        reason:
            'Unconfirmed defaults must not claim age suitability, a meetup station or cleaning.');
  });
  testWidgets('unfinished listing survives switching tabs', (tester) async {
    setFixturePreferences({});
    final state = seedState()..signInWith('Google', userId: 'audit-user');
    await tester.pumpWidget(TwelveTwelveApp(initialState: state));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '刊登'));
    await tester.pumpAndSettle();
    final title = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == '標題 *');
    await tester.scrollUntilVisible(title, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.enterText(title, 'Audit unfinished title');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '首頁'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '刊登'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(title, 300,
        scrollable: find.byType(Scrollable).first);
    expect(tester.widget<TextField>(title).controller!.text,
        'Audit unfinished title');
    state.signOut();
    state.signInWith('Google', userId: 'another-account');
    await tester.tap(find.widgetWithText(NavigationDestination, '首頁'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '刊登'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(title, 300,
        scrollable: find.byType(Scrollable).first);
    expect(tester.widget<TextField>(title).controller!.text, isEmpty);
  });

  testWidgets(
      'successful local publication clears the form and keeps its outbox item',
      (tester) async {
    final state = seedState()..signInWith('Google', userId: 'publisher');
    await tester.pumpWidget(TwelveTwelveApp(initialState: state));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '刊登'));
    await tester.pumpAndSettle();
    final title = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == '標題 *');
    await tester.scrollUntilVisible(title, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.enterText(title, 'Confirmed item');
    tester.testTextInput.hide();
    tester
        .widget<PublishPage>(find.byType(PublishPage))
        .onPreview(const DraftListing(
          title: 'Confirmed item',
          category: '玩具',
          tradeType: TradeType.free,
          condition: '九成新',
          handover: '面交',
          station: '太古',
          meetingStations: ['太古'],
          description: 'Actual description',
          photoPaths: [],
          ageRange: '18-24 個月',
          cleanliness: '需自行清潔',
        ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('confirm-publish')));
    await tester.tap(find.byKey(const ValueKey('confirm-publish')));
    await tester.pumpAndSettle();
    expect(
        state.pendingListings.values.where((i) => i.title == 'Confirmed item'),
        hasLength(1));
    await tester.scrollUntilVisible(find.text('返回首頁'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('返回首頁'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '刊登'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(title, 300,
        scrollable: find.byType(Scrollable).first);
    expect(tester.widget<TextField>(title).controller!.text, isEmpty);
  });

  testWidgets('English health results translate platform status messages',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CloudHealthPage(
      language: 'English',
      backend: HealthCheckFake(),
    ))));
    await tester.tap(find.text('Run check'));
    await tester.pumpAndSettle();
    expect(find.text('Firestore listing read: OK'), findsOneWidget);
    expect(find.text('Storage photo upload: unavailable or unauthorized'),
        findsOneWidget);
  });

  testWidgets('discarding a draft requires confirmation', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PublishPage(
      language: 'English',
      canUseFreeBoost: true,
      onPreview: (_) {},
    ))));
    final title = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Title *');
    await tester.scrollUntilVisible(title, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.enterText(title, 'Keep my draft');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Discard draft'), -300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Discard draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(title, 300,
        scrollable: find.byType(Scrollable).first);
    expect(tester.widget<TextField>(title).controller!.text, 'Keep my draft');
    await tester.scrollUntilVisible(find.text('Discard draft'), -300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Discard draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Discard draft'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(title, 300,
        scrollable: find.byType(Scrollable).first);
    expect(tester.widget<TextField>(title).controller!.text, isEmpty);
  });

  testWidgets('unpublished draft restores by account and stays cleared',
      (tester) async {
    final title = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Title *');
    Future<void> mountDraft(String uid) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: PublishPage(
        language: 'English',
        canUseFreeBoost: true,
        draftAccountId: uid,
        onPreview: (_) {},
      ))));
      await tester.pumpAndSettle();
    }

    Future<String> readTitle() async {
      await tester.scrollUntilVisible(title, 300,
          scrollable: find.byType(Scrollable).first);
      return tester.widget<TextField>(title).controller!.text;
    }

    await mountDraft('account-a');
    expect(await readTitle(), isEmpty);
    await tester.enterText(title, 'Unpublished toy');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();

    await mountDraft('account-b');
    expect(await readTitle(), isEmpty);
    await mountDraft('account-a');
    expect(find.textContaining('Your draft is restored'), findsOneWidget);
    expect(await readTitle(), 'Unpublished toy');

    await tester.scrollUntilVisible(find.text('Discard draft'), -300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Discard draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Discard draft'));
    await tester.pumpAndSettle();
    await mountDraft('account-a');
    expect(await readTitle(), isEmpty);
  });

  testWidgets(
      'missing suitability and cleanliness cannot be saved as confirmed details',
      (tester) async {
    final item = BabyItem.fromJson({
      ...seedState().allItems.first.toJson(),
      'condition': '',
      'ageRange': '',
      'cleanliness': '',
      'station': '面交',
      'meetingStations': [],
      'description': 'Actual condition description'
    });
    DraftListing? saved;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PublishPage(
      language: 'English',
      initialItem: item,
      canUseFreeBoost: true,
      onPreview: (_) {},
      onSaveEdit: (value) async => saved = value,
    ))));
    Future<void> save() async {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Save changes'), 350,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
    }

    Future<void> choose(String label, String value) async {
      await tester.scrollUntilVisible(find.text(label), -300,
          scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(tester.element(find.text(label)),
          alignment: .4);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(value));
      await tester.tap(find.text(value));
      await tester.pumpAndSettle();
    }

    await save();
    expect(saved, isNull);
    expect(find.text('Please confirm the item condition'), findsOneWidget);
    await choose('Condition *', 'Like new');
    await save();
    expect(saved, isNull);
    expect(find.text('Please confirm the suitable age'), findsOneWidget);
    await choose('Suitable age *', '18–24 months');
    await save();
    expect(saved, isNull);
    expect(find.text('Please confirm the cleanliness'), findsOneWidget);
    await choose('Cleanliness *', 'Needs cleaning');
    await save();
    expect(saved, isNull);
    expect(find.text('Please choose at least one meeting station'),
        findsOneWidget);
    await choose('Handover method *', 'Pickup');
    await save();
    expect(saved, isNotNull);
    expect(saved!.cleanliness, '需自行清潔');
    expect(saved!.ageRange, '18-24 個月');
    expect(saved!.meetingStations, isEmpty);
  });

  test(
      'published policy readiness is separate from the undeployed deletion service',
      () {
    final config =
        jsonDecode(File('legal/config.json').readAsStringSync()) as Map;
    expect(legalPublicationReady(config), true);
    expect(legalStoreReleaseReady(config), false);
    expect(legalPublicationReady({...config, 'accountDeletionReady': true}),
        false);
    expect(legalPublicationReady({...config, 'operatorName': 'Other operator'}),
        false);
    expect(legalPublicationReady({...config, 'policyReviewed': false}), false);
    for (final language in ['English', '繁體中文']) {
      final request =
          legalDocument('delete-account', language).sections.join(' ');
      expect(request, contains(legalSupportEmail));
      expect(request, contains(language == 'English' ? 'not enabled' : '未啟用'));
      final english = language == 'English';
      final html =
          File('public/legal/delete-account${english ? '-en' : ''}.html')
              .readAsStringSync();
      expect(
          html,
          anyOf(contains('mailto:1212app.support%40gmail.com'),
              contains('mailto:1212app.support@gmail.com')));
      expect(html, isNot(contains('Draft for review')));
    }
  });
}
