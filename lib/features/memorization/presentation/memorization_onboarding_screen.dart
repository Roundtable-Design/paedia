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
import 'package:paedia/features/memorization/domain/scripture_reference_parser.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/domain/streak_calculator.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/services/ai_memorization_tts.dart';
import 'package:paedia/features/memorization/services/memorization_audio_service.dart';
import 'package:paedia/features/memorization/presentation/widgets/custom_passage_form.dart';
import 'package:paedia/features/memorization/services/bible_api_service.dart';
import 'package:paedia/shared/layout/readable_content_width.dart';

/// First-run setup for scripture memorization.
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

  String? _suggestedPassageId;
  var _useCustomPassage = true;
  BibleBook? _customBook;
  var _customChapter = 1;
  var _customVerseStart = 1;
  var _customVerseEnd = 6;
  var _savingPassage = false;

  var _pace = 1;
  var _preset = SessionPreset.standard;
  var _gradingMode = GradingMode.hybrid;
  var _voiceSettings = const MemorizationVoiceSettings();
  var _streakEnabled = true;
  var _knownReference = '';
  var _knownCadence = ReviewCadence.weekly;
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
      _customBook ??= books.firstWhere((b) => b.id == 'psalms');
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

    String selectedId;
    CustomPassageSpec? customSpec;
    String startRef;
    String title;

    if (_useCustomPassage || _suggestedPassageId == null) {
      final book = _customBook;
      if (book == null) return;
      customSpec = CustomPassageSpec(
        bookId: book.id,
        bookName: book.name,
        chapter: _customChapter,
        verseStart: _customVerseStart,
        verseEnd: _customVerseEnd,
      );
      selectedId = 'custom';
      startRef = customSpec.startVerseReference;
      title =
          '${book.name} $_customChapter:$_customVerseStart–$_customVerseEnd';
    } else {
      final entry = _catalog!.firstWhere((e) => e.id == _suggestedPassageId);
      selectedId = entry.id;
      startRef = '${entry.bookName} ${entry.chapter}:${entry.verseStart}';
      title = entry.title;
    }

    await repo.createPassageWork(
      uid: uid,
      title: title,
      selectedPassageId: selectedId,
      customPassageSpec: customSpec,
      startVerseReference: startRef,
    );

    progress = await repo.getProgress(uid);
    progress = progress.copyWith(
      learningPaceVersesPerDay: _pace,
      sessionPreset: _preset,
      gradingMode: _gradingMode,
      voiceSettings: _voiceSettings,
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
    if (refText.isEmpty || _books == null) return;
    final uid = currentUserUid;
    if (uid.isEmpty) return;
    setState(() => _addingKnown = true);
    try {
      final resolved = resolveScriptureReference(refText, _books!);
      if (resolved == null) {
        throw const FormatException(
          'Try a reference like "Psalm 23" or "John 3:16"',
        );
      }
      final text = await BibleApiService().fetchPassage(
        passageId: 'onboarding_known',
        bookApiName: resolved.bookId,
        bookDisplayName: resolved.bookName,
        chapter: resolved.chapter,
        verseStart: resolved.verseStart,
        verseEnd: resolved.verseEnd,
      );
      final combined = text.chunks.map((c) => c.text).join(' ');
      await ref.read(memorizationRepositoryProvider).addKnownScripture(
            uid: uid,
            reference: resolved.displayReference,
            text: combined,
            cadence: _knownCadence,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added ${resolved.displayReference}'),
          ),
        );
        _knownReference = '';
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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Get started'),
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
                    books: _books ?? [],
                    suggestedId: _suggestedPassageId,
                    useCustom: _useCustomPassage,
                    customBook: _customBook,
                    customChapter: _customChapter,
                    customVerseStart: _customVerseStart,
                    customVerseEnd: _customVerseEnd,
                    saving: _savingPassage,
                    onSuggestedSelected: (id) => setState(() {
                      _suggestedPassageId = id;
                      _useCustomPassage = false;
                    }),
                    onChooseCustom: () => setState(() {
                      _useCustomPassage = true;
                      _suggestedPassageId = null;
                    }),
                    onBookChanged: (b) => setState(() {
                      _customBook = b;
                      _customChapter = 1;
                    }),
                    onChapterChanged: (c) => setState(() => _customChapter = c),
                    onVerseStartChanged: (v) =>
                        setState(() => _customVerseStart = v),
                    onVerseEndChanged: (v) =>
                        setState(() => _customVerseEnd = v),
                  ),
                  _PersonalizeStep(
                    pace: _pace,
                    preset: _preset,
                    gradingMode: _gradingMode,
                    voiceSettings: _voiceSettings,
                    onPaceChanged: (v) => setState(() => _pace = v),
                    onPresetChanged: (v) => setState(() => _preset = v),
                    onGradingChanged: (v) => setState(() => _gradingMode = v),
                    onVoiceChanged: (v) => setState(() => _voiceSettings = v),
                  ),
                  _KnownStep(
                    reference: _knownReference,
                    cadence: _knownCadence,
                    adding: _addingKnown,
                    onReferenceChanged: (v) =>
                        setState(() => _knownReference = v),
                    onCadenceChanged: (v) => setState(() => _knownCadence = v),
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
                    TextButton(onPressed: _next, child: const Text('Skip')),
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
            'listening, recall, and spaced repetition. You\'ll choose your '
            'passage, pace, and preferences — all changeable later.',
          ),
        ],
      ),
    );
  }
}

