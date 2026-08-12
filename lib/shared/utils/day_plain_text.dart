import '/data/models/day.dart';
import '/shared/utils/html_text.dart';

/// A labelled block of day reflection content.
class DayContentSection {
  const DayContentSection({
    required this.title,
    required this.body,
    required this.isHtml,
  });

  final String title;
  final String body;
  final bool isHtml;
}

/// Ordered reflection sections for a programme day.
List<DayContentSection> dayContentSections(Day day) {
  return [
    if (day.preamble.isNotEmpty)
      DayContentSection(
        title: 'Preamble',
        body: day.preamble,
        isHtml: false,
      ),
    if (day.scripture.isNotEmpty)
      DayContentSection(
        title: 'Scripture',
        body: day.scripture,
        isHtml: true,
      ),
    if (day.callToPrayer.isNotEmpty)
      DayContentSection(
        title: 'Call to prayer',
        body: day.callToPrayer,
        isHtml: true,
      ),
    if (day.encouragementToRead.isNotEmpty)
      DayContentSection(
        title: 'Encouragement to read',
        body: day.encouragementToRead,
        isHtml: true,
      ),
    if (day.reflection.isNotEmpty)
      DayContentSection(
        title:
            day.reflectionTitle.isNotEmpty ? day.reflectionTitle : 'Reflection',
        body: day.reflection,
        isHtml: true,
      ),
    if (day.questions.isNotEmpty)
      DayContentSection(
        title: day.questionsTitle.isNotEmpty ? day.questionsTitle : 'Questions',
        body: day.questions,
        isHtml: true,
      ),
    if (day.finalWord.isNotEmpty)
      DayContentSection(
        title: 'Final word',
        body: day.finalWord,
        isHtml: true,
      ),
  ];
}

/// Plain text for a single section (title + body).
String daySectionPlainText(DayContentSection section) {
  final body =
      section.isHtml ? htmlToPlainText(section.body) : section.body.trim();
  if (body.isEmpty) return section.title;
  return '${section.title}\n\n$body';
}

/// Full plain-text representation of a day for clipboard export.
String dayFullPlainText(Day day) {
  final parts = <String>[
    'Day ${day.dayNumber}: ${day.title}',
  ];
  if (day.subtitle.isNotEmpty) {
    parts.add(day.subtitle.trim());
  }
  for (final section in dayContentSections(day)) {
    parts.add(daySectionPlainText(section));
  }
  return parts.join('\n\n');
}
