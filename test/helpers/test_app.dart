import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/shared/theme/paedia_theme.dart';

/// Pump a widget wrapped in MaterialApp + ProviderScope for Paedia widget tests.
Future<void> pumpPaediaWidget(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  ThemeMode themeMode = ThemeMode.light,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: PaediaTheme.lightTheme,
        darkTheme: PaediaTheme.darkTheme,
        themeMode: themeMode,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pump();
}
