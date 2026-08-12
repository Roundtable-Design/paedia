import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/data/models/day.dart';
import 'package:paedia/shared/utils/day_plain_text.dart';

void main() {
  const sampleDay = Day(
    dayNumber: 5,
    title: 'Faith and trust',
    subtitle: 'Walking by faith',
    preamble: 'Begin with prayer.',
    scripture: '<p>Trust in the <strong>Lord</strong>.</p>',
    reflection: '<p>Reflect on trust.</p>',
    questions: '<p>What does trust mean?</p>',
  );

  test('dayContentSections includes non-empty fields in order', () {
    final sections = dayContentSections(sampleDay);
    expect(sections.map((s) => s.title).toList(), [
      'Preamble',
      'Scripture',
      'Reflection',
      'Questions',
    ]);
    expect(sections.first.isHtml, isFalse);
    expect(sections[1].isHtml, isTrue);
  });

  test('daySectionPlainText strips HTML and includes title', () {
    final section = dayContentSections(sampleDay)[1];
    expect(daySectionPlainText(section), contains('Trust in the Lord'));
    expect(daySectionPlainText(section), startsWith('Scripture'));
  });

  test('dayFullPlainText combines header and all sections', () {
    final text = dayFullPlainText(sampleDay);
    expect(text, startsWith('Day 5: Faith and trust'));
    expect(text, contains('Walking by faith'));
    expect(text, contains('Begin with prayer.'));
    expect(text, contains('Trust in the Lord'));
    expect(text, contains('What does trust mean?'));
  });

  test('dayContentSections omits empty fields', () {
    const minimal = Day(
      dayNumber: 1,
      title: 'Start',
      subtitle: '',
      preamble: '',
      scripture: '<p>Only scripture</p>',
    );
    final sections = dayContentSections(minimal);
    expect(sections, hasLength(1));
    expect(sections.single.title, 'Scripture');
  });
}