class _PassageStep extends StatelessWidget {
  const _PassageStep({
    required this.catalog,
    required this.books,
    required this.suggestedId,
    required this.useCustom,
    required this.customBook,
    required this.customChapter,
    required this.customVerseStart,
    required this.customVerseEnd,
    required this.saving,
    required this.onSuggestedSelected,
    required this.onChooseCustom,
    this.onBookChanged,
    this.onChapterChanged,
    this.onVerseStartChanged,
    this.onVerseEndChanged,
  });

  final List<PassageCatalogEntry> catalog;
  final List<BibleBook> books;
  final String? suggestedId;
  final bool useCustom;
  final BibleBook? customBook;
  final int customChapter;
  final int customVerseStart;
  final int customVerseEnd;
  final bool saving;
  final ValueChanged<String> onSuggestedSelected;
  final VoidCallback onChooseCustom;
  final ValueChanged<BibleBook>? onBookChanged;
  final ValueChanged<int>? onChapterChanged;
  final ValueChanged<int>? onVerseStartChanged;
  final ValueChanged<int>? onVerseEndChanged;

  static const _suggestedIds = {'psalm-23', 'romans-8'};

  @override
  Widget build(BuildContext context) {
    final suggestions =
        catalog.where((e) => _suggestedIds.contains(e.id)).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Choose a passage', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Pick any Bible passage to work on. Psalm 23 and Romans 8 are '
          'popular starting points, or choose your own range below.',
        ),
        const SizedBox(height: 16),
        for (final entry in suggestions)
          Card(
            child: RadioListTile<String>(
              title: Text(entry.title),
              subtitle: Text(entry.subtitle),
              value: entry.id,
              groupValue: useCustom ? null : suggestedId,
              onChanged: (v) {
                if (v != null) onSuggestedSelected(v);
              },
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onChooseCustom,
          icon: Icon(useCustom ? Icons.check_circle : Icons.menu_book_outlined),
          label: const Text('Choose any Bible passage'),
        ),
        if (useCustom) ...[
          const SizedBox(height: 12),
          CustomPassageForm(
            books: books,
            book: customBook,
            chapter: customChapter,
            verseStart: customVerseStart,
            verseEnd: customVerseEnd,
            saving: saving,
            applyLabel: 'Use this passage',
            onBookChanged: onBookChanged,
            onChapterChanged: onChapterChanged,
            onVerseStartChanged: onVerseStartChanged,
            onVerseEndChanged: onVerseEndChanged,
          ),
        ],
      ],
    );
  }
}

class _PersonalizeStep extends ConsumerWidget {
  const _PersonalizeStep({
    required this.pace,
    required this.preset,
    required this.gradingMode,
    required this.voiceSettings,
    required this.onPaceChanged,
    required this.onPresetChanged,
    required this.onGradingChanged,
    required this.onVoiceChanged,
  });

