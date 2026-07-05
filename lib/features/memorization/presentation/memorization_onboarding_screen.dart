import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '/auth/firebase_auth/auth_util.dart';
import 'package:paedia/features/memorization/data/bible_books.dart';
import 'package:paedia/features/memorization/data/known_scripture.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/data/memorization_preferences.dart';
import 'package:paedia/features/memorization/data/memorization_voice_settings.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/domain/streak_calculator.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/services/bible_api_service.dart';
import 'package:paedia/shared/layout/readable_content_width.dart';

/// First-run wizard for scripture memorization setup.
class MemorizationOnboardingScreen extends ConsumerStatefulWidget {
  const MemorizationOnboardingScreen({super.key});

  static const routeName = 'MemorizeOnboarding';
  static const routePath = '/memorize/onboarding';

  @override
  ConsumerState<MemorizationOnboardingScreen> createState() =>
      _MemorizationOnboardingScreenState();
}

class _MemorizationOnboardingScreenState
    extends ConsumerState<MemorizationOnboardingScreen> {
  final _pageController = PageController();
  var _step = 0;
  List<PassageCatalogEntry>? _catalog;
  List<BibleBook>? _books;
  var _loading = true;

  String _selectedPassageId = 'matthew-5';
  var _pace = 1;
  var _preset = SessionPreset.standard;
  var _gradingMode = GradingMode.hybrid;
  var _streakEnabled = true;
  var _knownReference = '';
  var _addingKnown = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final catalog = await loadPassageCatalog();
    final books = await loadBibleBooks();
    if (!mounted) return;
    setState(() {
      _catalog = catalog;
      _books = books;
      _loading = false;
    });
  }

  void _next() {
    if (_step >= 5) {
      _finish();
      return;
    }
    setState(() => _step++);
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _back() {
    if (_step == 0) return;
    setState(() => _step--);
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _finish() async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;
    final repo = ref.read(memorizationRepositoryProvider);
    var progress = await repo.getProgress(uid);

    final entry = _catalog?.firstWhere(
      (e) => e.id == _selectedPassageId,
      orElse: () => _catalog!.first,
    );
    final startRef = entry?.source == PassageSourceType.bibleApi
        ? '${entry!.bookName} ${entry.chapter}:${entry.verseStart}'
        : 'Matthew 5:1';

    progress = progress.copyWith(
      selectedPassageId: _selectedPassageId,
      currentVerseReference: startRef,
      learningPaceVersesPerDay: _pace,
      sessionPreset: _preset,
      gradingMode: _gradingMode,
      preferences: progress.preferences.copyWith(streakEnabled: _streakEnabled),
    );
    await repo.saveProgress(progress);
    await repo.setOnboardingComplete(uid);
    ref.invalidate(memorizationProgressProvider);
    ref.invalidate(memorizationPassageProvider);
    if (!mounted) return;
    context.go('/memorize');
  }

  Future<void> _addKnownScripture() async {
    final refText = _knownReference.trim();
    if (refText.isEmpty) return;
    final uid = currentUserUid;
    if (uid.isEmpty) return;
    setState(() => _addingKnown = true);
    try {
      final parsed = parseScriptureReference(refText);
      if (parsed == null) throw FormatException('Invalid reference');
      final text = await BibleApiService().fetchPassage(
        passageId: 'onboarding_known',
        bookApiName: parsed.bookId,
        bookDisplayName: parsed.bookName,
        chapter: parsed.chapter,
        verseStart: parsed.verseStart,
        verseEnd: parsed.verseEnd ?? parsed.verseStart,
      );
      final combined = text.chunks.map((c) => c.text).join(' ');
      await ref.read(memorizationRepositoryProvider).addKnownScripture(
            uid: uid,
            reference: refText,
            text: combined,
            cadence: ReviewCadence.weekly,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added $refText to known scriptures')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add scripture: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _addingKnown = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Memorization setup'),
        leading: _step > 0
            ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: _back)
            : null,
      ),
      body: ReadableContentWidth(
        child: Column(
          children: [
            LinearProgressIndicator(value: (_step + 1) / 6),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _WelcomeStep(theme: theme),
                  _PassageStep(
                    catalog: _catalog ?? [],
                    selectedId: _selectedPassageId,
                    onSelected: (id) => setState(() => _selectedPassageId = id),
                  ),
                  _PersonalizeStep(
                    pace: _pace,
                    preset: _preset,
                    gradingMode: _gradingMode,
                    onPaceChanged: (v) => setState(() => _pace = v),
                    onPresetChanged: (v) => setState(() => _preset = v),
                    onGradingChanged: (v) => setState(() => _gradingMode = v),
                  ),
                  _KnownStep(
                    reference: _knownReference,
                    adding: _addingKnown,
                    onReferenceChanged: (v) =>
                        setState(() => _knownReference = v),
                    onAdd: _addKnownScripture,
                  ),
                  _StreakStep(
                    enabled: _streakEnabled,
                    onChanged: (v) => setState(() => _streakEnabled = v),
                  ),
                  _DoneStep(theme: theme),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (_step == 3)
                    TextButton(
                      onPressed: _next,
                      child: const Text('Add later'),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _next,
                    child: Text(_step == 5 ? 'Start memorizing' : 'Continue'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.psychology_outlined,
              size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text('Welcome to Scripture memorization',
              style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          const Text(
            'Short daily drills help you internalize God\'s word through '
            'listening, recall, and spaced repetition. This wizard sets up '
            'your passage, pace, and preferences.',
          ),
        ],
      ),
    );
  }
}

class _PassageStep extends StatelessWidget {
  const _PassageStep({
    required this.catalog,
    required this.selectedId,
    required this.onSelected,
  });

  final List<PassageCatalogEntry> catalog;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Pick your passage',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final entry in catalog.where((e) => e.available))
          RadioListTile<String>(
            title: Text(entry.title),
            subtitle: Text(entry.subtitle),
            value: entry.id,
            groupValue: selectedId,
            onChanged: (v) {
              if (v != null) onSelected(v);
            },
          ),
      ],
    );
  }
}

