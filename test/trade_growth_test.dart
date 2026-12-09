import 'fixtures.dart';
import 'package:app_1212/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trade level boundaries retain the existing promotion rules and cap',
      () {
    final cases = [
      (0, 0, 1, 0, 5),
      (4, 0, 1, 0, 5),
      (5, 0, 2, 5, 10),
      (12, 0, 3, 10, 15),
      (24, 0, 5, 20, 25),
      (25, 1, 1, 25, 50),
      (50, 1, 2, 50, 75),
      (149, 1, 5, 125, 150),
      (150, 2, 1, 150, 250),
      (649, 2, 5, 550, 650),
      (650, 3, 1, 650, 850),
      (1449, 3, 4, 1250, 1450),
      (1450, 3, 5, 1450, null),
      (2000, 3, 5, 1450, null),
    ];
    for (final (count, tier, badges, floor, next) in cases) {
      final level = TradeLevel.fromCount(count);
      expect(level.tier, tier, reason: '$count');
      expect(level.badgeCount, badges, reason: '$count');
      expect(level.currentThreshold, floor, reason: '$count');
      expect(level.nextCount, next, reason: '$count');
      expect(level.remaining, next == null ? 0 : next - count);
      expect(level.progress, inInclusiveRange(0.0, 1.0));
    }
    expect(TradeLevel.fromCount(12).progress, .4);
    expect(TradeLevel.fromCount(24).next!.legacyLabel, '1 粒星星');
    expect(TradeLevel.fromCount(149).next!.legacyLabel, '1 粒鑽石');
    expect(TradeLevel.fromCount(649).next!.legacyLabel, '1 個皇冠');
    expect(TradeLevel.fromCount(1450).progress, 1);
    expect(TradeLevel.fromCount(-1).count, 0);
  });

  for (final language in ['繁體中文', 'English', '简体中文']) {
    testWidgets(
        'growth card shows current-stage progress and opens details: $language',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ListView(children: [
        TradeGrowthCard(language: language, reviewCount: 12),
      ]))));
      await tester.pumpAndSettle();
      final row = tester.widget<LevelBadgeRow>(find.byType(LevelBadgeRow));
      expect(row.count, 3);
      expect(row.assetPath, contains('moon'));
      expect(
          tester
              .widget<LinearProgressIndicator>(
                  find.byType(LinearProgressIndicator))
              .value,
          .4);
      await tester.tap(find.byKey(const ValueKey('trade-growth-card')));
      await tester.pumpAndSettle();
      final t = AppText(language);
      expect(
          find.text(t('我的交易等級', 'My trading level', '我的交易等级')), findsOneWidget);
      expect(
          find.text(
              t('本級已累積 2 / 5 宗', 'This level: 2 / 5 trades', '本级已累计 2 / 5 宗')),
          findsOneWidget);
      expect(
          find.textContaining(
              t('已累積 12 宗', '12 qualifying trades', '已累计 12 宗')),
          findsOneWidget);
      await tester.tap(find.byTooltip(t('關閉', 'Close', '关闭')));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a real new account shows a single moon and zero progress',
      (tester) async {
    setFixturePreferences({'1212_signed_in_v1': true});
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '我的'));
    await tester.pumpAndSettle();
    expect(find.byType(TradeGrowthCard), findsOneWidget);
    expect(
        tester
            .widget<TradeGrowthCard>(find.byType(TradeGrowthCard))
            .reviewCount,
        0);
    expect(tester.widget<LevelBadgeRow>(find.byType(LevelBadgeRow)).count, 1);
    expect(
        tester
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .value,
        0);
    await tester.tap(find.byKey(const ValueKey('trade-growth-card')));
    await tester.pumpAndSettle();
    expect(find.text('已累積 0 宗合資格好評交易'), findsOneWidget);
    expect(find.text('本級已累積 0 / 5 宗'), findsOneWidget);
  });

  for (final count in [0, 12, 24, 25, 150, 650, 1450]) {
    testWidgets(
        'large English growth details remain reachable at 360px ($count)',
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
        TradeGrowthCard(language: 'English', reviewCount: count)
      ]))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('trade-growth-card')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
          find.textContaining('Trading levels reflect activity'), 200,
          scrollable: find
              .descendant(
                  of: find.byType(BottomSheet),
                  matching: find.byType(Scrollable))
              .first);
      expect(tester.takeException(), isNull);
      if (count == 1450) {
        expect(find.text('Highest level reached'), findsWidgets);
      }
    });
  }
}
