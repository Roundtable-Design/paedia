import 'package:paedia/features/memorization/data/memorization_models.dart';

const memorizationFixtureJson = '''
{
  "passageId": "sermon-on-the-mount",
  "title": "Sermon on the Mount",
  "translation": "NIV (fixture)",
  "copyright": "Fixture copyright notice.",
  "sections": [],
  "chunks": [
    {
      "id": "m5v3c1",
      "passageId": "sermon-on-the-mount",
      "chapter": 5,
      "sectionId": "beatitudes",
      "verseReference": "Matthew 5:3",
      "chunkIndexInVerse": 0,
      "chunkIndexInPassage": 0,
      "text": "Blessed are the poor in spirit,",
      "audioText": "Blessed are the poor in spirit,",
      "wordCount": 6,
      "tags": ["beatitudes"]
    }
  ]
}
''';

MemorizationPassage fixturePassage() =>
    memorizationPassageFromJsonString(memorizationFixtureJson);
