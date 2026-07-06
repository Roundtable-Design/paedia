import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/auth/firebase_auth/auth_util.dart';
import 'package:paedia/features/memorization/data/bible_books.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/presentation/widgets/custom_passage_form.dart';

/// Library of passages the user is learning, each with its own progress.
class PassageLibrarySection extends ConsumerStatefulWidget {
  const PassageLibrarySection({
    super.key,
    required this.progress,
    required this.books,
    required this.onChanged,
  });

  final UserMemorizationProgress progress;
  final List<BibleBook> books;
  final VoidCallback onChanged;

  @override
  ConsumerState<PassageLibrarySection> createState() =>
      _PassageLibrarySectionState();
}

class _PassageLibrarySectionState extends ConsumerState<PassageLibrarySection> {
  var _adding = false;
  var _showAddForm = false;
  BibleBook? _book;
  var _chapter = 1;
  var _verseStart = 1;
  var _verseEnd = 1;

  @override
  void initState() {
    super.initState();
    _book = widget.books.firstWhere((b) => b.id == 'matthew');
  }

  Future<void> _openWork(String workId) async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;
    await ref.read(memorizationRepositoryProvider).switchPassageWork(uid, workId);
    widget.onChanged();
  }

  Future<void> _addWork() async {
    final uid = currentUserUid;
    final book = _book;
    if (uid.isEmpty || book == null) return;
    setState(() => _adding = true);
    final spec = CustomPassageSpec(
      bookId: book.id,
      bookName: book.name,
      chapter: _chapter,
      verseStart: _verseStart,
      verseEnd: _verseEnd,
    );
    final title =
        '${book.name} $_chapter:$_verseStart–$_verseEnd';
    await ref.read(memorizationRepositoryProvider).createPassageWork(
          uid: uid,
          title: title,
          selectedPassageId: 'custom',
          customPassageSpec: spec,
          startVerseReference: spec.startVerseReference,
        );
    if (mounted) {
      setState(() {
        _adding = false;
        _showAddForm = false;
      });
      widget.onChanged();
    }
  }

  Future<void> _removeWork(String workId) async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;
    await ref.read(memorizationRepositoryProvider).removePassageWork(uid, workId);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final works = widget.progress.passageWorks;
    final activeId = widget.progress.activePassageWorkId;

    return _SettingsSectionCard(
      title: 'Your passages',
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            'Each passage keeps its own progress — switch between them like '
            'documents you return to over time.',
          ),
        ),
        for (final work in works)
          ListTile(
            leading: Icon(
              work.id == activeId
                  ? Icons.folder_open
                  : Icons.folder_outlined,
            ),
            title: Text(work.title),
            subtitle: Text(
              work.id == activeId
                  ? 'Currently open · ${work.currentVerseReference}'
                  : 'Resume at ${work.currentVerseReference}',
            ),
            trailing: work.id == activeId
                ? const Chip(label: Text('Open'))
                : IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: works.length <= 1
                        ? null
                        : () => _removeWork(work.id),
                  ),
            onTap: work.id == activeId ? null : () => _openWork(work.id),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (!_showAddForm)
                OutlinedButton.icon(
                  onPressed: () => setState(() => _showAddForm = true),
                  icon: const Icon(Icons.add),
                  label: const Text('Start a new passage'),
                )
              else ...[
                CustomPassageForm(
                  books: widget.books,
                  book: _book,
                  chapter: _chapter,
                  verseStart: _verseStart,
                  verseEnd: _verseEnd,
                  saving: _adding,
                  applyLabel: 'Add passage',
                  onBookChanged: (b) => setState(() {
                    _book = b;
                    _chapter = 1;
                  }),
                  onChapterChanged: (c) => setState(() => _chapter = c),
                  onVerseStartChanged: (v) => setState(() => _verseStart = v),
                  onVerseEndChanged: (v) => setState(() => _verseEnd = v),
                  onApply: _addWork,
                ),
                TextButton(
                  onPressed: _adding
                      ? null
                      : () => setState(() => _showAddForm = false),
                  child: const Text('Cancel'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  const _SettingsSectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        initiallyExpanded: true,
        title: Text(title, style: Theme.of(context).textTheme.titleSmall),
        children: children,
      ),
    );
  }
}
