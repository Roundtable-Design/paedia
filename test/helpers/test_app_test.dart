import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/shared/widgets/empty_state.dart';

import 'test_app.dart';

void main() {
  testWidgets('EmptyState renders title via pumpPaediaWidget helper',
      (tester) async {
    await pumpPaediaWidget(
      tester,
      const EmptyState(
        title: 'Test title',
        message: 'Test message',
      ),
    );

    expect(find.text('Test title'), findsOneWidget);
    expect(find.text('Test message'), findsOneWidget);
  });
}
