import 'fixtures.dart';
import 'package:app_1212/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a new account has no age preference or fabricated age priority', () {
    final state = seedState();
    expect(state.childAgeRange, isEmpty);
    state.setChildAgeRange('wrong');
    expect(state.childAgeRange, isEmpty);
  });
  testWidgets(
      'default Home has no age claim, explicitly saved choices are shown',
      (tester) async {
    setFixturePreferences({});
    await tester.pumpWidget(fixtureApp());
    await tester.pumpAndSettle();
    expect(find.byType(AgeRecommendationPill), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    setFixturePreferences({'1212_child_age_range_v1': '6-9 個月'});
    final state = seedState()
      ..signInWithProfile(AccountProfile(
          userId: 'age-parent',
          name: 'Pat',
          signInMethod: 'Google',
          lastActiveAt: DateTime.now(),
          childAgeRange: '3-4 歲'));
    await tester.pumpWidget(TwelveTwelveApp(initialState: state));
    await tester.pumpAndSettle();
    expect(find.text('適合年齡：3-4 歲'), findsOneWidget);
  });
  testWidgets(
      'age settings start unselected and only a user choice changes the preference',
      (tester) async {
    String? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ChildProfilePage(
                language: 'English',
                ageRange: '',
                onAgeRangeChanged: (v) => selected = v))));
    expect(
        tester
            .widgetList<ChoiceChip>(find.byType(ChoiceChip))
            .any((c) => c.selected),
        isFalse);
    expect(find.textContaining('No age preference set'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '18–24 months'));
    await tester.pumpAndSettle();
    expect(selected, '18-24 個月');
    expect(find.textContaining('Currently recommending: 18–24 months'),
        findsOneWidget);
  });
}
