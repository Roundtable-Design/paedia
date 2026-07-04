import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '/auth/firebase_auth/auth_util.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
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
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    final catalog = await loadPassageCatalog();
    if (!mounted) return;
    setState(() {
      _catalog = catalog;
      _loading = false;
    });
  }

  Future<void> _save(UserMemorizationProgress progress) async {
    await ref.read(memorizationRepositoryProvider).saveProgress(progress);
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(memorizationProgressProvider).value;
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
                  Text(
                    'Passage',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  ...?_catalog?.map((entry) {
                    return RadioListTile<String>(
                      title: Text(entry.title),
                      subtitle: Text(entry.subtitle),
                      value: entry.id,
                      groupValue: progress.selectedPassageId,
                      onChanged: entry.available && uid.isNotEmpty
                          ? (id) {
                              if (id == null) return;
                              _save(progress.copyWith(selectedPassageId: id));
                            }
                          : null,
                    );
                  }),
                  const Divider(height: 32),
                  Text(
                    'Learning pace',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 1, label: Text('1 verse/day')),
                      ButtonSegment(value: 2, label: Text('2 verses/day')),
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
                      title: Text(preset.name),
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
}
