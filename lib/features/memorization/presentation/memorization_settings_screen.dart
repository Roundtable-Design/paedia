import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '/auth/firebase_auth/auth_util.dart';
import 'package:paedia/features/memorization/data/bible_books.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/data/memorization_reminder_settings.dart';
import 'package:paedia/features/memorization/data/memorization_voice_settings.dart';
import 'package:paedia/features/memorization/data/memorization_preferences.dart';
import 'package:paedia/features/memorization/data/known_scripture.dart';
import 'package:paedia/features/memorization/domain/mastery_gating.dart';
import 'package:paedia/features/memorization/domain/streak_calculator.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/services/memorization_reminder_service.dart';
import 'package:paedia/features/memorization/presentation/memorization_onboarding_screen.dart';
import 'package:paedia/features/memorization/services/bible_api_service.dart';
import '/core/providers/repositories_provider.dart';
import '/data/models/group.dart';
import 'package:paedia/shared/layout/readable_content_width.dart';

/// Settings for scripture memorization (passage, pace, grading).
class MemorizationSettingsScreen extends ConsumerStatefulWidget {
  const MemorizationSettingsScreen({super.key});

  static const routeName = 'MemorizeSettings';
  static const routePath = '/memorize/settings';

  @override
  ConsumerState<MemorizationSettingsScreen> createState() =>
      _MemorizationSettingsScreenState();
}

