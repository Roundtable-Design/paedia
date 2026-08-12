import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/dev/theme_audit_screen.dart';
import 'package:paedia/shared/theme/paedia_theme.dart';

void main() {
  testWidgets('ThemeAuditScreen shows light and dark preview labels', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PaediaTheme.lightTheme,
        home: const ThemeAuditScreen(),
      ),
    );

    expect(find.text('Theme audit'), findsWidgets);
    expect(find.text('Surfaces & typography'), findsOneWidget);
    expect(find.text('Buttons'), findsOneWidget);
    expect(find.text('Light'), findsWidgets);
    expect(find.text('Dark'), findsWidgets);
  });
}