  final int pace;
  final SessionPreset preset;
  final GradingMode gradingMode;
  final MemorizationVoiceSettings voiceSettings;
  final ValueChanged<int> onPaceChanged;
  final ValueChanged<SessionPreset> onPresetChanged;
  final ValueChanged<GradingMode> onGradingChanged;
  final ValueChanged<MemorizationVoiceSettings> onVoiceChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Your preferences', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'These are starting points — you can change pace, voice, and grading '
          'anytime in Memorization settings.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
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
        const SizedBox(height: 12),
        const Text('Listen voice'),
        const SizedBox(height: 4),
        const Text(
          'AI voices are generated once per chunk and cached on your device.',
        ),
        const SizedBox(height: 8),
        ...kAiVoiceOptions.map(
          (voice) => RadioListTile<String>(
            title: Text(voice.label),
            subtitle: Text(voice.description),
            value: voice.id,
            groupValue: voiceSettings.voiceId,
            onChanged: (id) {
              if (id == null) return;
              onVoiceChanged(voiceSettings.copyWith(
                mode: MemorizationAudioMode.ai,
                voiceId: id,
              ));
            },
          ),
        ),
        FilledButton.tonalIcon(
          onPressed: () async {
            final tts = AiMemorizationTts(
              audioService: ref.read(memorizationAudioServiceProvider),
              voiceSettings: voiceSettings,
            );
            try {
              await tts.speak(
                'Blessed are the poor in spirit, for theirs is the kingdom of heaven.',
                cacheKey: 'preview_${voiceSettings.voiceId}',
              );
            } finally {
              tts.dispose();
            }
          },
          icon: const Icon(Icons.volume_up),
          label: Text('Preview ${aiVoiceOptionById(voiceSettings.voiceId)?.label ?? 'voice'}'),
        ),
        const SizedBox(height: 12),
        const Text('Grading mode'),
        const SizedBox(height: 4),
        const Text(
          'Used when you type or speak a verse from memory. Local checks your '
          'answer on-device; Hybrid uses local first then AI for borderline '
          'answers; AI always uses AI feedback.',
        ),
        ...GradingMode.values.map(
          (g) => RadioListTile<GradingMode>(
            title: Text(gradingModeLabel(g)),
            subtitle: Text(gradingModeDescription(g)),
            value: g,
            groupValue: gradingMode,
            onChanged: (v) {
              if (v != null) onGradingChanged(v);
            },
          ),
        ),
      ],
    );
  }
}

class _KnownStep extends StatelessWidget {
  const _KnownStep({
    required this.reference,
    required this.cadence,
    required this.adding,
    required this.onReferenceChanged,
    required this.onCadenceChanged,
    required this.onAdd,
  });

  final String reference;
  final ReviewCadence cadence;
  final bool adding;
  final ValueChanged<String> onReferenceChanged;
  final ValueChanged<ReviewCadence> onCadenceChanged;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Scriptures you already know',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Add passages you\'ve already memorized and we\'ll schedule gentle '
            'reminders at your chosen cadence so they stay fresh.',
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Reference (e.g. Psalm 23 or John 3:16)',
              border: OutlineInputBorder(),
            ),
            onChanged: onReferenceChanged,
          ),
          const SizedBox(height: 12),
          DropdownMenu<ReviewCadence>(
            initialSelection: cadence,
            label: const Text('Reminder cadence'),
            dropdownMenuEntries: ReviewCadence.values
                .where((c) => c != ReviewCadence.custom)
                .map(
                  (c) => DropdownMenuEntry(
                    value: c,
                    label: reviewCadenceLabel(c),
                  ),
                )
                .toList(),
            onSelected: (v) {
              if (v != null) onCadenceChanged(v);
            },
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
          const Text(
            'Optional — you can turn streak tracking on or off later in settings.',
          ),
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
            'You can adjust anything you chose here in settings.',
          ),
        ],
      ),
    );
  }
}

String gradingModeLabel(GradingMode mode) {
  return switch (mode) {
    GradingMode.local => 'Local',
    GradingMode.hybrid => 'Hybrid (recommended)',
    GradingMode.ai => 'AI',
  };
}

String gradingModeDescription(GradingMode mode) {
  return switch (mode) {
    GradingMode.local =>
      'Fast, offline fuzzy match when you type or speak from memory.',
    GradingMode.hybrid =>
      'Local first; AI only when your answer is close but not exact.',
    GradingMode.ai => 'AI feedback on every typed or spoken recitation.',
  };
}
