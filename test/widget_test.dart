import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_take/main.dart';

void main() {
  testWidgets('shows opinions and records a vote', (tester) async {
    await tester.pumpWidget(const HotTakeApp());
    expect(find.text('Pineapple belongs on pizza.'), findsOneWidget);
    expect(find.text('222 votes'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Absolutely'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Absolutely'));
    await tester.pump();
    expect(find.text('223 votes'), findsOneWidget);
    expect(find.text('Vote recorded'), findsOneWidget);
  });

  testWidgets('creates a new opinion', (tester) async {
    await tester.pumpWidget(const HotTakeApp());
    await tester.tap(find.text('Post a take'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('promptField')),
      'Tabs are better than spaces.',
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'Tabs');
    await tester.enterText(fields.at(2), 'Spaces');
    await tester.tap(find.byKey(const Key('publishButton')));
    await tester.pumpAndSettle();
    expect(find.text('Tabs are better than spaces.'), findsOneWidget);
  });
}
