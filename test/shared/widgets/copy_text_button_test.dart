import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/shared/widgets/copy_text_button.dart';

void main() {
  testWidgets('CopyTextButton renders copy icon with tooltip', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CopyTextButton(text: 'Sample reflection text'),
        ),
      ),
    );

    expect(find.byIcon(Icons.copy_outlined), findsOneWidget);
    expect(find.byTooltip('Copy'), findsOneWidget);
  });

  testWidgets('CopyableSectionHeader shows title and copy action',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CopyableSectionHeader(
            title: 'Scripture',
            textToCopy: 'Scripture\n\nTrust in the Lord.',
          ),
        ),
      ),
    );

    expect(find.text('Scripture'), findsOneWidget);
    expect(find.byIcon(Icons.copy_outlined), findsOneWidget);
  });
}