class _PersonalizeStep extends ConsumerWidget {
  const _PersonalizeStep({
    required this.pace,
    required this.preset,
    required this.gradingMode,
    required this.onPaceChanged,
    required this.onPresetChanged,
    required this.onGradingChanged,
  });

  final int pace;
  final SessionPreset preset;
  final GradingMode gradingMode;
  final ValueChanged<int> onPaceChanged;
  final ValueChanged<SessionPreset> onPresetChanged;
  final ValueChanged<GradingMode> onGradingChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Personalize', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        const Text('New verses per session'),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 1, label: Text('1')),
            ButtonSegment(value: 2, label: Text('2')),
          ],
          selected: {pace},
          onSelectionChanged: (v) => onPaceChanged(v.first),
        ),
        const SizedBox(height: 16),
        const Text('Session length'),
        ...SessionPreset.values.map(
          (p) => RadioListTile<SessionPreset>(
            title: Text(sessionPresetLabel(p.name)),
            value: p,
            groupValue: preset,
            onChanged: (v) {
              if (v != null) onPresetChanged(v);
            },
          ),
        ),
        const SizedBox(height: 8),
        const Text('Grading mode'),
        ...GradingMode.values.map(
          (g) => RadioListTile<GradingMode>(
            title: Text(g.name),
            value: g,
            groupValue: gradingMode,
            onChanged: (v) {
              if (v != null) onGradingChanged(v);
            },
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: () async {
            final tts = ref.read(memorizationTtsProvider);
            await tts.speak(
              'Blessed are the poor in spirit.',
              cacheKey: 'onboarding_preview',
            );
          },
          icon: const Icon(Icons.volume_up),
          label: const Text('Preview listen voice'),
        ),
      ],
    );
  }
}

class _KnownStep extends StatelessWidget {
  const _KnownStep({
    required this.reference,
    required this.adding,
    required this.onReferenceChanged,
    required this.onAdd,
  });

  final String reference;
  final bool adding;
  final ValueChanged<String> onReferenceChanged;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Already know some?',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Add scriptures you already know and we\'ll schedule gentle '
            'reviews on your chosen cadence.',
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Reference (e.g. John 3:16)',
              border: OutlineInputBorder(),
            ),
            onChanged: onReferenceChanged,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: adding ? null : onAdd,
            child: adding
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Add scripture'),
          ),
        ],
      ),
    );
  }
}

class _StreakStep extends StatelessWidget {
  const _StreakStep({required this.enabled, required this.onChanged});

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Daily streak', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Track my practice streak'),
            subtitle: Text(
              'Sessions of at least ${minimumSessionDuration.inMinutes} minutes '
              'count. You get 1 streak freeze per month for a missed day.',
            ),
            value: enabled,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _DoneStep extends StatelessWidget {
  const _DoneStep({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline,
              size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text('You\'re ready!', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          const Text(
            'Start your first session from the Memorize home screen. '
            'You can change any of these settings later.',
          ),
        ],
      ),
    );
  }
}

/// Parses "Book Chapter:Verse" or "Book Chapter:Start-End" references.
ParsedScriptureRef? parseScriptureReference(String input) {
  final match = RegExp(r'^(.+?)\s+(\d+):(\d+)(?:-(\d+))?$').firstMatch(input.trim());
  if (match == null) return null;
  final bookName = match.group(1)!.trim();
  final chapter = int.parse(match.group(2)!);
  final verseStart = int.parse(match.group(3)!);
  final verseEnd = match.group(4) != null ? int.parse(match.group(4)!) : null;
  final bookId = bookName.toLowerCase().replaceAll(' ', '');
  return ParsedScriptureRef(
    bookId: bookId,
    bookName: bookName,
    chapter: chapter,
    verseStart: verseStart,
    verseEnd: verseEnd,
  );
}

class ParsedScriptureRef {
  const ParsedScriptureRef({
    required this.bookId,
    required this.bookName,
    required this.chapter,
    required this.verseStart,
    this.verseEnd,
  });

  final String bookId;
  final String bookName;
  final int chapter;
  final int verseStart;
  final int? verseEnd;
}
