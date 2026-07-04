import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/data/memorization_repository.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/presentation/memorization_today_screen.dart';

import '../helpers/experimental_overrides.dart';
import '../helpers/memorization_fixtures.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('MemorizationTodayScreen shows start session CTA',
      (tester) async {
    final repo = MemorizationRepository(passage: fixturePassage());
    final overrides = await scriptureMemorizationOverrides(enabled: true);

    await pumpPaediaWidget(
      tester,
      const MemorizationTodayScreen(),
      overrides: [
        ...overrides,
        memorizationRepositoryProvider.overrideWithValue(repo),
        memorizationPassageProvider
            .overrideWith((ref) async => fixturePassage()),
        todayMemorizationSessionProvider.overrideWith(
          (ref) => repo.composeTodaySession('test'),
        ),
        memorizationProgressProvider.overrideWith(
          (ref) => Stream.value(const UserMemorizationProgress(uid: 'test')),
        ),
      ],
    );

    await tester.pumpAndSettle();

    expect(find.textContaining("Start today's session"), findsOneWidget);
    expect(find.text('Sermon on the Mount'), findsOneWidget);
  });
}
