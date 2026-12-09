import 'package:app_1212/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

void main() {
  test(
      'OCR exposes actual extracted text and does not invent text from image labels',
      () {
    expect(
        recognizedPhotoText([
          'Toy',
          'text: KIDS CAMERA ',
          'text: KIDS CAMERA ',
          'text:',
          'text:Model ABC'
        ]),
        'KIDS CAMERA\nModel ABC');
    expect(recognizedPhotoText(['Sky', 'Person']), isEmpty);
    expect(suggestFromImageLabels(['Sky', 'text:Model ABC']), isNull);
  });
  testWidgets(
      'OCR remains visible without a recognized category and offers no age or price estimates',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SmartSuggestionCard(
                language: 'English',
                category: null,
                recognizedText: 'MODEL ABC',
                applied: false,
                onRefresh: () {}))));
    expect(find.text('MODEL ABC'), findsOneWidget);
    expect(find.text('Extracted text'), findsOneWidget);
    expect(find.textContaining('HK\$'), findsNothing);
    expect(find.byIcon(Icons.sell_outlined), findsNothing);
    expect(find.byIcon(Icons.child_care_outlined), findsNothing);
  });
  testWidgets(
      'rescanning an edited listing preserves the seller price, title, age and description',
      (tester) async {
    const channel = MethodChannel('app_1212/photo_recognition');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel, (call) async => ['Book', 'text:AGE 2+', 'text:HK\$50']);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final item = BabyItem.fromJson({
      ...seedState().allItems.first.toJson(),
      'title': 'My own title',
      'description': 'My own description',
      'tradeType': 'sale',
      'price': 321,
      'ageRange': '6-9 個月',
      'photoPaths': ['/tmp/ai-scope-test.jpg']
    });
    DraftListing? saved;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PublishPage(
                language: 'English',
                canUseFreeBoost: true,
                initialItem: item,
                onPreview: (_) {},
                onSaveEdit: (draft) async {
                  saved = draft;
                }))));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('scan-photo')));
    await tester.tap(find.byKey(const ValueKey('scan-photo')));
    await tester.pumpAndSettle();
    expect(find.text('AGE 2+\nHK\$50'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Save changes'), 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(saved, isNotNull);
    expect(saved!.title, 'My own title');
    expect(saved!.description, 'My own description');
    expect(saved!.price, 321);
    expect(saved!.ageRange, '6-9 個月');
    expect(saved!.category, item.category);
    expect(tester.takeException(), isNull);
  });
}
