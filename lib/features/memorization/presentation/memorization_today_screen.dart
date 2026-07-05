import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '/auth/firebase_auth/auth_util.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/presentation/widgets/chunk_session_flow.dart';
import 'package:paedia/features/memorization/presentation/widgets/verse_picker.dart';
import 'package:paedia/features/memorization/services/memorization_reminder_service.dart';

/// Home screen for the scripture memorization module (FR-7.1).
class MemorizationTodayScreen extends ConsumerStatefulWidget {
  const MemorizationTodayScreen({super.key});

  static const routeName = 'Memorize';
  static const routePath = '/memorize';

  @override
  ConsumerState<MemorizationTodayScreen> createState() =>
      _MemorizationTodayScreenState();
}

class _MemorizationTodayScreenState
    extends ConsumerState<MemorizationTodayScreen> with WidgetsBindingObserver {
  ComposedSession? _activeSession;
  var _chunkIndex = 0;
  var _sessionStarted = false;
  var _sessionComplete = false;
  DateTime? _sessionStartTime;
  final _practicedChunkIds = <String>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkReminders();
      _checkOnboarding();
    });
  }

  void _checkOnboarding() {
    final progress = ref.read(memorizationProgressProvider).value;
    if (progress != null &&
        !progress.onboardingComplete &&
        mounted) {
      context.go('/memorize/onboarding');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkReminders();
    }
  }

  Future<void> _checkReminders() async {
    final progress = ref.read(memorizationProgressProvider).value;
    if (progress == null) return;
    await MemorizationReminderService.instance
        .checkDueReminders(progress.reminderSettings);
  }

  Future<void> _jumpToVerse(
      String verseRef, MemorizationPassage passage) async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;

    await ref.read(memorizationRepositoryProvider).setStartVerse(
          uid: uid,
          verseReference: verseRef,
        );
    ref.invalidate(todayMemorizationSessionProvider);

    if (_sessionStarted && _activeSession != null) {
      final idx = _activeSession!.chunks.indexWhere((sc) {
        final c = passage.chunkById(sc.chunkId);
        return c?.verseReference == verseRef;
      });
      if (idx >= 0) {
        setState(() => _chunkIndex = idx);
        return;
      }
    }

    final verseChunks =
        passage.chunks.where((c) => c.verseReference == verseRef).toList();
    if (verseChunks.isEmpty) return;

    setState(() {
      _activeSession = ComposedSession(
        chunks: [
          for (final c in verseChunks)
            SessionChunk(chunkId: c.id, isReview: false, isNew: true),
        ],
        includesCumulativeChain: false,
        estimatedMinutes: 5,
        currentVerseReference: verseRef,
      );
      _chunkIndex = 0;
      _sessionStarted = true;
      _sessionComplete = false;
      _sessionStartTime ??= DateTime.now();
    });
  }

  void _startSession(ComposedSession session) {
    setState(() {
      _activeSession = session;
      _chunkIndex = 0;
      _sessionStarted = true;
      _sessionComplete = false;
      _sessionStartTime = DateTime.now();
      _practicedChunkIds.clear();
    });
  }

  Future<void> _finishSession() async {
    final uid = currentUserUid;
    if (uid.isEmpty || _sessionStartTime == null) return;
    final duration = DateTime.now().difference(_sessionStartTime!);
    await ref.read(memorizationRepositoryProvider).completeSession(
          uid: uid,
          duration: duration,
          practicedChunkIds: _practicedChunkIds,
        );
    if (!mounted) return;
    setState(() => _sessionComplete = true);
  }

  void _onChunkComplete(String chunkId) {
    if (!_practicedChunkIds.contains(chunkId)) {
      _practicedChunkIds.add(chunkId);
    }
    final session = _activeSession;
    if (session == null) return;
    if (_chunkIndex + 1 >= session.chunks.length) {
      _finishSession();
      return;
    }
    setState(() => _chunkIndex++);
  }

  List<MemorizationChunk> _chainChunks(
    MemorizationPassage passage,
    ComposedSession session,
  ) {
    final ids = session.chunks.map((c) => c.chunkId).toSet();
    return passage.chunks.where((c) => ids.contains(c.id)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final passageAsync = ref.watch(memorizationPassageProvider);
    final sessionAsync = ref.watch(todayMemorizationSessionProvider);
    final progressAsync = ref.watch(memorizationProgressProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Memorize'),
        actions: [
          if (passageAsync.value != null)
            VersePickerAction(
              passage: passageAsync.value!,
              currentVerse: progressAsync.value?.currentVerseReference ??
                  passageAsync.value!.chunks.first.verseReference,
              onVerseSelected: (verse) {
                if (passageAsync.value != null) {
                  _jumpToVerse(verse, passageAsync.value!);
                }
              },
            ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/memorize/settings'),
          ),
          IconButton(
            tooltip: 'Memory heatmap',
            icon: const Icon(Icons.grid_view),
            onPressed: () => context.push('/memorize/heatmap'),
          ),
          IconButton(
            tooltip: 'Earbud mode',
            icon: const Icon(Icons.headphones),
            onPressed: () => context.push('/memorize/earbud'),
          ),
          IconButton(
            tooltip: 'Copyright',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showCopyright(context, passageAsync.value),
          ),
        ],
      ),
      body: passageAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load passage: $e')),
        data: (passage) {
          if (_sessionComplete) {
            final streakEnabled = progressAsync.maybeWhen(
              data: (p) => p.preferences.streakEnabled,
              orElse: () => true,
            );
            final streak = progressAsync.maybeWhen(
              data: (p) => p.streak.current,
              orElse: () => 0,
            );
            final longest = progressAsync.maybeWhen(
              data: (p) => p.streak.longest,
              orElse: () => 0,
            );
            return _SessionSummary(
              practicedCount: _practicedChunkIds.length,
              streak: streak,
              longestStreak: longest,
              streakEnabled: streakEnabled,
              onDone: () => setState(() {
                _sessionStarted = false;
                _sessionComplete = false;
                _activeSession = null;
              }),
            );
          }

          if (_sessionStarted && _activeSession != null) {
            final sessionChunk = _activeSession!.chunks[_chunkIndex];
            final progress = progressAsync.value;
            final repo = ref.read(memorizationRepositoryProvider);

            MemorizationChunk? chunk;
            if (sessionChunk.knownScriptureId != null && progress != null) {
              final known = repo.knownScriptureById(
                progress,
                sessionChunk.knownScriptureId!,
              );
              chunk =
                  known != null ? repo.chunkFromKnownScripture(known) : null;
            } else {
              chunk = passage.chunkById(sessionChunk.chunkId);
            }

            if (chunk == null) {
              return const Center(child: Text('Chunk not found'));
            }
            final mastery =
                progress?.chunkProgress[chunk.id]?.masteryLevel ?? 0;
            final uid = currentUserUid;
            final isLastChunk =
                _chunkIndex == _activeSession!.chunks.length - 1;
            final prefs = progress?.preferences;

            return ChunkSessionFlow(
              key: ValueKey(chunk.id),
              chunk: chunk,
              isReview: sessionChunk.isReview,
              masteryLevel: mastery,
              gradingMode: progress?.gradingMode ?? GradingMode.hybrid,
              uid: uid,
              chunkIndex: _chunkIndex,
              chunkCount: _activeSession!.chunks.length,
              enabledDrills: prefs?.enabledDrills,
              showCumulativeChain: sessionChunk.isKnownScriptureReview
                  ? false
                  : _activeSession!.includesCumulativeChain && isLastChunk,
              chainChunks: _chainChunks(passage, _activeSession!),
              throughReference: _activeSession!.currentVerseReference,
              onChunkComplete: () => _onChunkComplete(
                sessionChunk.knownScriptureId ?? chunk!.id,
              ),
            );
          }

          return sessionAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Session error: $e')),
            data: (session) => _TodayHome(
              passage: passage,
              session: session,
              progress: progressAsync.value,
              onStart: () => _startSession(session),
              onDeepWork: () => context.push('/memorize/deep-work'),
            ),
          );
        },
      ),
    );
  }

  void _showCopyright(BuildContext context, MemorizationPassage? passage) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Scripture copyright'),
        content:
            Text(passage?.copyright ?? 'NIV copyright notice unavailable.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _TodayHome extends StatelessWidget {
  const _TodayHome({
    required this.passage,
    required this.session,
    required this.progress,
    required this.onStart,
    required this.onDeepWork,
  });

  final MemorizationPassage passage;
  final ComposedSession session;
  final UserMemorizationProgress? progress;
  final VoidCallback onStart;
  final VoidCallback onDeepWork;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final streakEnabled = progress?.preferences.streakEnabled ?? true;
    final streak = progress?.streak.current ?? 0;
    final longest = progress?.streak.longest ?? 0;
    final lastPracticed = progress?.streak.lastSessionDate;
    final completion = progress?.passageCompletionPercent(passage) ?? 0;
    final knownDue = session.chunks
        .where((c) => c.isKnownScriptureReview)
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(passage.title, style: theme.textTheme.headlineSmall),
        Text(
          passage.translation,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (streakEnabled)
              _StatChip(label: 'Streak', value: '$streak days'),
            if (streakEnabled && longest > 0)
              _StatChip(label: 'Best', value: '$longest days'),
            _StatChip(
              label: 'Progress',
              value: '${completion.toStringAsFixed(0)}%',
            ),
          ],
        ),
        if (streakEnabled && lastPracticed != null) ...[
          const SizedBox(height: 8),
          Text(
            'Last practiced: ${_formatDate(lastPracticed)}',
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (!streakEnabled) ...[
          const SizedBox(height: 8),
          Text(
            'Streak tracking is off — enable in Settings.',
            style: theme.textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 16),
        LinearProgressIndicator(value: completion / 100),
        const SizedBox(height: 24),
        Semantics(
          identifier: 'memorize_start_session',
          button: true,
          label: "Start today's session",
          child: FilledButton.icon(
            onPressed: onStart,
            icon: const Icon(Icons.play_arrow),
            label: Text(
                "Start today's session (~${session.estimatedMinutes} min)"),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onDeepWork,
          icon: const Icon(Icons.fitness_center),
          label: const Text('Deep work marathon'),
        ),
        const SizedBox(height: 12),
        Text(
          '${session.chunks.length} chunks queued '
          '(${session.chunks.where((c) => c.isReview && !c.isKnownScriptureReview).length} passage reviews, '
          '${knownDue} known reviews, '
          '${session.chunks.where((c) => c.isNew).length} new)',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label: $value'),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _SessionSummary extends StatelessWidget {
  const _SessionSummary({
    required this.practicedCount,
    required this.streak,
    required this.longestStreak,
    required this.streakEnabled,
    required this.onDone,
  });

  final int practicedCount;
  final int streak;
  final int longestStreak;
  final bool streakEnabled;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Session complete',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text('$practicedCount chunks practiced'),
          if (streakEnabled) ...[
            Text('$streak day streak'),
            if (longestStreak > streak)
              Text('Personal best: $longestStreak days'),
          ],
          const SizedBox(height: 24),
          FilledButton(onPressed: onDone, child: const Text('Back to home')),
        ],
      ),
    );
  }
}
