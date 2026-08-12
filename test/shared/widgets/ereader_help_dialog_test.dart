import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/shared/widgets/ereader_help_dialog.dart';

void main() {
  testWidgets('showEreaderHelpDialog displays Kindle instructions',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () => showEreaderHelpDialog(context),
                child: const Text('Open'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Send to an e-reader'), findsOneWidget);
    expect(find.textContaining('Kindle'), findsWidgets);
    expect(find.text('Got it'), findsOneWidget);
  });
}
