import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/bible_books.dart';

/// Book/chapter/verse picker for any Bible passage.
class CustomPassageForm extends StatelessWidget {
  const CustomPassageForm({
    super.key,
    required this.books,
    required this.book,
    required this.chapter,
    required this.verseStart,
    required this.verseEnd,
    required this.saving,
    this.onBookChanged,
    this.onChapterChanged,
    this.onVerseStartChanged,
    this.onVerseEndChanged,
    this.onApply,
    this.applyLabel = 'Load passage',
  });

  final List<BibleBook> books;
  final BibleBook? book;
  final int chapter;
  final int verseStart;
  final int verseEnd;
  final bool saving;
  final String applyLabel;
  final ValueChanged<BibleBook>? onBookChanged;
  final ValueChanged<int>? onChapterChanged;
  final ValueChanged<int>? onVerseStartChanged;
  final ValueChanged<int>? onVerseEndChanged;
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) {
    final maxChapter = book?.chapters ?? 1;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Choose any Bible passage',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            DropdownMenu<BibleBook>(
              label: const Text('Book'),
              initialSelection: book,
              dropdownMenuEntries: [
                for (final b in books)
                  DropdownMenuEntry(value: b, label: b.name),
              ],
              onSelected: onBookChanged == null
                  ? null
                  : (b) {
                      if (b != null) onBookChanged!(b);
                    },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: ValueKey('ch-$chapter'),
                    initialValue: '$chapter',
                    decoration: const InputDecoration(
                      labelText: 'Chapter',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onFieldSubmitted: onChapterChanged == null
                        ? null
                        : (v) {
                            final n = int.tryParse(v);
                            if (n != null) onChapterChanged!(n.clamp(1, maxChapter));
                          },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: ValueKey('vs-$verseStart'),
                    initialValue: '$verseStart',
                    decoration: const InputDecoration(
                      labelText: 'From verse',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onFieldSubmitted: onVerseStartChanged == null
                        ? null
                        : (v) {
                            final n = int.tryParse(v);
                            if (n != null) onVerseStartChanged!(n.clamp(1, 176));
                          },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: ValueKey('ve-$verseEnd'),
                    initialValue: '$verseEnd',
                    decoration: const InputDecoration(
                      labelText: 'To verse',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onFieldSubmitted: onVerseEndChanged == null
                        ? null
                        : (v) {
                            final n = int.tryParse(v);
                            if (n != null) onVerseEndChanged!(n.clamp(1, 176));
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: saving ? null : onApply,
              child: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(applyLabel),
            ),
          ],
        ),
      ),
    );
  }
}
