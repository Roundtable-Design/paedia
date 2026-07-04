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

const memorizationMultiVerseFixtureJson = '''
{
  "passageId": "sermon-on-the-mount",
  "title": "Sermon on the Mount",
  "translation": "NIV (fixture)",
  "copyright": "Fixture copyright notice.",
  "sections": [],
  "chunks": [
    {
      "id": "m5v1c1",
      "passageId": "sermon-on-the-mount",
      "chapter": 5,
      "sectionId": "beatitudes",
      "verseReference": "Matthew 5:1",
      "chunkIndexInVerse": 0,
      "chunkIndexInPassage": 0,
      "text": "Now when Jesus saw the crowds,",
      "audioText": "Now when Jesus saw the crowds,",
      "wordCount": 6,
      "tags": []
    },
    {
      "id": "m5v1c2",
      "passageId": "sermon-on-the-mount",
      "chapter": 5,
      "sectionId": "beatitudes",
      "verseReference": "Matthew 5:1",
      "chunkIndexInVerse": 1,
      "chunkIndexInPassage": 1,
      "text": "he went up on a mountainside and sat down.",
      "audioText": "he went up on a mountainside and sat down.",
      "wordCount": 8,
      "tags": []
    },
    {
      "id": "m5v2c1",
      "passageId": "sermon-on-the-mount",
      "chapter": 5,
      "sectionId": "beatitudes",
      "verseReference": "Matthew 5:2",
      "chunkIndexInVerse": 0,
      "chunkIndexInPassage": 2,
      "text": "His disciples came to him,",
      "audioText": "His disciples came to him,",
      "wordCount": 5,
      "tags": []
    },
    {
      "id": "m5v3c1",
      "passageId": "sermon-on-the-mount",
      "chapter": 5,
      "sectionId": "beatitudes",
      "verseReference": "Matthew 5:3",
      "chunkIndexInVerse": 0,
      "chunkIndexInPassage": 3,
      "text": "Blessed are the poor in spirit,",
      "audioText": "Blessed are the poor in spirit,",
      "wordCount": 6,
      "tags": []
    }
  ]
}
''';

MemorizationPassage multiVerseFixturePassage() =>
    memorizationPassageFromJsonString(memorizationMultiVerseFixtureJson);