class _MemorizationSettingsScreenState
    extends ConsumerState<MemorizationSettingsScreen> {
  List<PassageCatalogEntry>? _catalog;
  List<BibleBook>? _books;
  var _loading = true;
  var _savingCustom = false;

  BibleBook? _customBook;
  var _customChapter = 1;
  var _customVerseStart = 1;
  var _customVerseEnd = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final catalog = await loadPassageCatalog();
    final books = await loadBibleBooks();
    if (!mounted) return;
    setState(() {
      _catalog = catalog;
      _books = books;
      _loading = false;
      _customBook ??= books.firstWhere((b) => b.id == 'matthew');
    });
  }

  Future<void> _save(UserMemorizationProgress progress) async {
    await ref.read(memorizationRepositoryProvider).saveProgress(progress);
    ref.invalidate(memorizationPassageProvider);
    ref.invalidate(todayMemorizationSessionProvider);
  }

  Future<void> _saveVoiceSettings(
    UserMemorizationProgress progress,
    MemorizationVoiceSettings voiceSettings,
  ) async {
    await _save(progress.copyWith(voiceSettings: voiceSettings));
  }

  Future<void> _previewVoice(MemorizationVoiceSettings settings) async {
    final tts = ref.read(memorizationTtsProvider);
    await tts.speak(
      'Blessed are the poor in spirit, for theirs is the kingdom of heaven.',
      cacheKey: 'preview_${settings.voiceId}',
    );
  }

  Future<void> _saveReminders(
    UserMemorizationProgress progress,
    MemorizationReminderSettings reminders,
  ) async {
    final updated = progress.copyWith(reminderSettings: reminders);
    await _save(updated);
    if (reminders.enabled) {
      await MemorizationReminderService.instance.requestPermissions();
    }
    await MemorizationReminderService.instance.applySettings(reminders);
  }

  Future<void> _selectPassage(
    UserMemorizationProgress progress,
    PassageCatalogEntry entry,
  ) async {
    if (entry.id == 'custom') {
      await _save(progress.copyWith(selectedPassageId: 'custom'));
      return;
    }

    if (progress.chunkProgress.isNotEmpty &&
        progress.selectedPassageId != entry.id) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Change passage?'),
          content: const Text(
            'Switching passages will clear your progress for the current passage.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Change'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    final startRef = entry.source == PassageSourceType.bibleApi
        ? '${entry.bookName} ${entry.chapter}:${entry.verseStart}'
        : 'Matthew 5:1';

    await _save(
      progress.copyWith(
        selectedPassageId: entry.id,
        customPassageSpec: null,
        currentVerseReference: startRef,
        chunkProgress: {},
      ),
    );
  }

  Future<void> _applyCustomPassage(UserMemorizationProgress progress) async {
    final book = _customBook;
    if (book == null) return;
    setState(() => _savingCustom = true);
    final spec = CustomPassageSpec(
      bookId: book.id,
      bookName: book.name,
      chapter: _customChapter,
      verseStart: _customVerseStart,
      verseEnd: _customVerseEnd,
    );
    await _save(
      progress.copyWith(
        selectedPassageId: 'custom',
        customPassageSpec: spec,
        currentVerseReference: spec.startVerseReference,
        chunkProgress: {},
      ),
    );
    if (mounted) setState(() => _savingCustom = false);
  }

  Future<void> _markThroughVerse(
    UserMemorizationProgress progress,
    MemorizationPassage passage,
    String throughVerse,
  ) async {
    final repo = ref.read(memorizationRepositoryProvider);
    await repo.markMemorizedThroughVerse(
      uid: progress.uid,
      passage: passage,
      throughVerseReference: throughVerse,
    );
    ref.invalidate(memorizationPassageProvider);
    ref.invalidate(todayMemorizationSessionProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Marked through $throughVerse as memorized')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(memorizationProgressProvider).value;
    final passageAsync = ref.watch(memorizationPassageProvider);
    final uid = currentUserUid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Memorization settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/memorize'),
        ),
      ),
      body: _loading || progress == null
          ? const Center(child: CircularProgressIndicator())
          : ReadableContentWidth(
              padding: const EdgeInsets.all(16),
              child: ListView(
                children: [
                  Text('Passage',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  ...?_catalog?.map((entry) {
                    return RadioListTile<String>(
                      title: Text(entry.title),
                      subtitle: Text(entry.subtitle),
                      value: entry.id,
                      groupValue: progress.selectedPassageId,
                      onChanged: uid.isEmpty
                          ? null
                          : (_) => _selectPassage(progress, entry),
                    );
                  }),
                  if (progress.selectedPassageId == 'custom') ...[
                    const SizedBox(height: 8),
                    _CustomPassageForm(
                      books: _books ?? [],
                      book: _customBook,
                      chapter: _customChapter,
                      verseStart: _customVerseStart,
                      verseEnd: _customVerseEnd,
                      saving: _savingCustom,
                      onBookChanged: (b) => setState(() {
                        _customBook = b;
                        _customChapter = 1;
                      }),
                      onChapterChanged: (c) =>
                          setState(() => _customChapter = c),
                      onVerseStartChanged: (v) =>
                          setState(() => _customVerseStart = v),
                      onVerseEndChanged: (v) =>
                          setState(() => _customVerseEnd = v),
                      onApply: uid.isEmpty
                          ? null
                          : () => _applyCustomPassage(progress),
                    ),
                  ],
                  passageAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(16),
                      child: LinearProgressIndicator(),
                    ),
                    error: (e, _) => Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text('Could not load passage: $e'),
                    ),
                    data: (passage) {
                      final verses =
                          orderedVerseReferencesFromChunks(passage.chunks);
                      if (verses.isEmpty) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Divider(height: 32),
                          Text(
                            'Where to start',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Skip verses you already know. New sessions begin at this verse.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          DropdownMenu<String>(
                            initialSelection: verses.contains(
                              progress.currentVerseReference,
                            )
                                ? progress.currentVerseReference
                                : verses.first,
                            dropdownMenuEntries: [
                              for (final v in verses)
                                DropdownMenuEntry(value: v, label: v),
                            ],
                            onSelected: uid.isEmpty
                                ? null
                                : (v) {
                                    if (v == null) return;
                                    _save(progress.copyWith(
                                      currentVerseReference: v,
                                    ));
                                  },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Already memorized',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Mark everything through a verse as done and jump to the next.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          _MarkThroughVerseButton(
                            verses: verses,
                            enabled: uid.isNotEmpty,
                            onMark: (through) => _markThroughVerse(
                              progress,
                              passage,
                              through,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const Divider(height: 32),
                  Text(
                    'Learning pace',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'How many new verses to introduce per session.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 1, label: Text('1 verse/session')),
                      ButtonSegment(value: 2, label: Text('2 verses/session')),
                    ],
                    selected: {progress.learningPaceVersesPerDay.clamp(1, 2)},
                    onSelectionChanged: uid.isEmpty
                        ? null
                        : (values) {
                            _save(progress.copyWith(
                              learningPaceVersesPerDay: values.first,
                            ));
                          },
                  ),
                  const Divider(height: 32),
                  Text(
                    'Session length',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  ...SessionPreset.values.map((preset) {
                    return RadioListTile<SessionPreset>(
                      title: Text(sessionPresetLabel(preset.name)),
                      subtitle: Text(
                        '~${estimatedMinutesForPreset(preset)} min',
                      ),
                      value: preset,
                      groupValue: progress.sessionPreset,
                      onChanged: uid.isEmpty
                          ? null
                          : (value) {
                              if (value == null) return;
                              _save(progress.copyWith(sessionPreset: value));
                            },
                    );
                  }),
                  const Divider(height: 32),
                  Text(
                    'Listen voice',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'AI voices are generated once per verse chunk and saved on your device for replay. Device voice uses your browser or phone speaker.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<MemorizationAudioMode>(
                    segments: const [
                      ButtonSegment(
                        value: MemorizationAudioMode.ai,
                        label: Text('AI voice'),
                        icon: Icon(Icons.auto_awesome),
                      ),
                      ButtonSegment(
                        value: MemorizationAudioMode.device,
                        label: Text('Device'),
                        icon: Icon(Icons.record_voice_over),
                      ),
                    ],
                    selected: {progress.voiceSettings.mode},
                    onSelectionChanged: uid.isEmpty
                        ? null
                        : (values) {
                            _saveVoiceSettings(
                              progress,
                              progress.voiceSettings
                                  .copyWith(mode: values.first),
                            );
                          },
                  ),
                  if (progress.voiceSettings.mode ==
                      MemorizationAudioMode.ai) ...[
                    const SizedBox(height: 12),
                    ...kAiVoiceOptions.map((voice) {
                      return RadioListTile<String>(
                        title: Text(voice.label),
                        subtitle: Text(voice.description),
                        value: voice.id,
                        groupValue: progress.voiceSettings.voiceId,
                        onChanged: uid.isEmpty
                            ? null
                            : (value) {
                                if (value == null) return;
                                _saveVoiceSettings(
                                  progress,
                                  progress.voiceSettings
                                      .copyWith(voiceId: value),
                                );
                              },
                      );
                    }),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: uid.isEmpty
                            ? null
                            : () => _previewVoice(progress.voiceSettings),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Preview voice'),
                      ),
                    ),
                  ],
                  const Divider(height: 32),
                  Text(
                    'Grading mode',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  ...GradingMode.values.map((mode) {
                    return RadioListTile<GradingMode>(
                      title: Text(mode.name),
                      subtitle: Text(_gradingDescription(mode)),
                      value: mode,
                      groupValue: progress.gradingMode,
                      onChanged: uid.isEmpty
                          ? null
                          : (value) {
                              if (value == null) return;
                              _save(progress.copyWith(gradingMode: value));
                            },
                    );
                  }),
                  const Divider(height: 32),
                  Text(
                    'Daily reminders',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Get notified to practice memorization. Mobile uses scheduled alerts; web uses browser notifications when the app is open.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  SwitchListTile(
                    title: const Text('Reminders enabled'),
                    value: progress.reminderSettings.enabled,
                    onChanged: uid.isEmpty
                        ? null
                        : (v) => _saveReminders(
                              progress,
                              progress.reminderSettings.copyWith(enabled: v),
                            ),
                  ),
                  ListTile(
                    title: const Text('Primary reminder'),
                    subtitle: Text(
                      _formatTime(
                        progress.reminderSettings.hour,
                        progress.reminderSettings.minute,
                      ),
                    ),
                    trailing: const Icon(Icons.schedule),
                    onTap: uid.isEmpty
                        ? null
                        : () => _pickTime(
                              context,
                              progress.reminderSettings.hour,
                              progress.reminderSettings.minute,
                              (h, m) => _saveReminders(
                                progress,
                                progress.reminderSettings.copyWith(
                                  hour: h,
                                  minute: m,
                                ),
                              ),
                            ),
                  ),
                  SwitchListTile(
                    title: const Text('Second reminder'),
                    value: progress.reminderSettings.secondReminderEnabled,
                    onChanged: uid.isEmpty
                        ? null
                        : (v) => _saveReminders(
                              progress,
                              progress.reminderSettings
                                  .copyWith(secondReminderEnabled: v),
                            ),
                  ),
                  if (progress.reminderSettings.secondReminderEnabled)
                    ListTile(
                      title: const Text('Evening reminder'),
                      subtitle: Text(
                        _formatTime(
                          progress.reminderSettings.secondHour,
                          progress.reminderSettings.secondMinute,
                        ),
                      ),
                      onTap: uid.isEmpty
                          ? null
                          : () => _pickTime(
                                context,
                                progress.reminderSettings.secondHour,
                                progress.reminderSettings.secondMinute,
                                (h, m) => _saveReminders(
                                  progress,
                                  progress.reminderSettings.copyWith(
                                    secondHour: h,
                                    secondMinute: m,
                                  ),
                                ),
                              ),
                    ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var i = 0; i < weekdayLabels.length; i++)
                        FilterChip(
                          label: Text(weekdayLabels[i]),
                          selected: progress.reminderSettings.weekdays
                              .contains(i + 1),
                          onSelected: uid.isEmpty
                              ? null
                              : (selected) {
                                  final days = List<int>.from(
                                    progress.reminderSettings.weekdays,
                                  );
                                  if (selected) {
                                    days.add(i + 1);
                                  } else {
                                    days.remove(i + 1);
                                  }
                                  days.sort();
                                  _saveReminders(
                                    progress,
                                    progress.reminderSettings.copyWith(
                                      weekdays: days,
                                    ),
                                  );
                                },
                        ),
                    ],
                  ),
                  const Divider(height: 32),
                  _SettingsSection(
                    title: 'Daily practice',
                    children: [
                      SwitchListTile(
                        title: const Text('Track daily streak'),
                        subtitle: Text(
                          'Sessions of at least ${minimumSessionDuration.inMinutes} min count. '
                          '${progress.streak.freezesRemaining} freeze(s) left this month.',
                        ),
                        value: progress.preferences.streakEnabled,
                        onChanged: uid.isEmpty
                            ? null
                            : (v) => _save(
                                  progress.copyWith(
                                    preferences: progress.preferences
                                        .copyWith(streakEnabled: v),
                                  ),
                                ),
                      ),
                      ListTile(
                        title: const Text('Session preview'),
                        subtitle: Text(
                          '${sessionPresetLabel(progress.sessionPreset.name)} · '
                          '${progress.learningPaceVersesPerDay} new verse(s)/session',
                        ),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Drills & grading',
                    children: [
                      for (final drill
                          in MemorizationPreferences.kDefaultEnabledDrills)
                        CheckboxListTile(
                          title: Text(drill.name),
                          subtitle: Text(drillTypeDescription(drill)),
                          value: progress.preferences.enabledDrills
                              .contains(drill),
                          onChanged: uid.isEmpty
                              ? null
                              : (checked) {
                                  final drills = Set<DrillType>.from(
                                    progress.preferences.enabledDrills,
                                  );
                                  if (checked == true) {
                                    drills.add(drill);
                                  } else {
                                    drills.remove(drill);
                                  }
                                  if (drills.isEmpty) return;
                                  _save(
                                    progress.copyWith(
                                      preferences: progress.preferences
                                          .copyWith(enabledDrills: drills),
                                    ),
                                  );
                                },
                        ),
                    ],
                  ),
                  _KnownScripturesSection(
                    progress: progress,
                    uid: uid,
                    onSave: _save,
                  ),
                  _AccountabilitySection(
                    progress: progress,
                    uid: uid,
                    onSave: _save,
                  ),
                  _SettingsSection(
                    title: 'Advanced',
                    children: [
                      ListTile(
                        leading: const Icon(Icons.replay),
                        title: const Text('Replay setup wizard'),
                        onTap: uid.isEmpty
                            ? null
                            : () => context.push(
                                  MemorizationOnboardingScreen.routePath,
                                ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.delete_outline),
                        title: const Text('Clear local progress'),
                        onTap: uid.isEmpty
                            ? null
                            : () => _confirmClearProgress(progress),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  String _gradingDescription(GradingMode mode) {
    return switch (mode) {
      GradingMode.local => 'Offline fuzzy match only',
      GradingMode.hybrid => 'Local first, AI for borderline (recommended)',
      GradingMode.ai => 'Always use AI grading',
    };
  }

  String _formatTime(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickTime(
    BuildContext context,
    int hour,
    int minute,
    void Function(int hour, int minute) onPicked,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
    );
    if (picked != null) onPicked(picked.hour, picked.minute);
  }

  Future<void> _confirmClearProgress(UserMemorizationProgress progress) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear progress?'),
        content: const Text(
          'This removes all local memorization progress for this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _save(
      UserMemorizationProgress(uid: progress.uid).copyWith(
        onboardingComplete: progress.onboardingComplete,
        preferences: progress.preferences,
        reminderSettings: progress.reminderSettings,
        voiceSettings: progress.voiceSettings,
      ),
    );
    ref.invalidate(memorizationPassageProvider);
    ref.invalidate(todayMemorizationSessionProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Local progress cleared')),
    );
  }
}

class _CustomPassageForm extends StatelessWidget {
  const _CustomPassageForm({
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
  });

  final List<BibleBook> books;
  final BibleBook? book;
  final int chapter;
  final int verseStart;
  final int verseEnd;
  final bool saving;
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
                    initialValue: '$chapter',
                    decoration: const InputDecoration(
                      labelText: 'Chapter',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) {
                      final n = int.tryParse(v);
                      if (n != null && n >= 1 && n <= maxChapter) {
                        onChapterChanged?.call(n);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    initialValue: '$verseStart',
                    decoration: const InputDecoration(
                      labelText: 'From verse',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) {
                      final n = int.tryParse(v);
                      if (n != null && n >= 1) onVerseStartChanged?.call(n);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    initialValue: '$verseEnd',
                    decoration: const InputDecoration(
                      labelText: 'To verse',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) {
                      final n = int.tryParse(v);
                      if (n != null && n >= 1) onVerseEndChanged?.call(n);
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
                  : const Text('Load passage'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MarkThroughVerseButton extends StatefulWidget {
  const _MarkThroughVerseButton({
    required this.verses,
    required this.onMark,
    this.enabled = true,
  });

  final List<String> verses;
  final Future<void> Function(String throughVerse) onMark;
  final bool enabled;

  @override
  State<_MarkThroughVerseButton> createState() =>
      _MarkThroughVerseButtonState();
}

class _MarkThroughVerseButtonState extends State<_MarkThroughVerseButton> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.verses.first;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: DropdownMenu<String>(
            initialSelection: _selected,
            dropdownMenuEntries: [
              for (final v in widget.verses)
                DropdownMenuEntry(value: v, label: v),
            ],
            onSelected: widget.enabled
                ? (v) {
                    if (v != null) setState(() => _selected = v);
                  }
                : null,
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.tonal(
          onPressed: widget.enabled ? () => widget.onMark(_selected) : null,
          child: const Text('Mark known'),
        ),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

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

class _KnownScripturesSection extends ConsumerStatefulWidget {
  const _KnownScripturesSection({
    required this.progress,
    required this.uid,
    required this.onSave,
  });

  final UserMemorizationProgress progress;
  final String uid;
  final Future<void> Function(UserMemorizationProgress) onSave;

  @override
  ConsumerState<_KnownScripturesSection> createState() =>
      _KnownScripturesSectionState();
}

class _KnownScripturesSectionState extends ConsumerState<_KnownScripturesSection> {
  final _referenceController = TextEditingController();
  var _cadence = ReviewCadence.weekly;
  var _adding = false;

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _addKnown() async {
    final refText = _referenceController.text.trim();
    if (refText.isEmpty || widget.uid.isEmpty) return;
    setState(() => _adding = true);
    try {
      final parsed = parseScriptureReference(refText);
      if (parsed == null) throw const FormatException('Invalid reference');
      final passage = await BibleApiService().fetchPassage(
        passageId: 'settings_known',
        bookApiName: parsed.bookId,
        bookDisplayName: parsed.bookName,
        chapter: parsed.chapter,
        verseStart: parsed.verseStart,
        verseEnd: parsed.verseEnd ?? parsed.verseStart,
      );
      final text = passage.chunks.map((c) => c.text).join(' ');
      await ref.read(memorizationRepositoryProvider).addKnownScripture(
            uid: widget.uid,
            reference: refText,
            text: text,
            cadence: _cadence,
          );
      _referenceController.clear();
      ref.invalidate(memorizationProgressProvider);
      ref.invalidate(todayMemorizationSessionProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added $refText')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final known = widget.progress.knownScriptures;
    return _SettingsSection(
      title: 'Known scriptures',
      children: [
        if (known.isEmpty)
          const ListTile(
            subtitle: Text('No known scriptures yet.'),
          ),
        for (final entry in known)
          ListTile(
            title: Text(entry.reference),
            subtitle: Text(reviewCadenceLabel(entry.cadence)),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: widget.uid.isEmpty
                  ? null
                  : () async {
                      await ref
                          .read(memorizationRepositoryProvider)
                          .removeKnownScripture(
                            uid: widget.uid,
                            knownId: entry.id,
                          );
                      ref.invalidate(memorizationProgressProvider);
                    },
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _referenceController,
                decoration: const InputDecoration(
                  labelText: 'Add by reference',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              DropdownMenu<ReviewCadence>(
                initialSelection: _cadence,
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
                  if (v != null) setState(() => _cadence = v);
                },
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _adding || widget.uid.isEmpty ? null : _addKnown,
                child: _adding
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Add scripture'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountabilitySection extends ConsumerWidget {
  const _AccountabilitySection({
    required this.progress,
    required this.uid,
    required this.onSave,
  });

  final UserMemorizationProgress progress;
  final String uid;
  final Future<void> Function(UserMemorizationProgress) onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = progress.accountabilitySettings;
    final groupsRepo = ref.watch(groupsRepositoryProvider);

    return _SettingsSection(
      title: 'Accountability',
      children: [
        SwitchListTile(
          title: const Text('Share progress with mainstay'),
          subtitle: const Text(
            'Your mainstay can see passage title, completion %, and streak.',
          ),
          value: settings.shareWithMainstay,
          onChanged: uid.isEmpty
              ? null
              : (v) => onSave(
                    progress.copyWith(
                      accountabilitySettings:
                          settings.copyWith(shareWithMainstay: v),
                    ),
                  ),
        ),
        StreamBuilder<PaediaGroup?>(
          stream: groupsRepo.watchCurrentUserGroup(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const ListTile(
                title: Text('Mainstay'),
                subtitle: Text('Loading group…'),
              );
            }
            final group = snapshot.data;
            if (group == null) {
              return const ListTile(
                title: Text('Mainstay'),
                subtitle: Text('No group assigned.'),
              );
            }
            final candidates =
                group.memberIds.where((id) => id != uid).toList();
            if (candidates.isEmpty) {
              return const ListTile(
                title: Text('Mainstay'),
                subtitle: Text('No other members in your group.'),
              );
            }
            return ListTile(
              title: const Text('Mainstay'),
              subtitle: Text(
                settings.mainstayUid == null
                    ? 'Choose a group member'
                    : 'Selected',
              ),
              trailing: DropdownMenu<String>(
                initialSelection: settings.mainstayUid,
                dropdownMenuEntries: [
                  for (final memberId in candidates)
                    DropdownMenuEntry(
                      value: memberId,
                      label: memberId.substring(0, 8),
                    ),
                ],
                onSelected: uid.isEmpty
                    ? null
                    : (v) => onSave(
                          progress.copyWith(
                            accountabilitySettings: settings.copyWith(
                              mainstayUid: v,
                              clearMainstay: v == null,
                            ),
                          ),
                        ),
              ),
            );
          },
        ),
      ],
    );
  }
}
