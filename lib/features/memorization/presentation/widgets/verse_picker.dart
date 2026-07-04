import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';

/// Jump to any verse in the loaded passage.
Future<String?> showVersePickerSheet({
  required BuildContext context,
  required MemorizationPassage passage,
  required String currentVerse,
}) {
  final verses = orderedVerseReferencesFromChunks(passage.chunks);
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'Jump to verse',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: verses.length,
                itemBuilder: (context, index) {
                  final verse = verses[index];
                  return ListTile(
                    title: Text(verse),
                    selected: verse == currentVerse,
                    trailing:
                        verse == currentVerse ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.pop(context, verse),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// App bar action to pick a verse.
class VersePickerAction extends StatelessWidget {
  const VersePickerAction({
    super.key,
    required this.passage,
    required this.currentVerse,
    required this.onVerseSelected,
  });

  final MemorizationPassage passage;
  final String currentVerse;
  final ValueChanged<String> onVerseSelected;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Jump to verse',
      icon: const Icon(Icons.bookmark_outline),
      onPressed: () async {
        final picked = await showVersePickerSheet(
          context: context,
          passage: passage,
          currentVerse: currentVerse,
        );
        if (picked != null) onVerseSelected(picked);
      },
    );
  }
}
