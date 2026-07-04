import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/data/memorization_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/memorization_fixtures.dart';

void main() {
  test('composeTodaySession returns new chunks for fresh user', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = MemorizationRepository(
      prefs: prefs,
      passage: fixturePassage(),
    );

    final session = await repo.composeTodaySession('user-1');
    expect(session.chunks, isNotEmpty);
    expect(session.chunks.first.isNew, isTrue);
    expect(session.estimatedMinutes, 8);
  });

  test('completeSession updates streak after qualifying duration', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = MemorizationRepository(
      prefs: prefs,
      passage: fixturePassage(),
    );

    final updated = await repo.completeSession(
      uid: 'user-1',
      duration: const Duration(minutes: 5),
      practicedChunkIds: ['m5v3c1'],
    );
    expect(updated.streak.current, 1);
    expect(updated.chunkProgress['m5v3c1']?.masteryLevel, 1);
  });
}
