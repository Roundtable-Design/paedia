import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/presentation/widgets/tap_to_reveal_drill.dart';

import '../../../helpers/memorization_fixtures.dart';

void main() {
  testWidgets('TapToRevealDrill does not complete until Done tapped',
      (tester) async {
    var completed = false;
    final chunk = fixturePassage().chunks.first;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TapToRevealDrill(
            chunk: chunk,
            onComplete: () => completed = true,
          ),
        ),
      ),
    );

    final wordCount = chunk.text.split(RegExp(r'\s+')).length;
    for (var i = 0; i < wordCount; i++) {
      await tester.tap(find.byType(GestureDetector).first);
      await tester.pump();
    }

    expect(completed, isFalse);
    expect(find.text('Done'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pump();

    expect(completed, isTrue);
  });
}
