import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/data/memorization_repository.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/presentation/memorization_today_screen.dart';
import 'package:paedia/features/memorization/presentation/widgets/chunk_session_flow.dart';
import 'package:paedia/features/memorization/services/memorization_tts.dart';

import '../../../helpers/experimental_overrides.dart';
import '../../../helpers/memorization_fixtures.dart';
import '../../../helpers/test_app.dart';

class _ImmediateTts implements MemorizationTts {
  @override
  Future<void> speak(String text, {String? cacheKey}) async {}

  @override
  Future<void> stop() async {}
}

Future<void> _completeListenAndTapToReveal(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Listen'));
  await tester.pump();
  await tester.tap(find.text('Continue'));
  await tester.pump();

  for (var i = 0; i < 20; i++) {
    if (find.text('Done').evaluate().isNotEmpty) break;
    await tester.tap(find.byType(GestureDetector).first);
    await tester.pump();
  }
  await tester.tap(find.text('Done'));
  await tester.pump();
}

void main() {
  testWidgets('ChunkSessionFlow resets drills when chunk changes',
      (tester) async {
    final passage = multiVerseFixturePassage();
    final chunk1 = passage.chunks[0];
    final chunk2 = passage.chunks[1];
    final repo = MemorizationRepository(passage: passage);
    var chunkIndex = 0;
    final chunks = [chunk1, chunk2];

    Future<void> pumpFlow() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            memorizationRepositoryProvider.overrideWithValue(repo),
            memorizationTtsProvider.overrideWithValue(_ImmediateTts()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ChunkSessionFlow(
                key: ValueKey(chunks[chunkIndex].id),
                chunk: chunks[chunkIndex],
                isReview: false,
                masteryLevel: 0,
                gradingMode: GradingMode.local,
                uid: 'test-user',
                chunkIndex: chunkIndex,
                chunkCount: 2,
                onChunkComplete: () => chunkIndex++,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await pumpFlow();
    await _completeListenAndTapToReveal(tester);
    expect(find.text('How well did you know this?'), findsOneWidget);

    await tester.tap(find.text('Good'));
    await tester.pumpAndSettle();

    chunkIndex = 1;
    await pumpFlow();

    expect(find.text('How well did you know this?'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Listen'), findsOneWidget);
    expect(find.textContaining(chunk2.text), findsOneWidget);
  });

  testWidgets('MemorizationTodayScreen advances to next chunk after SRS rating',
      (tester) async {
    final passage = multiVerseFixturePassage();
    final repo = MemorizationRepository(passage: passage);
    final session = ComposedSession(
      chunks: [
        SessionChunk(
            chunkId: passage.chunks[0].id, isReview: false, isNew: true),
        SessionChunk(
            chunkId: passage.chunks[1].id, isReview: false, isNew: true),
        SessionChunk(
            chunkId: passage.chunks[2].id, isReview: false, isNew: true),
      ],
      includesCumulativeChain: false,
      estimatedMinutes: 8,
      currentVerseReference: passage.chunks[0].verseReference,
    );
    final overrides = await scriptureMemorizationOverrides(enabled: true);

    await pumpPaediaWidget(
      tester,
      const MemorizationTodayScreen(),
      overrides: [
        ...overrides,
        memorizationRepositoryProvider.overrideWithValue(repo),
        memorizationPassageProvider.overrideWith((ref) async => passage),
        todayMemorizationSessionProvider.overrideWith((ref) async => session),
        memorizationProgressProvider.overrideWith(
          (ref) =>
              Stream.value(const UserMemorizationProgress(uid: 'test-user')),
        ),
        memorizationTtsProvider.overrideWithValue(_ImmediateTts()),
      ],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining("Start today's session"));
    await tester.pumpAndSettle();

    expect(find.text('Chunk 1 of 3'), findsOneWidget);

    await _completeListenAndTapToReveal(tester);
    await tester.tap(find.text('Good'));
    await tester.pumpAndSettle();

    expect(find.text('Chunk 2 of 3'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Listen'), findsOneWidget);
    expect(
      find.textContaining(passage.chunks[1].text),
      findsOneWidget,
    );
  });
}
