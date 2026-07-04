import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/shared/widgets/loading_indicator.dart';

import '../helpers/test_app.dart';

/// Widget-level integration smoke (runs in `make integration-test` without a device).
void main() {
  testWidgets('LoadingIndicator renders via pumpPaediaWidget', (tester) async {
    await pumpPaediaWidget(tester, const LoadingIndicator());

    expect(find.byType(LoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
